"""Run with python -B tests/test_sync.py. No headset or network required."""
import io
import json
import struct
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import wifi_sync as wifi

SID = "1234567890123-aabbccdd"
WAV = b"RIFF"+struct.pack("<I",8)+b"WAVEdata"


def frame(data):
    return struct.pack("<I",len(data))+data


class Peer:
    def __init__(self, audio, name="note-001.wav"):
        manifest = {"id": SID,"game":"Cabin","completed_utc":"2027-01-01","notes":[{"audio":name}]}
        self.input = io.BytesIO(frame(json.dumps(manifest).encode())+audio)
        self.sent = b""

    def recv(self, count):
        return self.input.read(min(count,7))

    def sendall(self, data):
        self.sent += data


class Transfer(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        wifi.INBOX = Path(folder.name)
        self.dest = wifi.INBOX / SID

    def test_interrupted_and_retried(self):
        incomplete = Peer(frame(WAV)[:-1])
        with self.assertRaises(ConnectionError):
            wifi.save(incomplete,SID)
        self.assertFalse(self.dest.exists())
        self.assertFalse(incomplete.sent)
        peer = Peer(frame(WAV)+frame(b"OK"))
        wifi.save(peer,SID)
        self.assertEqual(peer.sent,b"OK")
        self.assertEqual((self.dest/"note-001.wav").read_bytes(),WAV)
        self.assertTrue((self.dest/".synced").is_file())

    def test_no_confirmation(self):
        with self.assertRaises(ConnectionError):
            wifi.save(Peer(frame(WAV)),SID)
        self.assertFalse((self.dest/".synced").exists())

    def test_reject_unexpected_name(self):
        with self.assertRaises(ValueError):
            wifi.save(Peer(frame(WAV),"../outside.wav"),SID)
        self.assertFalse(self.dest.exists())

    def test_keep_prior_copy(self):
        self.dest.mkdir()
        old = self.dest/"note-001.wav"
        old.write_bytes(b"previous")
        with self.assertRaises(ValueError):
            wifi.save(Peer(frame(WAV)),SID)
        self.assertEqual(old.read_bytes(),b"previous")


if __name__ == "__main__":
    unittest.main()
