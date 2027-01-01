# Sets up the ocr command for the Windows Run box, or removes it with -Remove.
# Install.bat and Uninstall.bat run this. It needs no administrator rights.
#
# It changes three things:
#   the folder %LOCALAPPDATA%\ocr   the three scripts, a shortcut, and your Gemini key (encrypted)
#   two registry keys               the names the Run box knows it by, under
#                                   HKCU\Software\Microsoft\Windows\CurrentVersion\App Paths
#   the shortcut "ocr keys"         in your Startup folder. It starts the script that waits for
#                                   Ctrl+Shift+Win+S, and the installer starts it now too
#
# -NoKey sets everything up without asking for the key. Run save-key.ps1 in the folder later.

param([switch]$Remove, [switch]$NoKey)

$ErrorActionPreference = 'Stop'

$folder = "$env:LOCALAPPDATA\ocr"
$lnk    = "$folder\ocr.lnk"
$keys   = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\App Paths'
$files  = 'ocr.ps1', 'save-key.ps1', 'ocr-keys.ps1'
$keysLnk = "$([Environment]::GetFolderPath('Startup'))\ocr keys.lnk"
# ocr, then what the o, c, r keys type with the keyboard in Hebrew
$names  = 'ocr', (-join [char[]](0x5DD, 0x5D1, 0x5E8))

# Where a name points now, or nothing if it isn't set up
function Get-Target($name) {
    $key = "$keys\$name.exe"
    if (Test-Path -LiteralPath $key) { (Get-Item -LiteralPath $key).GetValue('') }
}

# Stop this copy's script that waits for the keys, if it is running
function Stop-Keys {
    Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe' or Name = 'conhost.exe'" |
        Where-Object { "$($_.CommandLine)".Contains("$folder\ocr-keys.ps1") } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
}

if ($Remove) {
    Stop-Keys
    if (Test-Path -LiteralPath $keysLnk) { Remove-Item -LiteralPath $keysLnk }
    foreach ($name in $names) {
        # Leave a name that something else set up
        if ((Get-Target $name) -eq $lnk) { Remove-Item -LiteralPath "$keys\$name.exe" }
    }
    foreach ($file in @('ocr.lnk', 'key.txt') + $files) {
        if (Test-Path -LiteralPath "$folder\$file") { Remove-Item -LiteralPath "$folder\$file" }
    }
    if ((Test-Path -LiteralPath $folder) -and -not (Get-ChildItem -LiteralPath $folder -Force)) {
        Remove-Item -LiteralPath $folder
    }
    $other = Get-Target 'ocr'
    if ($other) { "This copy of ocr is removed. Another one is still set up, at $other" }
    else { 'ocr is removed, with its copy of your key. The key itself still exists: delete it at https://aistudio.google.com/apikey if you have no other use for it.' }
    exit 0
}

# Check everything before changing anything
foreach ($file in $files) {
    if (-not (Test-Path -LiteralPath "$PSScriptRoot\ocr\$file")) {
        "Nothing was changed: ocr\$file is missing. If this is still a zip file, right-click it, choose Extract All, and run Install.bat from the new folder."
        exit 1
    }
}
# The Run box looks in the user folder first, so ocr, ocr.exe and the like there would open instead
$inTheWay = Get-ChildItem $env:USERPROFILE -Force | Where-Object { $_.BaseName -eq 'ocr' } | Select-Object -First 1
if ($inTheWay) {
    "Nothing was changed: $($inTheWay.FullName) would open in place of the command. Rename or move it, then try again."
    exit 1
}
foreach ($name in $names) {
    $target = Get-Target $name
    if ($target -and $target -ne $lnk) {
        "Nothing was changed: the name '$name' is already set up, and opens $target"
        exit 1
    }
}

Stop-Keys     # when installing again
New-Item -ItemType Directory -Path $folder -Force | Out-Null
foreach ($file in $files) {
    Copy-Item -LiteralPath "$PSScriptRoot\ocr\$file" -Destination "$folder\$file" -Force
    Unblock-File -LiteralPath "$folder\$file"
}

$shortcut = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
$shortcut.TargetPath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
$shortcut.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$folder\ocr.ps1`""
$shortcut.WorkingDirectory = $folder
$shortcut.WindowStyle = 7     # minimized
$shortcut.Description = 'Read the text in the screenshot on the clipboard'
$shortcut.Save()

foreach ($name in $names) { New-Item -Path "$keys\$name.exe" -Value $lnk -Force | Out-Null }

# The keys. conhost --headless runs the script without a window.
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$folder\ocr-keys.ps1" -Test
$keysFree = $LASTEXITCODE -eq 0
if ($keysFree) {
    $shortcut = (New-Object -ComObject WScript.Shell).CreateShortcut($keysLnk)
    $shortcut.TargetPath = "$env:SystemRoot\System32\conhost.exe"
    $shortcut.Arguments = "--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$folder\ocr-keys.ps1`""
    $shortcut.WorkingDirectory = $folder
    $shortcut.Description = 'Ctrl+Shift+Win+S: take a screenshot and read it with ocr'
    $shortcut.Save()
    # Windows Explorer starts it, so that it doesn't close together with the program that ran this installer
    Start-Process explorer.exe -ArgumentList "`"$keysLnk`""
    $how = 'Press Ctrl+Shift+Win+S and select some text on the screen. Or take a screenshot (Win+Shift+S), press Win+R, type   ocr   and press Enter.'
} else {
    if (Test-Path -LiteralPath $keysLnk) { Remove-Item -LiteralPath $keysLnk }
    'Another program already uses Ctrl+Shift+Win+S, so ocr is set up without those keys.'
    $how = 'Take a screenshot (Win+Shift+S), press Win+R, type   ocr   and press Enter.'
}

if ($NoKey -or (Test-Path -LiteralPath "$folder\key.txt")) {
    "ocr is set up. $how"
    exit 0
}

@'

ocr is in place. It still needs a Gemini key of your own, which is free and needs no card.

Before you go on: on a free key, Google may use the screenshots you send to improve its
products, and people there may see them. Don't use it for anything private. README.md says
how to change that. In the EEA, the UK and Switzerland, Google's terms ask for a key with billing.

  1. Your browser opens Google AI Studio. Sign in and accept its terms.
  2. A new account may already have a key in the list. If not, press Create API key.
  3. Copy the key, and come back here.

'@
[void](Read-Host 'Press Enter to open the page')
Start-Process 'https://aistudio.google.com/apikey'
do {
    [void](Read-Host 'When the key is copied, press Enter (or close this window and run Install.bat again later)')
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$folder\save-key.ps1"
} until ($LASTEXITCODE -eq 0)

''
"ocr is set up. $how"
'If it says the key is not valid, wait a minute: a new key takes a moment to start working.'
