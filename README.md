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
| `Permissions.swift`  | What can be allowed from the bubble                |
| `GitHub.swift`       | CI and review requests                             |
| `Notifications.swift` | Mac notifications                                 |
| `Limits.swift`       | Claude plan limits                                 |
| `Tips.swift`         | Tips about long and forgotten chats                |
| `Clipboard.swift`    | Actions for copied text                            |
| `Health.swift`       | Water, exercise                                    |
| `Transitions.swift`  | Smooth changes between scenes and poses            |
| `HealthForm.swift`   | Window with your data                              |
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
| No mouse or keyboard input for 60 s     | Falls asleep; opens its eyes and stretches                    |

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
| 85-105 min      | Reading, painting, watering a plant, telescope, cooking noodles |
| 110-130 min     | Meditation, headphone disco, Rubik's cube, chess, magic trick |
| 135-155 min     | Photography, origami, knitting, picnic, hammock |
| 160-185 min     | Kite, treasure hunt, planting a flower, sandcastle, DJ set, robot |

Time counts while the pet is running and is kept between launches.
**Unlock everything now** in the menu skips the wait. To start over, quit the pet and run
`defaults delete ClaudePet`.

Activities have persistent random variations: the skateboard can land a trick or fall, coffee can spill,
the laptop can succeed or smoke, fishing catches several surprises, and other scenes have alternate endings.
Between activities the pet also plays short scenes such as stretching, sneezing, sweeping, chasing the cursor,
high-fiving, finding visitors and reacting to the time, season, battery and network. Rare visitors appear every
30-90 minutes; UFOs and portals are rarer still. Poses, accessories and particle effects are mixed independently.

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

When Claude Code finishes, you get a Mac notification with the first line of the answer. Click it to open that
chat. When Claude waits for you, the pet shows a bubble. If Mac notifications are off, the pet uses a bubble for
finished tasks too, but only for tasks of 20 seconds or more and when you are not in VS Code or a terminal.

The ECC plugin sends its own notifications, which open Script Editor when clicked. To turn them off, add
`"ECC_DISABLED_HOOKS": "stop:desktop-notify"` to `env` in `~/.claude/settings.json`.

- **Go to chat** brings up the right VS Code window and opens that chat. VS Code may ask once whether the
  Claude Code extension can open the link. For terminal sessions the button only brings up the app.
- **Allow / Deny** appear for VS Code chats when the action is on a short safe list **and** fits in the bubble
  completely. The prompt in VS Code stays open too: the first answer counts. The buttons wake up after a
  moment, so a stray click does nothing. Everything else only gets **Go to chat**.
- Safe list (`Permissions.swift`): lint, typecheck, test, build and format scripts of pnpm; git status, diff,
  log, show; ls; small edits inside the project; reading a file; web search and https pages. Never: names that
  look like secrets, `.git`, `.github`, `.claude`, `.husky`, `package.json`, shell scripts, pipes or redirects.
- 🐾 → Claude Code lists the chats of the last 12 hours: ❗ waiting, ⏳ working, ✅ done. Click to open.

Eight hooks in `~/.claude/settings.json` (UserPromptSubmit, PreToolUse, PostToolUse, PostToolUseFailure, Stop,
SessionEnd, Notification, PermissionRequest) tell the pet what happens. They pass the event, project folder,
app, session ID, transcript path, the first line of the answer and, for a permission, the requested action.
The pet deletes each event after reading it. It reads chat titles from the transcripts when you open the menu.
Nothing of this leaves the Mac. `python3 hooks.py remove` removes the hooks. A backup is made before each change.

The pet turns tool events into local animation categories: reading, searching, coding, testing, building, Git,
deploying and failures. In plan mode it draws blueprints instead, holds the sheet up when the plan is ready and
rolls it up when you approve it. Raw commands and tool input are not saved in its event files.

## Claude limits

The number next to 🐾 is how much of the 5-hour session limit is used. 🐾 → Claude limits shows the week too and
when they reset. The pet warns you at 80% and 95%.
Its energy follows the session limit: from 80% it walks slowly and yawns under a low battery, from 95% it sleeps
under a blanket, and after the reset it recharges. You can still chat, play and drag it at any time. It asks `claude -p "/usage"` every 5 minutes, which uses no
tokens. You can also ask in chat: "how much of my limit is left?"

## Tips about chats

After Claude finishes, the pet reads the end of the chat transcript and estimates how full the context is (from the
token usage of the last answer; 200k tokens, or 1M if the chat is bigger). It tells you once at 70% and once at 90%
that a new chat would be better. If you come back to a chat after 3 days or more and it already holds 20% of the
context or more, it tells you that the old context may be out of date.

The bubble has a **Write a summary** button: Haiku writes a short note (goal, done, open problems, next steps) from
the end of the chat and puts it on the clipboard, so you can paste it into a new chat. 🐾 → Settings → Tips about
chats turns the tips off. Check a transcript by hand: `ClaudePet --context path/to/chat.jsonl` (with `SUMMARY=1` it
also writes the summary).

## GitHub

Every 90 seconds the pet checks the watched repositories through `gh`, which must be signed in. It tells you when:

- a workflow fails on `dev`, `stage`, `staging`, `prod`, `main` or `master`, or a run started by you fails on any branch;
- that workflow is green again;
- someone requests your review, in any repository.

🐾 → GitHub shows the latest runs and reviews. To watch a repository, copy its link, then choose
Watched repositories → Add from copied link.

## Copied text

Copy text in any app and press **⌃⌥C**: Translate, Explain, Shorten or Polish. **Copy** puts the result on the
clipboard. Translate goes from Ukrainian to English, and from other languages to Ukrainian (change it with
`defaults write ClaudePet homeLanguage Spanish`). The text goes to Claude only after you pick an action. Text
that a password manager marks as secret is refused.

## Water and exercise

🐾 → Health → Set up: weight, activity, glass size, your day, exercise level and what to go easy on.

- **Water:** the goal is 30 ml per kg plus extra for training, or your own number. A reminder comes at most once an
  hour, only during your day, only when you are at the Mac and behind schedule.
- **Exercise:** after 45-120 minutes at the Mac the pet suggests a short exercise. It waits while a pomodoro focus
  runs. Five minutes away from the Mac count as a break.
- In chat: "I drank 300 ml", "I did the squats". The menu shows today's numbers and the streak.
- The data stays in `~/Library/Application Support/ClaudePet/health.json`. Chat messages include only today's
  water, goal, glass size and number of breaks, not your weight.

The goal is a rough estimate, not medical advice.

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

🐾 → Settings: size, shortcuts, playfulness, Claude Code news, Allow and Deny in the bubble, GitHub, hiding in calls, sound (choosing one plays it), start at login.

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
"build/Claude Pet.app/Contents/MacOS/ClaudePet" --preview-activities activities.png
"build/Claude Pet.app/Contents/MacOS/ClaudePet" --preview-change change.png
GROUP=rare "build/Claude Pet.app/Contents/MacOS/ClaudePet" --preview-moments moments.png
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
