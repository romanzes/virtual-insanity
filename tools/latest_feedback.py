"""Copy the newest completed Cabin Playtest session without changing device data."""
import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PACKAGE = "org.virtualinsanity.playtest"
ADB = ROOT / ".godot/platform-tools/adb.exe"


def device(*args):
    return subprocess.check_output([
        str(ADB) if ADB.exists() else "adb", "-d", "exec-out",
        "run-as", PACKAGE, *args
    ])


def retrieve(local=None, cached=False, expected=None):
    def read(name):
        return (local / name).read_bytes() if local else device("cat", "files/feedback/" + name)

    if local:
        if not local.exists():
            sys.exit("No feedback directory found.")
        names = [expected] if expected else [p.name for p in local.iterdir()]
    else:
        listing = device("ls", "-1", "files/feedback").decode().strip()
        names = listing.splitlines()
        if listing and not any(re.fullmatch(r"\d+-[a-f0-9]{8}", n) for n in names):
            sys.exit("Cannot list feedback. Check USB access and start a session. " + listing)
    ids = sorted((n for n in names if re.fullmatch(r"\d+-[a-f0-9]{8}", n)), reverse=True)
    for sid in ids:
        data = json.loads(read(sid + "/session.json"))
        if data["id"] != sid or data["game"] != "Cabin":
            sys.exit("Unexpected session metadata in " + sid)
        if not data.get("completed_utc"):
            print("Incomplete session (not reviewed):", sid, file=sys.stderr)
            continue
        out = ROOT / "feedback" / sid
        out.mkdir(parents=True, exist_ok=True)
        (out.parent / ".gdignore").touch(exist_ok=True)
        for note in data["notes"]:
            if "audio" in note:
                filename = note["audio"]
                if not re.fullmatch(r"note-\d{3,}\.wav", filename):
                    sys.exit("Unexpected recording name")
                audio = read(sid + "/" + filename)
                if audio[:4] != b"RIFF" or len(audio) != int.from_bytes(audio[4:8], "little") + 8:
                    sys.exit("Missing or incomplete recording " + filename)
                if not cached:
                    (out / filename).write_bytes(audio)
        result = out / "session.json"
        if not cached:
            result.write_text(json.dumps(data, indent=2, ensure_ascii=False), encoding="utf-8")
        print(result)
        print("Build", data["build"], "completed", data["completed_utc"])
        if not data["notes"]:
            print("Latest session is empty.")
        for note in data["notes"]:
            print(note["number"], note["part"], note.get("text", ""), note.get("audio", ""))
        return
    sys.exit("No completed Cabin Playtest session found.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--local", type=Path, help="Read a desktop user://feedback directory")
    parser.add_argument("--usb", action="store_true", help="Read directly over USB instead of Wi-Fi")
    args = parser.parse_args()
    if args.local or args.usb:
        retrieve(args.local)
    else:
        import wifi_sync
        expected = None
        try:
            if not wifi_sync.CONFIG.exists():
                raise OSError("No paired headset")
            config = json.loads(wifi_sync.CONFIG.read_bytes())
            wifi_sync.INBOX.mkdir(exist_ok=True)
            (wifi_sync.INBOX / ".gdignore").touch(exist_ok=True)
            expected = wifi_sync.sync(config)
            if expected is None:
                sys.exit("The connected headset has no completed sessions.")
            print("Verified against the paired headset over Wi-Fi.")
        except (OSError, ValueError, KeyError, TypeError) as error:
            print("Wi-Fi refresh failed:", error, file=sys.stderr)
            print("Showing the last PC copy only. Newer notes may be on the headset.", file=sys.stderr)
        retrieve(ROOT / "feedback", cached=True, expected=expected)
