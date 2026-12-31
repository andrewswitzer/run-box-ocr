# Installs ocr for real, runs it by name as the Run box does, and removes it.
# A stand-in on this computer plays Google's part, so no key is needed and nothing is sent.
# Made for a throwaway computer (GitHub's). It refuses to run where ocr is already set up.

$ErrorActionPreference = 'Stop'
$package = Split-Path $PSScriptRoot
$folder  = "$env:LOCALAPPDATA\ocr"
$keys    = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\App Paths'
$names   = 'ocr', (-join [char[]](0x5DD, 0x5D1, 0x5E8))

if ((Test-Path "$keys\ocr.exe") -or (Test-Path $folder)) { throw 'ocr is already set up here, so the test would change it.' }

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$clipboard = [Windows.Forms.Clipboard]

function Check($what, $ok) {
    if (-not $ok) { throw "FAILED: $what" }
    "ok: $what"
}
function Install([switch]$Remove) {
    $more = if ($Remove) { '-Remove' } else { '-NoKey' }
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$package\install.ps1" $more | Out-Host
    $script:code = $LASTEXITCODE
}
function Save-Key { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$folder\save-key.ps1" | Out-Host; $script:code = $LASTEXITCODE }
function Count-Names { @($names | Where-Object { Test-Path -LiteralPath "$keys\$_.exe" }).Count }

# Something else owns one of the names: change nothing
New-Item "$keys\$($names[1]).exe" -Value 'C:\other.exe' -Force | Out-Null
Install
Check 'stops when a name is taken' ($code -eq 1 -and (Count-Names) -eq 1 -and -not (Test-Path $folder))
Remove-Item -LiteralPath "$keys\$($names[1]).exe"

# Something in the user folder would open instead
New-Item -ItemType Directory "$env:USERPROFILE\ocr" | Out-Null
Install
Check 'stops when the user folder has an ocr' ($code -eq 1 -and (Count-Names) -eq 0)
Remove-Item "$env:USERPROFILE\ocr"

Install
Check 'installs' ($code -eq 0 -and (Count-Names) -eq 2)
Install
Check 'installs again over itself' ($code -eq 0 -and (Count-Names) -eq 2)

# The key
Set-Clipboard 'not a key'
Save-Key
Check 'refuses what is not a key' ($code -eq 1 -and -not (Test-Path "$folder\key.txt"))
$madeUp = 'made-up.' + ('x' * 32)
Set-Clipboard $madeUp
Save-Key
Check 'saves a key' ($code -eq 0 -and (Test-Path "$folder\key.txt"))
Check 'the key is not readable in the file' (-not (Get-Content "$folder\key.txt" -Raw).Contains($madeUp))
Check 'the key is off the clipboard' (-not (Get-Clipboard -Raw))

# Point the installed copy at a stand-in for Google that writes down what it was sent
$script = Get-Content "$folder\ocr.ps1" -Raw
$changed = $script -replace '(?m)^\$service = .*$', "`$service = 'http://localhost:8765'"
Check 'the address is a setting' ($changed -ne $script)
Set-Content "$folder\ocr.ps1" $changed -Encoding ASCII

$hebrew = (-join [char[]](0x5E9, 0x5DC, 0x5D5, 0x5DD)) + ' (abc)'
$arabic = -join [char[]](0x633, 0x644, 0x627, 0x645)
$sent   = "$env:TEMP\ocr-sent.json"
$google = Start-Job -ArgumentList $hebrew, $arabic, $sent {
    param($hebrew, $arabic, $sent)
    $listener = New-Object Net.HttpListener
    $listener.Prefixes.Add('http://localhost:8765/')
    $listener.Start()
    foreach ($i in 1..4) {     # one for each name, one cut off, one slow; then it ends by itself
        $context = $listener.GetContext()
        $body = (New-Object IO.StreamReader $context.Request.InputStream).ReadToEnd()
        @{ path = $context.Request.Url.AbsolutePath; key = $context.Request.Headers['x-goog-api-key']; body = $body } |
            ConvertTo-Json | Set-Content $sent -Encoding UTF8
        $answer = @{ candidates = @(@{ finishReason = $(if ($i -eq 3) { 'MAX_TOKENS' } else { 'STOP' }); content = @{ parts = @(@{ text = "$hebrew`n$arabic`nthird line 123" }) } }) } | ConvertTo-Json -Depth 8
        if ($i -eq 4) { Start-Sleep 4 }
        $bytes = [Text.Encoding]::UTF8.GetBytes($answer)
        $context.Response.ContentType = 'application/json; charset=utf-8'
        $context.Response.OutputStream.Write($bytes, 0, $bytes.Length)
        $context.Response.Close()
    }
}
Start-Sleep 3

# GitHub's machine runs everything as administrator, and Windows then ignores names set up for one user.
# So copy what the installer wrote to the names for all users, for as long as this part takes.
$allUsers = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\App Paths'
foreach ($name in $names) {
    New-Item "$allUsers\$name.exe" -Value (Get-Item -LiteralPath "$keys\$name.exe").GetValue('') -Force | Out-Null
}

foreach ($name in $names) {
    Remove-Item $sent -ErrorAction SilentlyContinue
    $picture = New-Object Drawing.Bitmap 200, 80
    $clipboard::SetImage($picture)
    Start-Process $name -WorkingDirectory $env:USERPROFILE
    foreach ($i in 1..60) {
        if ($clipboard::ContainsText()) { break }
        Start-Sleep -Milliseconds 500
    }
    $which = if ($name -eq 'ocr') { 'ocr' } else { 'the Hebrew-keyboard name' }
    Check "$which puts the text on the clipboard" ($clipboard::GetText() -eq "$hebrew`r`n$arabic`r`nthird line 123")
    $html = $clipboard::GetText('Html')
    Check "$which marks Hebrew and Arabic right to left, and English not" ($html -like '*<p dir="rtl">*(abc)</p><p dir="rtl">*</p><p dir="ltr">third line 123</p>*')
    $request = Get-Content $sent -Raw -Encoding UTF8 | ConvertFrom-Json
    Check "$which sends the key and the picture" ($request.key -eq $madeUp -and $request.path -like '/v1beta/models/*:generateContent' -and
        ($request.body | ConvertFrom-Json).contents[0].parts[0].inlineData.data -like 'iVBOR*')
    Start-Sleep 5     # let the label close
}

Add-Type @'
using System; using System.Runtime.InteropServices;
public class Win {
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindow(string kind, string title);
    [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr window, uint message, IntPtr w, IntPtr l);
    [DllImport("user32.dll")] public static extern bool OpenClipboard(IntPtr window);
    [DllImport("user32.dll")] public static extern bool CloseClipboard();
}
'@
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
function Start-Ocr {
    Remove-Item $sent -ErrorAction SilentlyContinue
    $clipboard::SetImage((New-Object Drawing.Bitmap 200, 80))
    Start-Process ocr -WorkingDirectory $env:USERPROFILE
}

# An answer that was cut off
Start-Ocr
$label = New-Object Windows.Automation.PropertyCondition ([Windows.Automation.AutomationElement]::NameProperty), 'Ready to paste, but the end is missing'
$seen = $null
foreach ($i in 1..60) {
    $seen = [Windows.Automation.AutomationElement]::RootElement.FindFirst('Descendants', $label)
    if ($seen) { break }
    Start-Sleep -Milliseconds 300
}
Check 'says when the end is missing' $seen
Start-Sleep 5

# Another program holds the clipboard when the answer comes
Start-Ocr
foreach ($i in 1..60) { if (Test-Path $sent) { break }; Start-Sleep -Milliseconds 200 }
Check 'the clipboard is held' ([Win]::OpenClipboard([IntPtr]::Zero))
$box = [IntPtr]::Zero
foreach ($i in 1..60) {
    $box = [Win]::FindWindow('#32770', 'ocr')
    if ($box -ne [IntPtr]::Zero) { break }
    Start-Sleep -Milliseconds 500
}
[void][Win]::CloseClipboard()
Check 'says when the clipboard is held, not that it is ready' ($box -ne [IntPtr]::Zero)
[void][Win]::PostMessage($box, 0x10, [IntPtr]::Zero, [IntPtr]::Zero)     # close the message

foreach ($name in $names) { Remove-Item -LiteralPath "$allUsers\$name.exe" }
Check 'nothing more was sent than one picture each time' ((Wait-Job $google -Timeout 10).State -eq 'Completed')

Install -Remove
Check 'removes everything' ($code -eq 0 -and (Count-Names) -eq 0 -and -not (Test-Path $folder))
