# Setup: ocr, which reads the text in a screenshot

This file is written for a coding agent, such as Claude Code, Codex, Antigravity or Grok Build. If you are a person, read README.md instead.

You are the coding agent. The person you are working with downloaded this folder and asked you to set it up. You have seen none of the work that made it, so everything you need is in this folder. Read this whole file, and README.md, before you start.

## What you are setting up

`ocr`, which reads a screenshot and puts its text on the clipboard. There are two ways to use it: Ctrl+Shift+Win+S takes a screenshot and reads it straight away, and typing `ocr` in the Windows Run box (Win+R) reads a screenshot already on the clipboard. The code is `ocr\ocr.ps1`, and `ocr\ocr-keys.ps1` waits for the keys in the background. It sends the picture to Google's Gemini API with the person's own key, which `ocr\save-key.ps1` stores. It needs nothing beyond Windows.

`install.ps1` does the setup. You run it with `-NoKey`, and then help the person get a key. Don't run `Install.bat`, which is for people without a coding agent, or anything in `tests`, which is for a throwaway computer and would leave a made-up key behind.

## Rules

- This is for Windows 10 or 11. On anything else, stop and say so.
- Before you change anything, tell the person what you will change (the list below) and wait for their yes.
- **Never see the key.** Don't ask for it, don't read the clipboard, don't open or print `key.txt` (the one exception is the block in Step 4, which uses the key without showing it), and don't take a screenshot while the key is showing. The person copies it, and `save-key.ps1` moves it from the clipboard to the file without showing it. If they paste it into the chat, tell them to delete that key in AI Studio and make a new one.
- The person signs in to Google, accepts Google's terms and creates the key. Don't do any of these for them, and don't turn on billing.
- Download and install nothing without asking first.
- Nothing here needs administrator rights. If something asks for them, stop and say so.
- Change only the settings at the top of `ocr.ps1`. If the code itself needs a change to work on this PC, tell the person what and why.
- The code blocks below are Windows PowerShell. If your shell tool is Bash, save a block to a temporary `.ps1` file, run it with `powershell.exe -NoProfile -ExecutionPolicy Bypass -File`, and delete the file afterwards.
- Setup writes to the person's own Windows account, outside your project folder: `%LOCALAPPDATA%`, the Startup folder and the registry. If you run in a sandbox, ask for permission to run these commands outside it. If you run inside WSL or a container, or on another computer, stop and say that setup has to run on Windows itself.
- `<package>` stands for the full path of the folder this file is in.

What setup changes, and nothing else:

