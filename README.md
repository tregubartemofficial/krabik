# Claude Pet

A small pixel-art mascot that walks along the bottom of your macOS screen, above the Dock.
Plain Swift, no libraries. Chat is optional and is the only part that uses the network. Independent of any other project.

## Requirements

- macOS with Xcode Command Line Tools (`xcode-select --install`), which provide `swiftc`.

## Install

```sh
cd ~/ClaudePet
./install.sh
```

This builds `Claude Pet.app`, puts it in `~/Applications`, adds the Claude Code hooks (see below) and starts
the pet. Run it again after every change to the source. `./build.sh` only builds, into `build/`.

Start it later like any app: Spotlight → "Claude Pet". It has no Dock icon: look for 🐾 in the menu bar.
Quit: 🐾 → **Quit Claude Pet**.

| File                 | What is inside                                     |
| -------------------- | -------------------------------------------------- |
| `App.swift`          | Start, menu, command line options                  |
| `ClaudePet.swift`    | Drawing, physics, behaviour                        |
| `Activities.swift`   | Activities                                         |
| `Moods.swift`        | Emotions                                           |
| `Chat.swift`         | Chat, speech bubble, notes                         |
| `Store.swift`        | Settings, memory, reminders, pomodoro              |
| `ClaudeEvents.swift` | News from Claude Code                              |
| `CallWatcher.swift`  | Detects calls                                      |
| `hooks.py`           | Adds or removes hooks in `~/.claude/settings.json` |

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

Every 20-50 seconds (see Settings) the pet picks something to do. Pick one yourself in the 🐾 menu.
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
  and read its own notes. Nothing else: no other files, no commands, no screen.
- **Research:** "research X and save it". The bubble shows what it is searching and reading. You can close
  the bubble meanwhile: it comes back with the answer. 🐾 → Stop thinking cancels. Limit: 5 minutes.
- Links in answers open in the browser. Hover to see the full address.
- **Notes** are saved as `.md` files in `~/PetNotes`. The pet adds new files there and reads them
  when you ask about them. It never changes or deletes them. While it reads notes, web access is off. Click the link in the bubble or 🐾 → Open notes folder.
- The conversation is kept in memory only. 🐾 → Forget conversation clears it.
- The bubble closes by itself after 2 minutes without activity.

Test the answers from a terminal (add `STATE=file.json` to try memory and reminders):
`"build/Claude Pet.app/Contents/MacOS/ClaudePet" --ask "How are you?"`

## Claude Code news

The pet tells you when Claude Code finished a task that took 20 seconds or more, or waits for your permission.
**Go to chat** brings up the right VS Code window and opens that chat. VS Code may ask once whether the
Claude Code extension can open the link. For terminal sessions the button only brings up the app.
If you are already in VS Code or a terminal, a finished task is only a jump, without a bubble.

Four hooks in `~/.claude/settings.json` (UserPromptSubmit, Stop, PermissionRequest, Notification) write the
event name, project folder, app, session ID and time to a file that the pet reads and deletes. Prompts and
answers are not stored. The project path, app and session ID are used for the button below. `python3 hooks.py remove` removes the hooks. A backup is made before each change.

## Reminders, pomodoro, memory

- "Remind me in 20 minutes to call", "remind me tomorrow at 10:00 about the report". The bubble stays until you
  close it (click the pet). Reminders survive a restart. If the pet was not running, it tells you at the next start.
- 🐾 → Start pomodoro, or ask in chat: 25 minutes of focus, 5 of break, repeated until you stop it.
- The pet remembers facts you tell it, like your name or city (up to 40). 🐾 → Memory shows them: click to
  forget. They are stored on this Mac and sent to Claude with your chat messages.

## Do not disturb

- 🐾 → Do not disturb hides the pet for an hour or until you turn it off.
- During calls it hides by itself: when the camera is on, or an app uses the microphone for 6 seconds.
  VS Code and Apple system services are ignored, except FaceTime.
- News and reminders wait and appear afterwards.
- It cannot detect screen sharing without a camera or microphone. Hide it by hand then.

## Settings

🐾 → Settings: size, chat shortcut, playfulness, Claude Code news, hiding in calls, sounds, start at login.

## Customize

Run `./install.sh` afterwards.

- `palette`: colors. `render(_:)`: the mascot, jetpack and parachute. `heartArt`, `noteArt`, ...: effects.
- `Activity` in `Activities.swift`: order, durations, `minutesPerUnlock`.
- `Playfulness` in `Store.swift`: pauses between activities. `Shortcut`: available shortcuts.
- `Brain` in `Chat.swift`: model, personality prompt, conversation length.
- `Mood` in `Moods.swift`: emotions.
- Constants at the top of `Pet`: gravity, speeds, thresholds, `sleepAfterSeconds`.

Check the artwork without running the pet (renders the poses into one image):

```sh
"build/Claude Pet.app/Contents/MacOS/ClaudePet" --preview preview.png
```

## Uninstall

```sh
./install.sh --uninstall
```

Removes the hooks and the login item, and moves the app to Trash. Your data stays in `~/PetNotes`,
`~/Library/Application Support/ClaudePet` and the `ClaudePet` preferences (`defaults delete ClaudePet`).

## Notes

- The sprite is a hand-drawn approximation, not an official Anthropic asset.
- The pet shows on all Spaces. Drag it to another display to move it there.
- It reads only the cursor position and the time since the last input, not what you type.
  Only what you send in the chat bubble goes to Claude.
