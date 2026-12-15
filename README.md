# Claude Pet

A small pixel-art mascot that walks along the bottom of your macOS screen, above the Dock.
Plain Swift, no dependencies, no network access. Independent of any other project.

## Requirements

- macOS with Xcode Command Line Tools (`xcode-select --install`), which provide `swiftc`.

## Build

```sh
cd ~/ClaudePet
./build.sh
```

This compiles `ClaudePet.swift` (pet, physics, menu) and `Activities.swift` (activities) into the `ClaudePet` binary in the same folder.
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

## Customize

Rebuild with `./build.sh` afterwards.

- `pixel`: size of one sprite pixel in points (default 3).
- `palette`: colors. `render(_:)`: the mascot, jetpack and parachute. `heartArt`, `noteArt`, ...: effects.
- `Activity` in `Activities.swift`: order, durations, `minutesPerUnlock`.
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
