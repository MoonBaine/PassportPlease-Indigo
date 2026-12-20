#!/usr/bin/env python3
"""Generator dzwonka recepcyjnego („ding”) do audio/sfx/bell.ogg.

Metalowy dzwonek na ladzie: kilka nieharmonicznych składowych (jak w pręcie/misce), lekkie
dudnienie od rozstrojonej pary, krótki stuk uderzenia. Podstawa F7 (2793 Hz), czyli w tonacji
muzyki lobby. Użycie: python3 tools/gen_bell.py [wyjście.ogg]  (numpy + ffmpeg z libvorbis)
"""
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np

SR = 44100
DUR = 1.9
ROOT = Path(__file__).resolve().parent.parent
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "audio" / "sfx" / "bell.ogg"


def render():
    rng = np.random.default_rng(11)
    n = int(DUR * SR)
    t = np.arange(n) / SR
    f0 = 2793.0
    # (stosunek częstotliwości, amplituda, zanik 1/s)
    parts = [(1.0, 1.0, 3.0), (1.004, 0.55, 3.4), (2.76, 0.42, 5.5), (5.40, 0.20, 9.0), (8.93, 0.09, 14.0), (0.5, 0.18, 4.0)]
    sig = np.zeros(n)
    for ratio, amp, dec in parts:
        sig += amp * np.sin(2 * np.pi * f0 * ratio * t + rng.uniform(0, 2 * np.pi)) * np.exp(-t * dec)
    # stuk uderzenia: krótki szum przefiltrowany z góry
    tick_n = int(0.004 * SR)
    tick = rng.normal(0, 1, tick_n) * np.exp(-np.arange(tick_n) / (tick_n / 4.0))
    tick = np.diff(tick, prepend=0.0)
    sig[:tick_n] += tick * 0.35
    sig *= np.minimum(t / 0.0008, 1.0)                  # bardzo krótki atak
    sig *= np.minimum((DUR - t) / 0.08, 1.0)            # wyciszenie końcówki
    return sig * (0.85 / np.abs(sig).max())


def main():
    sig = render()
    pcm = (np.clip(sig, -1, 1) * 32767).astype("<i2")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as td:
        wav = Path(td) / "bell.wav"
        with wave.open(str(wav), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(pcm.tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "5", str(OUT)], check=True)
    print(f"{OUT}  {DUR:.2f} s, {OUT.stat().st_size / 1024:.0f} kB")


if __name__ == "__main__":
    main()
