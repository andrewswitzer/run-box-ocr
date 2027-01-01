# ocr-keys: Ctrl+Shift+Win+S takes a screenshot as usual, and ocr reads it straight away.
# Win+Shift+S still takes an ordinary screenshot, which goes nowhere.
#
# This runs in the background from sign-in, through the shortcut "ocr keys" in the Startup folder.
# It only waits for those keys. It doesn't see anything else you type.
#
# With -Test it only says whether the keys are free: exit code 0 if they are, 1 if another program has them.

param([switch]$Test)

# Setting
$capture = 'ms-screenclip:'     # what opens the screenshot screen, the same one as Win+Shift+S

Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class Keys {
    [StructLayout(LayoutKind.Sequential)]
    struct Message { public IntPtr Window; public uint Kind; public IntPtr W, L; public uint Time; public int X, Y; public uint Extra; }
    [DllImport("user32.dll")] static extern bool RegisterHotKey(IntPtr window, int id, uint modifiers, uint key);
    [DllImport("user32.dll")] static extern int GetMessage(out Message message, IntPtr window, uint first, uint last);
    [DllImport("user32.dll")] static extern bool PeekMessage(out Message message, IntPtr window, uint first, uint last, uint remove);
    [DllImport("user32.dll")] static extern IntPtr DispatchMessage(ref Message message);
    [DllImport("user32.dll")] static extern short GetAsyncKeyState(int key);
    [DllImport("user32.dll")] public static extern uint GetClipboardSequenceNumber();
    [DllImport("user32.dll")] static extern bool IsClipboardFormatAvailable(uint format);

    const uint Pressed = 0x312;   // the message Windows sends for a hotkey

    // Ctrl (2), Shift (4) and Win (8), once for each press (0x4000). 0x53 is the S key in any keyboard language.
    public static bool Claim() { return RegisterHotKey(IntPtr.Zero, 1, 2 + 4 + 8 + 0x4000, 0x53); }

    public static bool Wait() {
        Message message;
        while (GetMessage(out message, IntPtr.Zero, 0, 0) > 0) {
            if (message.Kind == Pressed) return true;
            DispatchMessage(ref message);
        }
        return false;
    }

    // Forget presses made while a screenshot was already being taken
    public static void Forget() { Message message; while (PeekMessage(out message, IntPtr.Zero, Pressed, Pressed, 1)) { } }

    public static bool Escape() { return GetAsyncKeyState(0x1B) != 0; }     // down now, or pressed since the last look
    public static bool Picture() { return IsClipboardFormatAvailable(8); }
}
'@

if (-not [Keys]::Claim()) { exit 1 }     # another program has these keys
if ($Test) { exit 0 }

while ([Keys]::Wait()) {
    $before = [Keys]::GetClipboardSequenceNumber()     # goes up when anything is copied
    [void][Keys]::Escape()
    Start-Process $capture

    # Wait up to a minute for the picture. Esc cancels.
    $until = (Get-Date).AddMinutes(1)
    while ((Get-Date) -lt $until -and -not [Keys]::Escape()) {
        if ([Keys]::GetClipboardSequenceNumber() -ne $before) {
            Start-Sleep -Milliseconds 300     # let Windows finish writing it
            if ([Keys]::Picture()) { Start-Process "$PSScriptRoot\ocr.lnk" }
            break
        }
        Start-Sleep -Milliseconds 50
    }
    [Keys]::Forget()
}
