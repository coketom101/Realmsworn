"""The fight's own drums and heartbeat (2026-12-25), played over the battle music by src/ui/drama/fight_layers.gd.

Everything is made here from sine waves and noise: no recordings, nothing to license, nothing bought. Each file starts
with LEAD seconds of silence: the game starts a hit early and skips part of that silence, which puts the blow on the beat
to the sample whatever the frame rate (LEAD must match fight_layers.gd). Low drums carry a knock and overtones above
150 Hz as well, because a phone's speaker plays next to nothing below that.

Usage: python tools/sfx/fight_layers.py   (needs numpy and scipy; writes assets/sfx/fight/*.wav, then run
       godot --headless --path . --import)
"""
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, fftconvolve, sosfilt

OUT = Path(__file__).resolve().parents[2] / "assets/sfx/fight"
RATE = 32000
LEAD = 0.25
RNG = np.random.default_rng(1225)


def _t(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def _band(x, lo=None, hi=None, order=2):
    if lo:
        x = sosfilt(butter(order, lo, "high", fs=RATE, output="sos"), x)
    if hi:
        x = sosfilt(butter(order, hi, "low", fs=RATE, output="sos"), x)
    return x


def _noise(n):
    return RNG.standard_normal(n)


def _sweep(t, top, low, fall):
    """A tone that falls from top to low Hz."""
    f = low + (top - low) * np.exp(-t * fall)
    return np.sin(2 * np.pi * np.cumsum(f) / RATE)


def _room(x, seconds=0.9, wet=0.25, dark=2600):
    """A big stone hall: noise that dies away, a little after the blow."""
    t = _t(seconds)
    ir = _band(_noise(len(t)) * np.exp(-t * 6.0 / seconds), 140, dark)
    ir *= np.minimum(1.0, t / 0.02)
    ir /= np.sqrt((ir ** 2).sum())
    y = np.concatenate([x, np.zeros(len(ir))])
    return y + wet * np.pad(fftconvolve(x, ir), (0, 1))[:len(y)]


def drum(top, low, fall, decay, seconds, skin, bite):
    """A struck skin: its falling tone, the drumhead's uneven overtones, and the slap of the stick."""
    t = _t(seconds)
    x = _sweep(t, top, low, fall) * np.exp(-t * decay)
    for ratio, level, d in [(1.59, 0.42, 1.8), (2.14, 0.32, 2.3), (2.65, 0.24, 2.8), (3.6, 0.20, 3.6)]:
        x += level * _sweep(t, top * ratio, low * ratio, fall) * np.exp(-t * decay * d)
    x += skin * _band(_noise(len(t)), 180, 1500) * np.exp(-t * 55)
    x += bite * _band(_noise(len(t)), 1800, 7000) * np.exp(-t * 160)
    x *= np.minimum(1.0, t / 0.0015)
    return np.tanh(1.7 * x)


def heart():
    """Lub-dub: two muffled thumps, the second higher and softer."""
    t = _t(0.62)

    def thump(at, top, low, decay, level):
        k = np.maximum(0.0, t - at)
        on = (t >= at) * np.minimum(1.0, k / 0.006)
        x = _sweep(k, top, low, 22) * np.exp(-k * decay)
        x = np.tanh(3.2 * x) * 0.8 + 0.9 * _sweep(k, top * 2.6, low * 3.6, 26) * np.exp(-k * decay * 1.5)
        x += 2.6 * _band(_noise(len(t)), 170, 480) * np.exp(-k * 30)
        return level * on * x
    return _band(thump(0.0, 92, 44, 15, 1.0) + thump(0.235, 118, 56, 20, 0.72), 32, 900)


def rim():
    """A stick on the drum's wooden edge."""
    t = _t(0.16)
    x = sum(level * np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, level, d in [(820, 1.0, 48), (1390, 0.7, 62), (2230, 0.4, 85)])
    return np.tanh(1.2 * (x + 0.8 * _band(_noise(len(t)), 1500, 8000) * np.exp(-t * 130)) * np.minimum(1, t / 0.0008))


def shake():
    t = _t(0.09)
    return _band(_noise(len(t)), 4200, 11000) * np.minimum(1, t / 0.012) * np.exp(-np.maximum(0, t - 0.012) * 55)


def swell():
    """A cymbal and a low rush that grow for two seconds and stop dead: the next blow falls into the gap."""
    t = _t(2.0)
    k = t / t[-1]
    x = _band(_noise(len(t)), 2600, 9500) * k ** 3.2 + 0.9 * _band(_noise(len(t)), 260, 1100) * k ** 2.4
    x += 0.5 * np.sin(2 * np.pi * np.cumsum(70 + 90 * k ** 2) / RATE) * k ** 2
    return x * np.minimum(1, (t[-1] - t) / 0.03)


def crash():
    t = _t(2.2)
    ring = sum(np.sin(2 * np.pi * f * t + p) for f, p in zip(RNG.uniform(1900, 8200, 40), RNG.uniform(0, 6.28, 40))) / 9.0
    return (_band(_noise(len(t)), 2200, 10500) * np.exp(-t * 2.8) + ring * np.exp(-t * 3.6)) * np.minimum(1, t / 0.004)


# name -> (samples, loudest peak)
def sounds():
    return {
        "low_a": (_room(drum(128, 58, 26, 4.6, 0.9, 2.2, 0.3), 1.0, 0.30), 0.94),
        "low_b": (_room(drum(120, 55, 24, 4.9, 0.9, 2.4, 0.26), 1.0, 0.30), 0.94),
        "mid_a": (_room(drum(208, 112, 30, 8.0, 0.5, 1.6, 0.4), 0.7, 0.24), 0.86),
        "mid_b": (_room(drum(188, 101, 30, 8.4, 0.5, 1.6, 0.36), 0.7, 0.24), 0.86),
        "rim": (_room(rim(), 0.5, 0.20, 5000), 0.7),
        "shake": (shake(), 0.5),
        "swell": (swell(), 0.7),
        "crash": (crash(), 0.7),
        "heart": (heart(), 0.95),
    }


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (x, peak) in sounds().items():
        x = np.asarray(x, dtype=np.float64)
        # stop where it has died away
        loud = np.nonzero(np.abs(x) > 0.002 * np.abs(x).max())[0]
        x = x[:loud[-1] + 1]
        x[-200:] *= np.linspace(1, 0, 200)
        x = np.concatenate([np.zeros(int(LEAD * RATE)), x / np.abs(x).max() * peak])
        wavfile.write(OUT / (name + ".wav"), RATE, (x * 32767).astype(np.int16))
        print("%-6s %.2f s %4d kB" % (name, len(x) / RATE, len(x) * 2 / 1000))


if __name__ == "__main__":
    main()
