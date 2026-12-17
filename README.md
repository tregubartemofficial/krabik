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

## Updates

The pet looks for a new version once a day and tells you about it: press **Update**. Or check with
🐾 → **Check for updates...**. 🐾 → Settings... → General → **Install updates by itself** skips the question. Each update
has a signature that the installed app checks. macOS may ask for access to the calendar again after an update.

Start it later like any app: Spotlight → "Krabik". It has no Dock icon: look for 🐾 in the menu bar.
Quit: 🐾 → **Quit Krabik**.

## Build it yourself

Needs the Xcode Command Line Tools (`xcode-select --install`). Plain Swift; the only library is
[Sparkle](https://sparkle-project.org), for the updates.

```sh
git clone https://github.com/tregubartemofficial/krabik.git
cd krabik
./install.sh
```

This builds `Krabik.app`, puts it in `~/Applications`, adds the Claude Code hooks and starts the pet. Run it again
after every change to the source. `./build.sh` only builds, into `build/`; `./dmg.sh` makes `build/Krabik.dmg`.

### Release

1. Change `CFBundleShortVersionString` in `Info.plist` and add a section to `CHANGELOG.md`. Commit and push.
2. `git tag v2.1.0 && git push origin v2.1.0`. GitHub Actions tests, builds and publishes it, and installed pets find it.

The secret `SPARKLE_PRIVATE_KEY` signs the updates. Keep a copy: without the key, installed pets accept no more updates.
With an Apple Developer ID, add the secrets named in `.github/workflows/release.yml` to notarize the app.

### Files

| File                   | What is inside                                     |
| ---------------------- | -------------------------------------------------- |
| `Sources/App.swift`    | Start, news, reminders                             |
| `Menu.swift`           | The 🐾 menu                                        |
| `SettingsWindow.swift`, `DataActions.swift` | Settings; export, import, backups |
| `Tools.swift`          | Command line options                               |
| `Tour.swift`           | The tour of the first start                        |
| `Sprite.swift`, `PetView.swift` | Drawing the mascot                        |
| `Pet.swift`, `PetMotion.swift`, `PetActions.swift` | State, physics and behaviour |
| `FrameClock.swift`, `EnergyMeter.swift` | 60 or 30 FPS, and what it costs   |
| `Activities.swift`, `Moments*.swift` | Activities and short scenes          |
| `Desk.swift`, `Roaming.swift` | Windows of other apps; sitting, leaping, hiding |
| `Drop.swift`           | Text, files and pictures dropped on the pet        |
| `Lab.swift`            | Experiments while the tests run                    |
| `Toy.swift`            | Toys to throw, and the game of fetch               |
| `Snowball.swift`       | The snowball: its flight, the splash, the melting  |
| `PaperPlane.swift`     | The paper plane that the pet throws by itself      |
| `Snus.swift`           | The can of VELO and the pouch caught with the mouth |
| `Bulbulator.swift`     | The glass that bubbles, and the cloud after it    |
| `Rubik.swift`, `Photo.swift`, `Painting.swift` | The cube that is really solved; the instant camera; the easel |
| `Stage.swift`          | Meditation and the DJ set                          |
| `CursorGames.swift`    | Grabbing the cursor, jumping for it, the pounce     |
| `Box.swift`            | The cardboard box it unfolds after eight quick clicks        |
| `CactusRun.swift`      | A small secret                                     |
| `Reading.swift`        | The big book and the page under the magnifier      |
| `Catalog.swift`        | Pictures of all animations                         |
| `Carry.swift`          | Taking things out from behind the back, and hiding them there |
| `Scarf.swift`          | Putting the scarf on and taking it off             |
| `Spaces.swift`         | Keeps the windows on every desktop                 |
| `Muted.swift`          | Switching scenes off                               |
| `Moods.swift`          | Emotions                                           |
| `Transitions.swift`    | Smooth changes between scenes and poses            |
| `Brain.swift`, `Reply.swift` | Talks to Claude, reads the answer            |
| `Chat.swift`, `ChatLayout.swift`, `Bubble.swift` | Chat and speech bubble   |
| `Reader.swift`         | Window for long answers                            |
| `Notes.swift`          | Notes in `~/PetNotes`                              |
| `Store.swift`          | Settings, memory, reminders, pomodoro              |
| `Archive.swift`        | File versions, backups                             |
| `ClaudeEvents.swift`, `HookSetup.swift` | News from Claude Code, its hooks  |
| `CallWatcher.swift`    | Detects calls                                      |
| `VideoWatcher.swift`   | Notices a video on the full screen                 |
| `Headphones.swift`     | Notices connected headphones                       |
| `Permissions.swift`    | What can be allowed from the bubble                |
| `GitHub.swift`         | CI and review requests                             |
| `Meetings.swift`       | Meeting reminders from the calendar                |
| `Notifications.swift`  | Mac notifications                                  |
| `Limits.swift`         | Claude plan limits                                 |
| `Tips.swift`           | Tips about long and forgotten chats                |
| `Clipboard.swift`      | Actions for copied text                            |
| `Health.swift`, `HealthForm.swift` | Water and exercise, window with your data |
| `Tests/`, `check.sh`   | Unit tests and the smoke check                     |
| `Connect.swift`        | Installs and signs in Claude Code and gh; finds them |
| `Updates.swift`        | New versions, with Sparkle                         |
| `get.sh`               | The install command                                |
| `dmg.sh`, `appcast.sh`, `sparkle.sh` | Disk image, update feed, Sparkle     |

## Controls

| Action                                  | Result                                                        |
| --------------------------------------- | ------------------------------------------------------------- |
| Move the cursor nearby                  | Eyes follow it                                                |
| Rub the cursor over the pet (no button) | Happy eyes and hearts                                         |
| Click                                   | Jump                                                          |
| Right-click                             | Choose a toy to throw                                         |
| Double-click                            | Dance with notes                                              |
| Drag and hold                           | Arms go up, legs dangle                                       |
| Drag and shake left-right               | Dizzy, with stars                                             |
| Drag and release fast                   | Jetpack with flames and smoke, bounces off the sides          |
| Release high above ground               | Striped parachute (more than 150 px up and falling fast)      |
| No mouse or keyboard input for 60 s     | Falls asleep; opens its eyes and stretches                    |

On its own it walks, blinks and sometimes waves. Landing hard squashes it and raises dust.
The 🐾 menu can also start Dance, Wave, Jetpack, Parachute, Nap, Snus and Bulbulator directly. Click the pet to end a nap.
It likes to be stroked before a dance.

## On your windows

When a window has free space above it, the pet leaps onto its top edge and sits there with its legs hanging over.
It moves along with the window, follows you to another one, leaps between windows, ducks behind the active one and
peeks out from the side. Drop the pet on an edge to put it there yourself. If the window closes, the pet falls.

When Claude Code waits for your answer, the pet peeks out from the side of the active window and waves, for up to
2 minutes. A window that fills the screen has no room around it: then the pet looks in from the side of the screen.
It stops when you answer in the bubble, click the pet or drag it away.

This needs **no Accessibility or Screen Recording permission**: macOS tells every app where windows are. The pet reads
only their positions and which app is in front, never titles or contents. 🐾 → Quick settings → Use windows turns it
off.

## Toys

Right-click the pet, or use 🐾 → Throw a toy: a ball, a ball of yarn or a paper plane. Take it with the cursor and
throw it. The pet runs after it, sometimes hits it back (up to 3 times), then catches it and brings it to the cursor.

The ball bounces high, the yarn soon stops, and the plane glides. A toy that you only put down is left alone. You can
take a toy from the pet's arms. It goes away after 2 minutes without play, or with Put away. The pet stops playing
when it has news for you, and does not play when the Claude session limit is used up.

## Drag and drop

Drop something on the pet:

| What           | Buttons                                                             |
| -------------- | ------------------------------------------------------------------- |
| Text           | Explain, Translate, Save (a note in `~/PetNotes`)                   |
| File or folder | What is it for?                                                     |
| Picture        | Describe                                                            |

- Nothing goes to Claude before you press a button. Save stays on the Mac.
- Of a file Claude gets the name, type, size and up to 20,000 characters of text (also from PDF, Word and RTF). Of a
  folder it gets the names inside. Of other files it gets no content.
- Pictures are made smaller first, without the place and camera data of the photo.
- Files that look like secrets (`.env`, keys, `.ssh`, names with "password" or "token") are refused.
- Answers are in your language, see Copied text.

## Activities

Every 20-50 seconds (2-5 minutes in Calm, see Settings) the pet picks something to do. Pick one yourself in 🐾 → Do something, where they are sorted into groups.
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

Every animation with its name, as pictures: [activities](docs/animations/1-activities.png),
[little habits](docs/animations/2-little-habits.png), [cursor games](docs/animations/3-cursor-games.png),
[Claude Code](docs/animations/4-claude-code.png), [rare visitors](docs/animations/5-rare-visitors.png),
[time and season](docs/animations/6-time-and-season.png), [moods](docs/animations/7-moods.png),
[moves](docs/animations/8-moves.png). After a change, draw them again:
`"build/Krabik.app/Contents/MacOS/Krabik" --catalog docs/animations`.

Time counts while the pet is running and is kept between launches.
**Unlock everything now** in the menu skips the wait. To start over, quit the pet and run
`defaults delete Krabik`.

Things the pet holds, such as the skateboard, the hookah, the guitar or the magnifier, come out from behind its back and go back there.
The winter scarf does too: the pet pulls it over the head and throws the loose end over. With busy hands it just winds itself on.

Activities have persistent random variations: most of a skateboard ride is calm, with a rare ollie, kickflip, shove-it, manual or fall, coffee can spill,
the laptop can succeed or smoke, fishing catches several surprises, and other scenes have alternate endings.
Between activities the pet also plays short scenes such as stretching, sneezing, sweeping, a smoke break, a pouch of snus, a bulbulator, chasing the cursor,
high-fiving, finding visitors and reacting to the time, season, battery and network. Rare visitors appear every
30-90 minutes; UFOs and portals are rarer still. Poses, accessories and particle effects are mixed independently.

When the sound of the Mac moves to headphones, by cable, USB or Bluetooth, the pet puts on its own and nods to the
music. It skips this during calls, in chat and while it shows what Claude Code is doing. Bluetooth does not tell
headphones from speakers, so a speaker without "speaker" or a similar word in its name counts as headphones too.

Falling snow in winter is off at first: 🐾 → Settings... → Scenes → Falling snow.

**Too much?** In Calm the pet also rests at least 90 seconds between cursor games and offers a high five at most once in
5 minutes. 🐾 → Settings... → Scenes switches off a whole group or single scenes: activities, little
habits, cursor games, Claude Code, rare visitors, time and season. The pet no longer starts them by itself;
🐾 → Do something still can. Origami, the kite and reading a book start switched off. Switching off a Claude Code scene does not switch off its bubble.

## Chat

Press **⌥Space** in any app, or use 🐾 → Chat. Enter sends, Shift+Enter adds a line,
Esc or ⌥Space closes. The input grows with long messages.

- The pet thinks, then answers with one of 12 emotions. It can also do things you ask for:
  "play the guitar", "dance", "put the hookah on". Locked activities stay locked.
- Needs Claude Code, signed in: the **Connect** button does both.
- Runs `claude -p` with the Haiku model, so messages count towards your Claude plan limits.
- Claude gets your messages and the last 10 exchanges. It can search the web and read web pages,
  and read its own notes. Nothing else: no other files, no commands, no screen.
- **Research:** "research X and save it". The bubble shows what it is searching and reading. You can close
  the bubble meanwhile: it comes back with the answer. 🐾 → Stop thinking cancels. Limit: 5 minutes.
- Links in answers open in the browser. Hover to see the full address.
- **Notes** are saved as `.md` files in `~/PetNotes`. The pet adds new files there and reads them
  when you ask about them. It never changes or deletes them. While it reads notes, web access is off. Click the link in the bubble or 🐾 → Open notes folder.
- **Long answers** scroll in the bubble. **Open in a window** shows the whole text in a normal window.
- Without Claude Code the bubble offers to install it. Offline it says so, and a message that could not be
  sent goes back into the input.
- The conversation is kept in memory only. 🐾 → Forget conversation clears it.
- The bubble closes by itself after 2 minutes without activity.

Test the answers from a terminal (add `STATE=file.json` to try memory and reminders):
`"build/Krabik.app/Contents/MacOS/Krabik" --ask "How are you?"`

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
Nothing of this leaves the Mac. 🐾 → Settings... → Claude → Disconnect removes the hooks. A backup is made before each change.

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
the end of the chat and puts it on the clipboard, so you can paste it into a new chat. 🐾 → Settings... →
Claude turns the tips off. Check a transcript by hand: `Krabik --context path/to/chat.jsonl` (with `SUMMARY=1` it
also writes the summary).

## GitHub

Every 90 seconds the pet checks the watched repositories through the GitHub CLI, `gh`: press **Connect GitHub** in the tour or in Settings. It tells you when:

- a workflow fails on `dev`, `stage`, `staging`, `prod`, `main` or `master`, or a run started by you fails on any branch;
- that workflow is green again;
- someone requests your review, in any repository.

🐾 → GitHub shows the latest runs and reviews. To watch a repository, pick it in
🐾 → GitHub → Watched repositories → Choose..., or add its name or link in 🐾 → Settings... → GitHub.

## Meetings

The pet reads the calendars of the Mac: 10 minutes before a meeting it tells you about it, with a **Join** button for
the link, and 1 minute before it shows both again. 🐾 → Meetings lists the next 24 hours; click one to join.

For Google Calendar, add the account in System Settings → Internet Accounts and turn on Calendars, then allow
Krabik when macOS asks.

- Links: Google Meet, Zoom, Teams, Webex, Whereby, Jitsi. Other links are not offered, because anyone can send an
  invitation.
- Skipped: all-day events, invitations you declined, and entries with no link and no other people.
- The link also appears during a call, so you do not miss the next one, but not in Do not disturb.
- Changes in Google arrive with a delay, so a meeting made minutes before it starts can be missed.
- The app is signed ad hoc, so macOS may ask for access again after each `./install.sh`.

## Copied text

Copy text in any app and press **⌃⌥C**: Translate, Explain, Shorten or Polish. **Copy** puts the result on the
clipboard. Translate goes from your language to English, and from other languages to yours: the language of
the Mac, or the one in 🐾 → Settings... → General. The text goes to Claude only after you pick an action. Text
that a password manager marks as secret is refused.

## Water and exercise

🐾 → Health → Set up: weight, activity, glass size, your day, exercise level and what to go easy on.

- **Water:** the goal is 30 ml per kg plus extra for training, or your own number. A reminder comes at most once an
  hour, only during your day, only when you are at the Mac and behind schedule.
- **Exercise:** after 45-120 minutes at the Mac the pet suggests a short exercise. It waits while a pomodoro focus
  runs. Five minutes away from the Mac count as a break.
- In chat: "I drank 300 ml", "I did the squats". The menu shows today's numbers and the streak.
- The data stays in `~/Library/Application Support/Krabik/health.json`. Chat messages include only today's
  water, goal, glass size and number of breaks, not your weight.

The goal is a rough estimate, not medical advice.

## Reminders, pomodoro, memory

- "Remind me in 20 minutes to call", "remind me tomorrow at 10:00 about the report". The bubble stays until you
  close it (click the pet). Reminders survive a restart. If the pet was not running, it tells you at the next start.
- 🐾 → Start pomodoro, or ask in chat: 25 minutes of focus, 5 of break, repeated until you stop it.
- The pet remembers facts you tell it, like your name or city (up to 40). 🐾 → Memory shows them: click to
  forget. They are stored on this Mac and sent to Claude with your chat messages.

## Your data

🐾 → Settings... → Privacy:

- **Export** writes memory, reminders and health data into one JSON file, as plain text. **Import** reads it, on this
  or another Mac. It replaces the current data, which is kept as a backup. Reminders from the past are skipped.
- **Backups** are made once a day and before every import or restore, in
  `~/Library/Application Support/Krabik/Backups`. The last 10 stay.
- If `state.json` or `health.json` is damaged, the pet restores it from the newest backup, tells you, and keeps the
  old file next to it. Both files have a `version`; a file from a newer app is copied before it is changed.
- **Forget everything** also erases the facts in the backups. A single forgotten fact stays in older backups until
  they are replaced. Notes, settings and unlocked activities are not part of the export.

## Do not disturb

- 🐾 → Do not disturb hides the pet for an hour or until you turn it off.
- During calls it hides by itself: when the camera is on, or an app uses the microphone for 6 seconds.
  VS Code and Apple system services are ignored, except FaceTime.
- It also hides while a video fills the screen the pet is on, and stays away during a pause until you leave the
  full screen. Other full screen apps, like an editor, do not hide it.
- News and reminders wait and appear afterwards. Only the link of a starting meeting is shown meanwhile.
- It cannot detect screen sharing without a camera or microphone. Hide it by hand then.

## Settings

🐾 → Settings... opens a window. Changes apply at once.

| Tab     | What is there                                                                          |
| ------- | -------------------------------------------------------------------------------------- |
| General | Size, animation, updates, language, shortcuts, sound, notifications, meetings, calls, videos, start at login |
| Scenes  | Playfulness, using windows, and which scenes the pet may start by itself                              |
| Claude  | Connection, reactions to Claude Code, Allow and Deny in the bubble, session limit, tips about chats |
| GitHub  | News from GitHub and the watched repositories                                          |
| Health  | Water and exercise reminders, your data                                                |
| Privacy | What the pet remembers, export, import, backups                                        |

🐾 → Quick settings has the ones you may need on the go: sound, playfulness, windows, Claude Code,
notifications, meetings, calls and videos.

**Animation:** in Auto the pet is drawn at 60 FPS while it moves fast and at 30 FPS at rest, in Low Power Mode and
when the Mac is hot. Nothing is drawn while the pet is hidden or covered. Measure it (this process only, without the
window server; a second pet appears for a moment):

```sh
SCENE=rest FPS=auto "build/Krabik.app/Contents/MacOS/Krabik" --energy 20
```

`SCENE` is `rest`, `walk`, `sleep` or `laptop`; `FPS` is `auto`, `60` or `30`. Single results vary: repeat them.

## Customize

Run `./install.sh` afterwards.

- `palette`: colors. `render(_:)`: the mascot, jetpack and parachute. `heartArt`, `noteArt`, ...: effects.
- `Activity` in `Activities.swift`: order, durations, `minutesPerUnlock`.
- `Playfulness` in `Store.swift`: pauses between activities. `Shortcut`: available shortcuts.
- `Brain` in `Brain.swift`: model, personality prompt, conversation length.
- `Mood` in `Moods.swift`: emotions.
- Constants at the top of `Pet`: gravity, speeds, thresholds, `sleepAfterSeconds`.

Run `./check.sh` after a change. It runs the unit tests (they need the full Xcode), builds the app, draws every preview
picture and fails if one is missing or blank. It uses a temporary data folder (`KRABIK_DATA`), so the running pet
is not affected.

Check the artwork without running the pet (renders the poses into one image):

```sh
"build/Krabik.app/Contents/MacOS/Krabik" --preview preview.png
"build/Krabik.app/Contents/MacOS/Krabik" --preview-activities activities.png
"build/Krabik.app/Contents/MacOS/Krabik" --preview-change change.png
GROUP=rare "build/Krabik.app/Contents/MacOS/Krabik" --preview-moments moments.png
```

## Uninstall

🐾 → Settings... → Claude → Disconnect removes the hooks, then quit the pet and move it to Trash. If you built it
yourself, `./install.sh --uninstall` does all of that. Your data stays in `~/PetNotes`,
`~/Library/Application Support/Krabik` and the `Krabik` preferences (`defaults delete Krabik`).

## Notes

- An independent fan project, not made, endorsed or supported by Anthropic. Claude is a trademark of Anthropic. The
  sprite is a hand-drawn approximation, not an official asset.
- The pet shows on all Spaces. Drag it to another display to move it there.
- It reads only the cursor position, the time since the last input and the positions of windows, not what you type.
  Only what you send in the chat bubble or choose for copied and dropped things goes to Claude.

## License

[MIT](LICENSE). Sparkle, which comes with the app, has its [own license](https://github.com/sparkle-project/Sparkle/blob/2.x/LICENSE).
