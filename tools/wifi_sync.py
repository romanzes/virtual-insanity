"""USB bootstrap and LAN-only receiver for Cabin Playtest. Python 3.11+."""
import argparse
import ipaddress
import json
import os
from pathlib import Path
import re
import secrets
import shutil
import socket
import ssl
import struct
import subprocess
import sys
import tempfile
import time

from latest_feedback import ADB, PACKAGE, ROOT

STATE = ROOT / ".godot" / "cabin-sync"
CONFIG = STATE / "pc.json"
INBOX = ROOT / "feedback"
PORT = 39741
NAME = "cabin.local"


def local_ip(address):
    ip = ipaddress.IPv4Address(address)
    if not any(ip in ipaddress.ip_network(n) for n in ("10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16", "127.0.0.0/8")):
        raise ValueError("Expected a private LAN address")
    return str(ip)


def credentials(address):
    openssl = shutil.which("openssl") or r"C:\Program Files\Git\usr\bin\openssl.exe"
    with tempfile.TemporaryDirectory(dir=STATE) as tmp:
        key = Path(tmp) / "headset.key"
        cert = Path(tmp) / "headset.crt"
        subprocess.run([openssl, "req", "-x509", "-newkey", "rsa:2048", "-noenc",
                        "-days", "365", "-subj", "/CN=" + NAME,
                        "-addext", "subjectAltName=DNS:" + NAME,
                        "-keyout", str(key), "-out", str(cert)],
                       check=True, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
        return dict(address=local_ip(address), token=secrets.token_hex(32),
                    key=key.read_text(), cert=cert.read_text())


def pair():
    adb = [str(ADB) if ADB.exists() else "adb", "-d", "shell", "-T"]
    wifi = subprocess.check_output(adb + ["ip", "-4", "addr", "show", "wlan0"]).decode()
    match = re.search(r"inet ([0-9.]+)/", wifi)
    if not match:
        sys.exit("Connect the headset to Wi-Fi before pairing")
    config = credentials(match[1])
    app = adb + ["run-as", PACKAGE]
    payload = json.dumps(config).encode()
    subprocess.run(app + ["dd","of=files/wifi.tmp"], input=payload, check=True, stderr=subprocess.PIPE)
    subprocess.run(app + ["mv","files/wifi.tmp","files/wifi.json"], check=True)
    del config["key"]
    CONFIG.write_text(json.dumps(config), encoding="utf8")
    print("Paired", config["address"], "Restart Cabin Playtest to activate.")


def receive(conn, limit):
    size_bytes = read_exact(conn, 4)
    size, = struct.unpack("<I", size_bytes)
    if not 0 < size <= limit:
        raise ValueError("Unexpected frame size")
    return read_exact(conn, size)


def read_exact(conn, size):
    data = bytearray()
    while len(data) < size:
        block = conn.recv(min(65536, size - len(data)))
        if not block:
            raise ConnectionError("Incomplete transfer")
        data.extend(block)
    return bytes(data)


def save(conn, sid):
    manifest = receive(conn, 4_000_000)
    session = json.loads(manifest)
    if session["game"] != "Cabin" or session["id"] != sid or not session.get("completed_utc"):
        raise ValueError("Unexpected session")
    dest = INBOX / sid
    with tempfile.TemporaryDirectory(dir=INBOX) as directory:
        tmp = Path(directory)
        for note in session["notes"]:
            if "audio" not in note:
                continue
            name = note["audio"]
            if not re.fullmatch(r"note-[0-9]{3,}\.wav", name):
                raise ValueError("Unexpected audio name")
            wav = receive(conn, 32_000_000)
            if wav[:4] != b"RIFF" or wav[8:12] != b"WAVE" or int.from_bytes(wav[4:8],"little")+8 != len(wav):
                raise ValueError("Incomplete audio")
            (tmp / name).write_bytes(wav)
        (tmp / "session.json").write_bytes(manifest)
        # Publish the manifest last. Preserve earlier USB copies on conflicts.
        dest.mkdir(exist_ok=True)
        for file in tmp.iterdir():
            old = dest / file.name
            if old.exists():
                same = json.loads(old.read_bytes()) == session if file.suffix == ".json" else old.read_bytes() == file.read_bytes()
                if not same:
                    raise ValueError("Conflicting existing file " + str(old))
        for file in sorted(tmp.iterdir()):
            os.replace(file, dest / file.name)
    conn.sendall(b"OK")
    if receive(conn, 2) != b"OK":
        raise ValueError("Acknowledgment failed")
    (dest / ".synced").touch()
    print("Synced", sid, len(session["notes"]), "notes", flush=True)


def sync(config):
    context = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
    context.load_verify_locations(cadata=config["cert"])
    while True:
        with socket.create_connection((local_ip(config["address"]), PORT), timeout=4) as sock:
            sock.settimeout(12)
            with context.wrap_socket(sock, server_hostname=NAME) as conn:
                conn.sendall(config["token"].encode("ascii"))
                ids = json.loads(receive(conn, 1_000_000))
                if not isinstance(ids,list) or not all(re.fullmatch(r"[0-9]{13}-[a-f0-9]{8}", sid) for sid in ids):
                    raise ValueError("Invalid session list")
                for sid in sorted(ids, reverse=True):
                    folder = INBOX / sid
                    if (folder / ".synced").exists() and (folder / "session.json").exists():
                        stored = json.loads((folder / "session.json").read_bytes())
                        if all((folder / n["audio"]).is_file() for n in stored["notes"] if "audio" in n):
                            continue
                    conn.sendall(sid.encode("ascii"))
                    save(conn, sid)
                    break
                else:
                    conn.sendall(b"-"*22)
                    return max(ids, default=None)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=["pair","once","watch","stop","status"], nargs="?", default="once")
    parser.add_argument("--address",type=local_ip,help="Use the headset's new Wi-Fi address")
    args = parser.parse_args()
    STATE.mkdir(parents=True, exist_ok=True)
    INBOX.mkdir(exist_ok=True)
    (INBOX / ".gdignore").touch(exist_ok=True)
    status = STATE / "status.txt"
    stop = STATE / "stop"
    if args.mode == "pair":
        return pair()
    if args.mode == "stop":
        stop.touch()
        return
    if args.mode == "status":
        print(status.read_text() if status.exists() else "No sync yet")
        return
    if not CONFIG.exists():
        sys.exit("Pair with python tools/wifi_sync.py pair first")
    config = json.loads(CONFIG.read_text())
    if args.address:
        config["address"] = args.address
    watch = args.mode == "watch"
    if watch:
        # An exclusive local socket prevents two monitors racing to download.
        guard = socket.socket()
        guard.bind(("127.0.0.1", PORT))
        stop.unlink(missing_ok=True)
    while True:
        try:
            latest = sync(config)
            message = "Connected. Latest complete session: " + (latest or "none")
            ok = True
        except (OSError,ValueError,KeyError,TypeError) as exc:
            message = "Waiting for Cabin Playtest: " + str(exc)
            ok = False
        status.write_text(time.strftime("%Y-%m-%d %H:%M:%S ") + message)
        if not watch:
            print(message)
            return 0 if ok else 1
        if stop.exists():
            status.write_text("Stopped")
            break
        time.sleep(4 if ok else 8)


if __name__ == "__main__":
    sys.exit(main())
