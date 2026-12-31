# save-key: keep the Gemini API key that is on the clipboard, for ocr to use.
# Run it right after copying the key, and again whenever the key is replaced.
#
# The key is stored encrypted in key.txt beside this file, so only this Windows account on this
# computer can read it. It is never shown on screen.

$ErrorActionPreference = 'Stop'     # never say it is saved when it isn't

$key = "$(Get-Clipboard -Raw)".Trim()
if ($key -notmatch '^[\w.-]{30,}$') {
    Write-Host "The clipboard doesn't hold an API key. Copy the key, then run this again." -ForegroundColor Red
    Start-Sleep 4     # time to read it, when the window closes by itself
    exit 1
}

ConvertTo-SecureString $key -AsPlainText -Force | ConvertFrom-SecureString | Set-Content -LiteralPath "$PSScriptRoot\key.txt"
Set-Clipboard $null

Write-Host 'Key saved. If you use the clipboard history, press Win+V and delete the key there too.' -ForegroundColor Green
Write-Host 'If Windows shares your clipboard with your other devices, delete it there as well.'
Start-Sleep 4
exit 0
