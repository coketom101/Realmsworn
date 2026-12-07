"""assets/sfx/sound_map.json (tools/sfx/sound_map.py) is up to date: every keyword has its own sound, every
champion its own sting, and every region or set a theme."""
import pathlib, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parents[1]


def test_sound_map_is_current():
    out = subprocess.run([sys.executable, str(ROOT / "tools/sfx/sound_map.py"), "--check"], capture_output=True, text=True)
    assert out.returncode == 0, out.stdout + out.stderr
