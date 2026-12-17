# The window of the disk image, for dmgbuild.
files = ["build/Krabik.app"]
symlinks = {"Applications": "/Applications"}
icon = "build/Krabik.app/Contents/Resources/AppIcon.icns"
background = "build/dmg-background.png"
window_rect = ((200, 200), (600, 408))
icon_size = 112
text_size = 13
icon_locations = {"Krabik.app": (150, 190), "Applications": (450, 190)}
format = "UDZO"
