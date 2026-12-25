"""The battle music's drums and heartbeat: every battle track has its beat, and the sound files are as the game expects."""
import re
import subprocess
import sys
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def test_every_battle_track_has_a_beat():
    out = subprocess.run([sys.executable, str(ROOT / "tools/music/beats.py"), "--check"], capture_output=True, text=True)
    assert out.returncode == 0, out.stdout + out.stderr


def test_sounds_start_with_the_silence_the_game_skips():
    code = (ROOT / "src/ui/drama/fight_layers.gd").read_text(encoding="utf-8")
    lead = float(re.search(r"^const LEAD = ([\d.]+)", code, re.M).group(1))
    names = re.findall(r'"(\w+)"', re.search(r"^const NAMES = \[(.*)\]", code, re.M).group(1))
    folder = ROOT / "assets/sfx/fight"
    assert sorted(names) == sorted(p.stem for p in folder.glob("*.wav"))
    for n in names:
        with wave.open(str(folder / (n + ".wav"))) as w:
            assert w.getnchannels() == 1
            still = int(lead * w.getframerate())
            data = w.readframes(w.getnframes())
        assert not any(data[: still * 2]), n
        first = [abs(int.from_bytes(data[i:i + 2], "little", signed=True)) for i in range(still * 2, (still + w.getframerate() // 20) * 2, 2)]
        assert max(first) > 0, n
