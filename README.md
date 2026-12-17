# Krabik

A small pixel-art pet that lives above the Dock of your Mac. It walks, plays the guitar, sits on your windows and
acts out what Claude Code is doing. It tells you when Claude is finished or waits for you, when CI breaks, and when a
meeting starts. You can also just talk to it.

[![Krabik: a 37 second demo](docs/demo/krabik.gif)](docs/demo/krabik.mp4)

The preview has no sound. Click it for the [video with music](docs/demo/krabik.mp4).

## Install

Needs macOS 14 or newer, Apple Silicon or Intel. Paste this into Terminal:

```sh
curl -fsSL https://raw.githubusercontent.com/tregubartemofficial/krabik/main/get.sh | bash
```

**Or download** [Krabik.dmg](https://github.com/tregubartemofficial/krabik/releases/latest/download/Krabik.dmg),
open it and drag the pet to Applications. The app is not notarized by Apple, so macOS blocks its first start: click
Done, then System Settings → Privacy & Security → **Open Anyway**. The command above avoids this step, because macOS
only blocks apps that a browser downloaded.

The first start opens a short tour. It has a button for each connection, and all of them are optional:

| Button             | What it does                                                                              |
| ------------------ | ----------------------------------------------------------------------------------------- |
| **Connect Claude** | Installs Claude Code if it is missing and signs you in, in the browser. For chat and limits |
| **Connect**        | Adds hooks to Claude Code, so the pet knows what it is doing                              |
| **Connect GitHub** | Installs the GitHub CLI if it is missing and signs you in, in the browser                 |
| **Allow**          | Notifications when Claude Code is finished, and the calendar for meeting reminders        |

The sign-ins run in a Terminal window, so you see every step. The pet never gets your passwords or tokens.
🐾 → **Welcome tour...** opens the tour again.

## What it does

- **Lives on your screen:** walks, sits on your windows, plays with toys and finds things to do. More activities unlock
  the longer it runs.
- **Follows Claude Code:** tells you when Claude is finished or waits for you, and shows how much of your limit is used.
- **Chats:** press **⌥Space** to ask a question, set a reminder or start a pomodoro.
- **Helps with text and files:** copy text and press **⌃⌥C** to translate or explain it, or drop a file on the pet.
- **Reminds you:** meetings, GitHub CI and reviews, water and exercise.

## How to play with it

| Do this                    | The pet               |
| -------------------------- | --------------------- |
| Rub the cursor over it     | Is happy              |
| Click                      | Jumps                 |
| Double-click               | Dances                |
| Right-click                | Offers a toy to throw |
| Drag and release fast      | Flies with a jetpack  |

The 🐾 icon in the menu bar has everything else, including **Settings...**

**In the way?** 🐾 → Do not disturb hides it. It also hides by itself during calls and full screen videos.
For fewer antics, choose Calm in Settings.

The [user guide](docs/GUIDE.md) describes every feature.

## Updates

The pet looks for a new version once a day and tells you about it: press **Update**. Or check with
🐾 → **Check for updates...**. 🐾 → Settings... → General → **Install updates by itself** skips the question. Each update
has a signature that the installed app checks. macOS may ask for access to the calendar again after an update.

Start it later like any app: Spotlight → "Krabik". It has no Dock icon: look for 🐾 in the menu bar.
Quit: 🐾 → **Quit Krabik**.

## Privacy

- The pet reads the cursor position, the time since your last input and where windows are, not what you type.
- Only what you send in the chat, or choose for copied and dropped things, goes to Claude. Chat messages also carry
  the facts the pet remembers and today's water and breaks. **Write a summary** sends the end of a Claude Code chat.
- It needs no Accessibility or Screen Recording permission.

## Uninstall

🐾 → Settings... → Claude → Disconnect removes the hooks, then quit the pet and move it to Trash. If you built it
yourself, `./install.sh --uninstall` does all of that. Your data stays in `~/PetNotes`,
`~/Library/Application Support/Krabik` and the `Krabik` preferences (`defaults delete Krabik`).

## About

An independent fan project, not made, endorsed or supported by Anthropic. Claude is a trademark of Anthropic. The
sprite is a hand-drawn approximation, not an official asset.

To build or change the pet, see [development](docs/DEVELOPMENT.md).

## License

[MIT](LICENSE). Sparkle, which comes with the app, has its [own license](https://github.com/sparkle-project/Sparkle/blob/2.x/LICENSE).
