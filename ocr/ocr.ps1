# ocr: read the text in the screenshot on the clipboard, and put the text on the clipboard instead.
#
#   1. Take a screenshot (Win+Shift+S)
#   2. Win+R, type ocr, Enter, and carry on working
#   3. A small label in the corner of the screen says "Reading...", then "Ready to paste". Paste it (Ctrl+V).
#
# Or press Ctrl+Shift+Win+S, which does steps 1 and 2 together. ocr-keys.ps1 waits for those keys.
#
# How the Run box finds this: the registry key
#   HKCU\Software\Microsoft\Windows\CurrentVersion\App Paths\ocr.exe
# points at ocr.lnk in this folder, and ocr.lnk runs this script minimized.
# A second key does the same for what the o, c, r keys type when the keyboard is in Hebrew.
#
# The picture goes to Google's Gemini model, with your own API key. save-key.ps1 stores the key.
# On a key without billing, Google may use the pictures, and people there may see them. README.md says more.

# Settings
$model   = 'gemini-4-hydrogen'                              # if Google retires it, put a newer one here
$service = 'https://generativelanguage.googleapis.com'      # where keys from Google AI Studio work
$prompt = 'OCR. Write out all the text in this picture exactly as it appears, in its own language, without translating, ' +
          'correcting or adding anything. Join the lines of a paragraph into one line, and start a new line only for a ' +
          'new paragraph. Reply with the text alone.'

$keyFile = "$PSScriptRoot\key.txt"
Add-Type -AssemblyName System.Windows.Forms, System.Drawing, System.Web

# When the Run box closes, Windows leaves the keyboard on the desktop. Opening and closing an invisible window
# makes Windows go back to the window you were working in, so you can type on without clicking it.
$blink = New-Object Windows.Forms.Form
$blink.FormBorderStyle = 'None'
$blink.ShowInTaskbar = $false
$blink.Opacity = 0
$blink.Show()
$blink.Activate()
$blink.Close()

$clipboard = [Windows.Forms.Clipboard]

