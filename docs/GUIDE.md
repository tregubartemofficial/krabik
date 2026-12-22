# Krabik: user guide

Everything the pet does. To install it, see the [README](../README.md).

- [Controls](#controls)
- [On your windows](#on-your-windows)
- [Toys](#toys)
- [Drag and drop](#drag-and-drop)
- [Activities](#activities)
- [Chat](#chat)
- [Claude Code news](#claude-code-news)
- [Claude limits](#claude-limits)
- [Tips about chats](#tips-about-chats)
- [GitHub](#github)
- [Meetings](#meetings)
- [Copied text](#copied-text)
- [Water and exercise](#water-and-exercise)
- [Reminders, pomodoro, memory](#reminders-pomodoro-memory)
- [Your data](#your-data)
- [Do not disturb](#do-not-disturb)
- [Settings](#settings)
- [Accessibility](#accessibility)

## Controls

| Action                                  | Result                                                        |
| --------------------------------------- | ------------------------------------------------------------- |
| Move the cursor nearby                  | Eyes follow it                                                |
| Rub the cursor over the pet (no button) | Happy eyes and hearts                                         |
| Keep the cursor on the pet              | Shows what the Claude Code chats do                           |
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

The pet shows on all Spaces. Drag it to another display to move it there.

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
| 160-180 min     | Kite, planting a flower, sandcastle, DJ set, robot |

Every animation with its name, as pictures: [activities](animations/1-activities.png),
[little habits](animations/2-little-habits.png), [cursor games](animations/3-cursor-games.png),
[Claude Code](animations/4-claude-code.png), [rare visitors](animations/5-rare-visitors.png),
[time and season](animations/6-time-and-season.png), [moods](animations/7-moods.png),
[moves](animations/8-moves.png).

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

- The answer appears while Claude is still writing it.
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

## Claude Code news

When Claude Code finishes, you get a Mac notification with the first line of the answer. Click it to open that
chat. When Claude waits for you, the pet shows a bubble. If Mac notifications are off, the pet uses a bubble for
finished tasks too, but only for tasks of 20 seconds or more and when you are not in VS Code or a terminal.

The ECC plugin sends its own notifications, which open Script Editor when clicked. To turn them off, add
`"ECC_DISABLED_HOOKS": "stop:desktop-notify"` to `env` in `~/.claude/settings.json`.

- **Go to chat** brings up the right VS Code window and opens that chat. VS Code may ask once whether the
  Claude Code extension can open the link. For terminal sessions the button only brings up the app.
- **Allow / Deny** appear for chats in VS Code and in a terminal when the action is on a short safe list **and** fits
  in the bubble completely. The prompt in Claude Code stays open too: the first answer counts. `claude -p` and the SDK
  have no prompt, so the pet does not hold them up. The buttons wake up after a
  moment, so a stray click does nothing. Everything else only gets **Go to chat**.
- Safe list (`Permissions.swift`): lint, typecheck, test, build and format scripts of pnpm, npm, yarn and bun; swift
  test and build; cargo test, build, check, clippy and fmt; go test, build and vet; git status, diff, log, show; ls; small edits inside the project; reading a file; web search and https pages. Never: names that
  look like secrets, `.git`, `.github`, `.claude`, `.husky`, `package.json`, `Cargo.toml` and similar files, shell scripts, pipes or redirects.
- **Chats above the pet:** keep the cursor on the pet for a moment, and a small bubble shows what each working chat does and for how long, like
  "krabik: running tests, 3 min". The time is since your last message. Chats that wait for you come first, with a
  tall red mark. Click a line to open its chat. It gives way to the speech bubble.
  🐾 → Settings... → Claude can also show it all the time when two or more chats work, when any works, or never.
- 🐾 → Claude Code lists the chats of the last 12 hours with the same words: ❗ waiting, ⏳ working, 💤 quiet, ✅ done.
  Click to open. A chat that you stop with Esc counts as done. A chat is quiet after 20 minutes without news, or 90
  minutes when its last news was the start of a command: it may have been closed.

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
token usage of the last answer and the context window of the model: 1M tokens, or 200k for Haiku 4.5 and older models). It tells you once at 70% and once at 90%
that a new chat would be better. If you come back to a chat after 3 days or more and it already holds 20% of the
context or more, it tells you that the old context may be out of date.

The bubble has a **Write a summary** button: Haiku writes a short note (goal, done, open problems, next steps) from
the end of the chat and puts it on the clipboard, so you can paste it into a new chat. 🐾 → Settings... →
Claude turns the tips off.

## GitHub

Every 90 seconds the pet checks the watched repositories through the GitHub CLI, `gh`: press **Connect GitHub** in the tour or in Settings. It tells you when:

- a workflow fails on `dev`, `stage`, `staging`, `prod`, `main` or `master`, or a run started by you fails on any branch;
- that workflow is green again;
- someone requests your review, in any repository;
- someone approves your open pull request or asks for changes, in any repository;
- your pull request gets a conflict, unless it is a draft.

🐾 → GitHub shows the latest runs, reviews and your open pull requests. To watch a repository, pick it in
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
| General | Size, animation, motion, updates, language, shortcuts, sound, notifications, meetings, calls, videos, start at login |
| Scenes  | Playfulness, using windows, and which scenes the pet may start by itself                              |
| Claude  | Connection, reactions to Claude Code, Allow and Deny in the bubble, session limit, tips about chats |
| GitHub  | News from GitHub and the watched repositories                                          |
| Health  | Water and exercise reminders, your data                                                |
| Privacy | What the pet remembers, export, import, backups                                        |

🐾 → Quick settings has the ones you may need on the go: sound, playfulness, windows, Claude Code,
notifications, meetings, calls and videos.

**Animation:** in Auto the pet is drawn at 60 FPS while it moves fast and at 30 FPS at rest, in Low Power Mode and
when the Mac is hot. Nothing is drawn while the pet is hidden or covered.

## Accessibility

- **Reduce motion:** when it is on in System Settings → Accessibility → Motion, the pet stays in place and starts nothing
  by itself: no walks, games, scenes or reactions to Claude Code. News, the chat and everything in 🐾 → Do something
  still work, and answers appear at once instead of letter by letter. 🐾 → Settings... → General → **Motion** can
  also be set to Full or Reduced, whatever macOS says.
- **VoiceOver** reads news and answers aloud. The pet, the buttons in the bubble, the chats above the pet and the signs
  in the menus have names. Pressing the pet opens the chat.
