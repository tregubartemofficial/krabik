# Krabik: development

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
| `Display.swift`        | The monitors; tests replace them                   |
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
| `StatusStrip.swift`    | What the chats do, in a bubble above the pet        |
| `Motion.swift`         | Reduced motion, and VoiceOver announcements        |
| `CallWatcher.swift`    | Detects calls                                      |
| `VideoWatcher.swift`   | Notices a video on the full screen                 |
| `Headphones.swift`     | Notices connected headphones                       |
| `Permissions.swift`    | What can be allowed from the bubble                |
| `GitHub.swift`         | CI, review requests and your pull requests         |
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

## Command line tools

- Draw the pictures of all animations again after a change:
  `"build/Krabik.app/Contents/MacOS/Krabik" --catalog docs/animations`.
- Test the answers from a terminal (add `STATE=file.json` to try memory and reminders):
  `"build/Krabik.app/Contents/MacOS/Krabik" --ask "How are you?"`
- Check a transcript by hand: `Krabik --context path/to/chat.jsonl` (with `SUMMARY=1` it
  also writes the summary).

## Energy

Measure the cost of the drawing (this process only, without the window server; a second pet appears for a moment):

```sh
SCENE=rest FPS=auto "build/Krabik.app/Contents/MacOS/Krabik" --energy 20
```

`SCENE` is `rest`, `walk`, `sleep` or `laptop`; `FPS` is `auto`, `60` or `30`. Single results vary: repeat them.
