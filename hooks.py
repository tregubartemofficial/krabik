"""Add or remove the Claude Pet hooks in ~/.claude/settings.json. Usage: hooks.py install|remove"""

import json
import os
import shutil
import sys
import time

SETTINGS = os.environ.get("CLAUDE_SETTINGS", os.path.expanduser("~/.claude/settings.json"))
MARK = "Claude Pet.app/Contents/MacOS/ClaudePet"
# install.sh puts the app in ~/Applications, the .dmg in /Applications. The hook looks in both each time.
COMMAND = (
    f'P="$HOME/Applications/{MARK}"; [ -x "$P" ] || P="/Applications/{MARK}"; '
    '[ -x "$P" ] && "$P" --hook || true'
)
EVENTS = {
    "UserPromptSubmit": {},
    "PreToolUse": {"matcher": "*"},
    "PostToolUse": {"matcher": "*"},
    "PostToolUseFailure": {"matcher": "*"},
    "Stop": {},
    "SessionEnd": {},
    "Notification": {"matcher": "permission_prompt|elicitation_dialog|idle_prompt"},
    "PermissionRequest": {"matcher": "*", "waits": True},
}


def hook_for(options):
    hook = {"type": "command", "command": COMMAND, "timeout": 110 if options.get("waits") else 5}
    if not options.get("waits"):
        hook["async"] = True
    return hook


def without_pet(groups):
    kept = []
    for group in groups:
        hooks = [h for h in group.get("hooks", []) if MARK not in h.get("command", "")]
        if hooks or not group.get("hooks"):
            kept.append({**group, "hooks": hooks} if "hooks" in group else group)
    return kept


def main(action):
    settings = {}
    if os.path.exists(SETTINGS):
        with open(SETTINGS) as file:
            settings = json.load(file)
    before = json.dumps(settings)
    hooks = settings.get("hooks", {})
    for event, options in EVENTS.items():
        groups = without_pet(hooks.get(event, []))
        if action == "install":
            group = {"matcher": options["matcher"]} if "matcher" in options else {}
            group["hooks"] = [hook_for(options)]
            groups.append(group)
        if groups:
            hooks[event] = groups
        else:
            hooks.pop(event, None)
    if hooks:
        settings["hooks"] = hooks
    else:
        settings.pop("hooks", None)
    if json.dumps(settings) == before:
        print("Claude Code hooks: nothing to change")
        return
    os.makedirs(os.path.dirname(SETTINGS), exist_ok=True)
    if os.path.exists(SETTINGS):
        backup = f"{SETTINGS}.claude-pet-{int(time.time())}.bak"
        shutil.copy2(SETTINGS, backup)
        print(f"Backup: {backup}")
    temporary = SETTINGS + ".claude-pet.tmp"
    with open(temporary, "w") as file:
        json.dump(settings, file, indent=2, ensure_ascii=False)
        file.write("\n")
    if os.path.exists(SETTINGS):
        shutil.copymode(SETTINGS, temporary)
    os.replace(temporary, SETTINGS)
    print(f"Claude Code hooks: {action} done")


if __name__ == "__main__":
    if len(sys.argv) != 2 or sys.argv[1] not in ("install", "remove"):
        sys.exit(__doc__)
    main(sys.argv[1])