# The label in the corner. ocr draws its own, because Windows hides notifications while Do Not Disturb is on.
# It never takes the keyboard away from the window you are typing in.
Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing @'
using System.Runtime.InteropServices;
public class CornerLabel : System.Windows.Forms.Form {
    [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
    [DllImport("user32.dll")] public static extern void DisableProcessWindowsGhosting();
    [DllImport("user32.dll")] public static extern uint GetClipboardSequenceNumber();
    protected override bool ShowWithoutActivation { get { return true; } }
    protected override System.Windows.Forms.CreateParams CreateParams {
        get {
            var window = base.CreateParams;
            window.ExStyle |= 0x08000000 + 0x80 + 0x8;   // never takes the keyboard, not on the taskbar, always on top
            return window;
        }
    }
}
'@
[void][CornerLabel]::SetProcessDPIAware()         # sharp letters on a high-resolution screen
[CornerLabel]::DisableProcessWindowsGhosting()    # no "not responding" look while waiting for Gemini

$corner = New-Object CornerLabel
$corner.FormBorderStyle = 'None'
$corner.StartPosition = 'Manual'
$words = New-Object Windows.Forms.Label
$words.AutoSize = $true
$words.Font = New-Object Drawing.Font 'Segoe UI', 12
$words.ForeColor = 'White'
$words.Padding = New-Object Windows.Forms.Padding 14, 8, 14, 8
$corner.Controls.Add($words)

function Show-Label($text, $color) {
    $words.Text = $text
    $corner.BackColor = $color
    $corner.Size = $words.PreferredSize
    $screen = [Windows.Forms.Screen]::FromPoint([Windows.Forms.Cursor]::Position).WorkingArea   # the screen the mouse is on
    $corner.Location = New-Object Drawing.Point ($screen.Right - $corner.Width - 16), ($screen.Bottom - $corner.Height - 16)
    $corner.Show()
    [Windows.Forms.Application]::DoEvents()       # draw it now
}

function Stop-WithMessage($text) {
    $corner.Hide()
    [void](New-Object -ComObject WScript.Shell).Popup($text, 0, 'ocr', 48 + 4096)   # warning icon, on top
    exit 1
}

# Word needs to be told that a Hebrew or Arabic paragraph runs right to left, or it flips the brackets.
# Plain text can't say so, but a web page can, so such text goes on the clipboard as both.
# This finds a letter of any script that runs right to left: Hebrew, Arabic (Persian and Urdu too), Syriac and so on.
$rightToLeft = '(?=\p{L})[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFC]'
function ConvertTo-ClipboardHtml($text) {
    $paragraphs = $text -split '\r?\n' | Where-Object { $_.Trim() } | ForEach-Object {
        $direction = if ($_ -match $rightToLeft) { 'rtl' } else { 'ltr' }
        "<p dir=`"$direction`">$([Web.HttpUtility]::HtmlEncode($_))</p>"
    }
    $before = '<html><body><!--StartFragment-->'
    $body   = $paragraphs -join ''
    $after  = '<!--EndFragment--></body></html>'

    # Windows wants a header saying at which byte each part starts and ends
    $header = "Version:0.9`r`nStartHTML:{0:D10}`r`nEndHTML:{1:D10}`r`nStartFragment:{2:D10}`r`nEndFragment:{3:D10}`r`n"
    $top    = ($header -f 0, 0, 0, 0).Length
    $start  = $top + $before.Length
    $end    = $start + [Text.Encoding]::UTF8.GetByteCount($body)
    $html   = ($header -f $top, ($end + $after.Length), $start, $end) + $before + $body + $after
    New-Object IO.MemoryStream (, [Text.Encoding]::UTF8.GetBytes($html))
}

if (-not $clipboard::ContainsImage()) {
    Stop-WithMessage 'There is no picture on the clipboard. Take the screenshot first (Win+Shift+S), then run ocr again.'
}
if (-not (Test-Path -LiteralPath $keyFile)) {
    Stop-WithMessage "There is no Gemini key yet. Copy your key, then run this file: $PSScriptRoot\save-key.ps1 (right-click it, Run with PowerShell)."
}
$key = (New-Object Net.NetworkCredential('', (Get-Content -LiteralPath $keyFile | ConvertTo-SecureString))).Password

# Send the picture
Show-Label 'Reading...' 'DimGray'
$png = New-Object IO.MemoryStream
$clipboard::GetImage().Save($png, [Drawing.Imaging.ImageFormat]::Png)
$before = [CornerLabel]::GetClipboardSequenceNumber()     # goes up when anything is copied
$request = @{
    contents = @(@{ role = 'user'; parts = @(
        @{ inlineData = @{ mimeType = 'image/png'; data = [Convert]::ToBase64String($png.ToArray()) } },
        @{ text = $prompt }
    ) })
    generationConfig = @{ thinkingConfig = @{ thinkingLevel = 'low' } }
} | ConvertTo-Json -Depth 8

# Windows PowerShell asks a server's permission before sending anything big, and Google refuses the question
[Net.ServicePointManager]::Expect100Continue = $false

try {
    $answer = Invoke-RestMethod "$service/v1beta/models/${model}:generateContent" `
        -Method Post -Headers @{ 'x-goog-api-key' = $key } -ContentType 'application/json' -Body $request -TimeoutSec 90
} catch {
    $reason = $_.Exception.Message
    try {   # Google's own explanation, if it gave one
        $page = $_.Exception.Response.GetResponseStream()
        $page.Position = 0
        $said = (New-Object IO.StreamReader $page).ReadToEnd() | ConvertFrom-Json
        if ($said.error.message) { $reason = $said.error.message }
    } catch { }
    if ([int]$_.Exception.Response.StatusCode -eq 429) { $reason = "The key has reached its limit for now. Wait a minute, or until tomorrow if it goes on.`n`n$reason" }
    Stop-WithMessage "Gemini didn't read the picture. The screenshot is still on the clipboard, so you can run ocr again.`n`n$reason"
}

$text = "$(($answer.candidates[0].content.parts | Where-Object { -not $_.thought }).text -join '')".Trim()
# Gemini says STOP when it finished, and something else when it was cut off or refused
$ending = "$($answer.candidates[0].finishReason)$($answer.promptFeedback.blockReason)"
$cutOff = $ending -and $ending -ne 'STOP'
if (-not $text) {
    if ($cutOff) { Stop-WithMessage "Gemini wouldn't write out this picture (its reason: $ending)." }
    Stop-WithMessage 'Gemini found no text in the picture.'
}

# Put the text on the clipboard. It replaces anything copied while Gemini was working.
$copiedMeanwhile = [CornerLabel]::GetClipboardSequenceNumber() -ne $before
$data = New-Object Windows.Forms.DataObject
$data.SetData('UnicodeText', ($text -replace '\r?\n', "`r`n"))
if ($text -match $rightToLeft) { $data.SetData('HTML Format', (ConvertTo-ClipboardHtml $text)) }
try {
    $clipboard::SetDataObject($data, $true, 20, 100)   # if another program is using the clipboard, try 20 times
} catch {
    Stop-WithMessage 'Another program is holding the clipboard, so the text could not be put there. Run ocr again.'
}

$done = 'Ready to paste'
if ($cutOff) { $done += ', but the end is missing' }
if ($copiedMeanwhile) {
    $history = (Get-ItemProperty 'HKCU:\Software\Microsoft\Clipboard' -ErrorAction SilentlyContinue).EnableClipboardHistory
    $done += if ($history) { ' (what you copied meanwhile is in Win+V)' } else { ' (it replaced what you copied meanwhile)' }
}
Show-Label $done $(if ($cutOff) { 'DarkRed' } else { 'DarkGreen' })
Start-Sleep 3
$corner.Close()