1. The folder `%LOCALAPPDATA%\ocr`: three scripts, a shortcut, and the person's key, encrypted.
2. Two registry keys under `HKCU\Software\Microsoft\Windows\CurrentVersion\App Paths` (the current user's own part of the registry): `ocr.exe`, and the name the same keys type with the keyboard in Hebrew.
3. The shortcut "ocr keys" in the person's Startup folder. At each sign-in it starts a script with no window, which waits for Ctrl+Shift+Win+S. The installer also starts it right away.

## Step 1: Tell the person where their screenshots go

First look, without changing anything, whether this PC already has an `ocr` command:

```powershell
(Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\App Paths\ocr.exe' -ErrorAction SilentlyContinue).'(default)'
```

If it prints a path outside `%LOCALAPPDATA%\ocr`, tell the person what it opens, and ask whether to keep it or replace it. If they keep it, stop here.

Then tell them about the screenshots, because it may change their mind. Say, in your own words:

- Every picture they use `ocr` on goes to Google.
- On a free key, Google may use the pictures to improve its products, and people there may see them. Google itself says not to send anything sensitive, confidential or personal on a free key.
- With billing turned on, Google doesn't use them that way. It usually asks for at least $5 in advance.
- Google's terms ask for an age of 18, and say the service is for professional or business use and not consumer use. Whether their use fits is for them to decide.

Ask whether they are in the European Economic Area, Switzerland or the UK. If so, Google allows apps like this there only on a key with billing.

If this is a work computer, tell them to ask first whether sending screenshots to Google is allowed.

Then ask whether they want to go on, free or with billing, and show them the list of changes above.

## Step 2: Set up the command

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File '<package>\install.ps1' -NoKey
```

It should end with "ocr is set up". If it also says that another program already uses Ctrl+Shift+Win+S, typing `ocr` works but the keys don't. Tell the person. If they can close that program, run the installer again. If it says "Nothing was changed", it also says why:

- A file or folder named `ocr` in the user folder would open in place of the command. Ask the person before you rename or move it.
- The name already points at something else. Show the person where, and ask. If they say yes, write the old value down for them, delete that one registry key, and run the installer again. It may stop a second time for the Hebrew-keyboard name: do the same. To go back later, that value has to be put back by hand.

## Step 3: The key

Send the person to https://aistudio.google.com/apikey, and tell them:

1. Sign in with a Google account and accept the terms.
2. A new account may already have a key in the list. If not, press Create API key.
3. If they chose billing, press Set up billing beside the key and follow Google's steps.
4. Copy the key, don't paste it anywhere, and tell you when it is copied.

When they say so, run:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\ocr\save-key.ps1"
```

"Key saved" means it worked, and that the clipboard is empty again. If they use the clipboard history, they should press Win+V and delete the key there. "The clipboard doesn't hold an API key" means something else was copied: ask them to copy the key again.

## Step 4: Test it

1. This checks the key without sending a picture. It shows only the answer, never the key:

   ```powershell
   $key = (New-Object Net.NetworkCredential('', (Get-Content "$env:LOCALAPPDATA\ocr\key.txt" | ConvertTo-SecureString))).Password
   try {
       (Invoke-RestMethod 'https://generativelanguage.googleapis.com/v1beta/models/gemini-4-hydrogen' -Headers @{ 'x-goog-api-key' = $key }).name
   } catch { "Failed: $($_.Exception.Message)" }
   ```

   It should print `models/gemini-4-hydrogen`. A new key can fail for about a minute, so wait and try once more. If it still fails, see the end of this file. It shows that Google knows the key, not that the key may read pictures: only the next test shows that.

2. The rest only the person can check. Ask them to:
   - open README.md on the screen, press Ctrl+Shift+Win+S and select a paragraph
   - look for the label in the corner, "Reading..." and then "Ready to paste"
   - paste it somewhere
   - do it once the other way: take a screenshot (Win+Shift+S), press Win+R, type `ocr` and press Enter

   If they use a Hebrew keyboard, have them also type the command once with the keyboard left in Hebrew.

## Step 5: Hand over

Tell the person, briefly:

- that `ocr` is set up, and both ways to use it
- what not to use it for, on the kind of key they have
- where their limits show: https://aistudio.google.com/rate-limit
- what you tested and what you could not test
- how to remove it (below), and to keep this downloaded folder for that

## Removing it

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File '<package>\install.ps1' -Remove
```

It stops the background script, and deletes the Startup shortcut, the two registry keys, if they still point at this copy, and the folder with the saved key. The key itself exists at Google until the person deletes it in AI Studio.

## When this PC is different

Say plainly what doesn't fit, and don't guess.

- **The key is refused after a few minutes.** 400 means that the key is wrong: copy and save it again. 403 often means that Google has not given this account a free tier, or wants it verified: the key's status in AI Studio says which. 429 means that the limit is used up for now.
- **The model is not found (404).** Google has retired it. Look at https://ai.google.dev/gemini-api/docs/pricing for a current model that takes images and, for a free key, has a free tier. Put its name in `$model` at the top of `%LOCALAPPDATA%\ocr\ocr.ps1`. The script asks for the thinking level `low`, so the model must have that level.
- **The person already uses Gemini through Google Cloud.** Google Cloud's own keys may not work at the address in `$service`. A key from AI Studio does.
- **`ocr` is not found from the Run box, though the installer said it is set up.** If User Account Control is off, everything runs as administrator, and Windows then ignores names set up for one user. Say so. Don't change that setting or add the names for all users without asking.
- **Windows is set to block scripts** (a company computer, for example). Stop and say so. Don't work around it.
