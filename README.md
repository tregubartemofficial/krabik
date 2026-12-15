# Claude Pet

A small pixel-art mascot that walks along the bottom of your macOS screen, above the Dock.
Plain Swift, no libraries. Chat is optional and is the only part that uses the network. Independent of any other project.

## Requirements

- macOS with Xcode Command Line Tools (`xcode-select --install`), which provide `swiftc`.

## Build

```sh
cd ~/ClaudePet
./build.sh
```

This compiles `ClaudePet.swift` (pet, physics, menu), `Activities.swift` (activities),
`Moods.swift` (emotions) and `Chat.swift` (chat) into the `ClaudePet` binary in the same folder.
Rebuild after every change to the source.

## Run

```sh
~/ClaudePet/ClaudePet &
```

The pet has no Dock icon. Look for the 🐾 icon in the menu bar.

## Quit

Menu bar 🐾 → **Quit Claude Pet**, or:

```sh
pkill -x ClaudePet
```

## Controls

| Action                                  | Result                                                        |
| --------------------------------------- | ------------------------------------------------------------- |
| Move the cursor nearby                  | Eyes follow it                                                |
| Rub the cursor over the pet (no button) | Happy eyes and hearts                                         |
| Click                                   | Jump                                                          |
| Double-click                            | Dance with notes                                              |
| Drag and hold                           | Arms go up, legs dangle                                       |
| Drag and shake left-right               | Dizzy, with stars                                             |
| Drag and release fast                   | Jetpack with flames and smoke, bounces off the sides          |
| Release high above ground               | Striped parachute (more than 150 px up and falling fast)      |
| No mouse or keyboard input for 60 s     | Falls asleep; wakes up with a hop when you return             |

On its own it walks, blinks and sometimes waves. Landing hard squashes it and raises dust.
The 🐾 menu can also start Dance, Wave, Jetpack, Parachute and Nap directly. Click the pet to end a nap.

## Activities

Every 20-50 seconds the pet picks something to do. Pick one yourself in the 🐾 menu.
Grabbing or clicking the pet interrupts it.

| Available after | Activities                                 |
| --------------- | ------------------------------------------ |
| Right away      | Skateboard, juggling a ball, coffee, hookah |
| 10 min          | Coding on a laptop                         |
| 20 min          | Guitar                                     |
| 30 min          | Lifting weights                            |
| 40 min          | Blowing bubbles                            |
| 50 min          | Umbrella in the rain                       |
| 60 min          | Campfire                                   |
| 70 min          | Fishing                                    |
| 80 min          | Birthday cake                              |

Time counts while the pet is running and is kept between launches.
**Unlock everything now** in the menu skips the wait. To start over, quit the pet and run
`defaults delete ClaudePet`.

## Chat

Press **⌥Space** in any app, or use 🐾 → Chat. Enter sends, Shift+Enter adds a line,
Esc or ⌥Space closes. The input grows with long messages.

- The pet thinks, then answers with one of 12 emotions. It can also do things you ask for:
  "play the guitar", "dance", "put the hookah on". Locked activities stay locked.
- Needs Claude Code, signed in: `curl -fsSL https://claude.ai/install.sh | bash`, then run `claude`.
- Runs `claude -p` with the Haiku model, so messages count towards your Claude plan limits.
- Claude gets your messages and the last 10 exchanges. It can search the web and read web pages,
  nothing else: no files, no commands, no screen.
- **Research:** "research X and save it". The bubble shows what it is searching and reading. You can close
  the bubble meanwhile: it comes back with the answer. 🐾 → Stop thinking cancels. Limit: 5 minutes.
- Links in answers open in the browser. Hover to see the full address.
- **Notes** are saved as `.md` files in `~/PetNotes`. The pet only adds new files there: it never
  overwrites, and cannot read or delete them. Click the link in the bubble or 🐾 → Open notes folder.
- The conversation is kept in memory only. 🐾 → Forget conversation clears it.
- The bubble closes by itself after 2 minutes without activity.

Test the answers from a terminal: `./ClaudePet --ask "How are you?"`

## Customize

Rebuild with `./build.sh` afterwards.

- `pixel`: size of one sprite pixel in points (default 3).
- `palette`: colors. `render(_:)`: the mascot, jetpack and parachute. `heartArt`, `noteArt`, ...: effects.
- `Activity` in `Activities.swift`: order, durations, `minutesPerUnlock`.
- `Brain` in `Chat.swift`: model, personality prompt, memory length. `HotKey`: the shortcut.
- `Mood` in `Moods.swift`: emotions.
- Constants at the top of `Pet`: gravity, speeds, thresholds, `sleepAfterSeconds`.

Check the artwork without running the pet (renders the poses into one image):

```sh
./ClaudePet --preview preview.png
```

## Start at login (optional)

System Settings → General → Login Items → **+** → pick `~/ClaudePet/ClaudePet`.

## Uninstall

Quit the pet, then `rm -rf ~/ClaudePet` and `defaults delete ClaudePet`.

## Notes

- The sprite is a hand-drawn approximation, not an official Anthropic asset.
- The pet shows on all Spaces. Drag it to another display to move it there.
- It reads only the cursor position and the time since the last input, not what you type.
  Only what you send in the chat bubble goes to Claude.
