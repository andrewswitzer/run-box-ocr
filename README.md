# ocr: read the text in a screenshot, from the keyboard

Press Ctrl+Shift+Win+S, select part of the screen, and the text in it is on your clipboard, ready to paste. It reads the text in whatever language it is in.

1. Press Ctrl+Shift+Win+S. The usual Windows screenshot screen opens. Select some text, and carry on working. Esc cancels.
2. The picture goes to Gemini by itself.
3. A small label in the corner says "Reading...", then "Ready to paste". Press Ctrl+V.

An ordinary screenshot (Win+Shift+S) still goes nowhere. To read one you already took, press Win+R, type `ocr` and press Enter.

It takes about 5 to 20 seconds. Google's Gemini does the reading, so it needs a Gemini key of your own. A key is free.

This is an independent tool. Google did not make it and is not responsible for it.

## Read this first: Google gets your screenshots

Every picture you use `ocr` on goes to Google. What Google may do with it depends on your key:

| | Free key | Key with billing turned on |
| --- | --- | --- |
| Google may use what you send to improve its products | Yes | No |
| People at Google may see it | Yes, after it is separated from your account | Google keeps logs for a short time to detect abuse |
| Cost | Nothing | About a cent a screenshot, by my estimate |

Google's own words about free keys are: "Do not submit sensitive, confidential, or personal information to the Unpaid Services." So on a free key, use `ocr` for things like a page of a book or a public web page. Don't use it for email, medical or bank papers, work documents, or anything about other people.

Google's [terms](https://ai.google.dev/gemini-api/terms) also say:

- You must be 18 or older.
- **It is for professional or business use.** Google says the service is for developers, "for professional or business purposes, not for consumer use". `ocr` can't change that. You are the one who accepts Google's terms, so decide whether your use fits before you make a key.
- In the European Economic Area, Switzerland and the UK, an app that uses Gemini may be offered to people only with billing turned on. If you live there, use a key with billing. Google gives everyone there the data rules in the right-hand column.

I read the terms and prices on December 31, 2026. They can change.

## Do you need this?

Windows 11 has something like it built in: the Snipping Tool has a button that copies the text from a screenshot, and sends nothing anywhere. It reads only the languages Windows has for it, and the language has to be set up on your PC. If that does what you need, use it. `ocr` asks for no language: Gemini reads what is in the picture.

## What you need

- Windows 10 or 11
- A Google account, for the key

## Install

1. On this page, press the green Code button, then Download ZIP. Right-click the zip file and choose Extract All.
2. Open the folder that comes out and double-click `Install.bat`. If Windows shows a blue "Windows protected your PC" box, that is because the file came from the internet. You can open `install.ps1` in Notepad to see what it does, then choose More info and Run anyway.
3. The installer opens [Google AI Studio](https://aistudio.google.com/apikey) for your key. Sign in and accept the terms. A new account may already have a key in the list; if not, press Create API key. Copy the key, go back to the installer and press Enter.
4. Press Ctrl+Shift+Win+S and select some text.

A new key can take about a minute to start working.

The installer makes one folder, `%LOCALAPPDATA%\ocr`, two entries in your own user's part of the Windows registry, so the Run box knows the name, and a shortcut named "ocr keys" in your Startup folder. That shortcut starts a small script each time you sign in, which runs in the background and waits for Ctrl+Shift+Win+S. It needs no administrator rights. You can delete the downloaded folder afterwards, but you need `Uninstall.bat` and `install.ps1` from it to remove `ocr`.

### Or have a coding agent do it

Open a coding agent that can run commands on your PC, such as Claude Code, Codex, Antigravity or Grok Build, and type:

```
Read SETUP.md in <the path of this folder> and set it up for me.
```

## About your key

- Treat it like a password. Anyone who has it can use up your limit, or spend your money if billing is on. Don't paste it into a chat, not even with an AI.
- `ocr` keeps it encrypted, so that only your Windows account on this computer can read it. It goes only to Google.
- To replace it, copy the new key, then right-click `save-key.ps1` in `%LOCALAPPDATA%\ocr` and choose Run with PowerShell.
- A free key has a limit on how much it can read in a minute and in a day. Google doesn't publish the numbers. [Your own limits](https://aistudio.google.com/rate-limit) are shown in AI Studio, and the daily one starts over at midnight Pacific time.
- To turn billing on, press Set up billing beside the key in AI Studio. Google usually asks for at least $5 in advance.

## With the keyboard in Hebrew

If the keyboard is still in Hebrew when you type the command, it works anyway. The o, c, r keys type םבר, and that name is set up as well.

## When it doesn't work

| It says | Do this |
| --- | --- |
| Nothing happens when you press Ctrl+Shift+Win+S | Press Win+R, type `shell:startup`, and double-click "ocr keys". If it isn't there, another program had those keys when you installed `ocr`. Close that program and install again. |
| There is no picture on the clipboard | Take the screenshot first. Nothing was sent. |
| API key not valid | A new key needs about a minute. After that, copy the key again and save it as above. |
| The key has reached its limit | Wait a minute. If it goes on, wait until tomorrow. |
| Your project has been denied access, or the free tier is unavailable | Google doesn't give every account a free key. Look at the key's status in AI Studio. |
| The model is not found | Google has retired it. Put a newer one in `$model`, at the top of `ocr.ps1` in `%LOCALAPPDATA%\ocr`. Installing again puts the old one back. |

## What it can't do

- It can make mistakes, so check anything that matters. Small marks are the hardest: in my test on two pictures of Hebrew every letter was right, but 16 of 511 vowel points were wrong.
- It needs the internet.
- The text takes the place of whatever is on the clipboard, including anything you copied while it was reading. If you use the clipboard history, all of it is still in Win+V.

## How it works

`ocr-keys.ps1` asks Windows to tell it when Ctrl+Shift+Win+S is pressed. It sees no other keys you type, apart from checking for Esc while the screenshot screen is open. It opens the screenshot screen, waits for the picture, and runs `ocr`. If you close that screen without Esc, it goes on waiting for up to a minute, and a picture you copy in that time is read too.

The Run box looks a typed name up in the registry, under App Paths. The name points at a shortcut that runs a small script. `ocr.ps1` sends the picture on the clipboard to Gemini and puts the answer on the clipboard. If there is Hebrew, Arabic or another right-to-left script in the text, it adds a second copy that tells Word to run those paragraphs right to left. The script explains itself in its comments.

## Removing it

Double-click `Uninstall.bat`. It removes the folder, with the saved key in it, the registry entries and the Startup shortcut, and stops the background script. Nothing else was changed. The key itself still exists at Google until you delete it in [AI Studio](https://aistudio.google.com/apikey).

## Something wrong, or an idea?

Open an issue on this page. Say what `ocr` told you and what you expected, but never put your key in it, or a screenshot with anything private. Changes are welcome as pull requests.

## Notes

- I made this with Claude Code for my own learning and am sharing it as it is. I can't promise support.
- It is under the [MIT license](LICENSE).
