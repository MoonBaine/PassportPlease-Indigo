#!/usr/bin/env python3
"""Generator pętli lo-fi do lobby („Passport, please!”).

Renderuje deterministycznie (seed) 16 taktów w tempie 74 BPM: Rhodes, bas, perkusja
z lekkim swingiem, rzadka melodia z echem, pogłos, trzask winylu i chwianie taśmy.
Wszystko liczone cyklicznie, więc pętla zamyka się bez kliknięcia.

Użycie:  python3 tools/gen_lofi.py [wyjście.ogg]
Domyślnie zapisuje audio/music/lobby_lofi.ogg (wymaga numpy i ffmpeg z libvorbis).
"""
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np

SR = 44100
BPM = 74
BEAT = 60.0 / BPM
SWING = 0.12                      # przesunięcie ósemek "i" w jednostkach ćwierćnuty
SEED = 7

ROOT = Path(__file__).resolve().parent.parent
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "audio" / "music" / "lobby_lofi.ogg"

# (nazwa, bas MIDI, głosy MIDI, długość w ćwierćnutach)
CHORDS = [
    ("Fmaj9", 41, [57, 60, 64, 67], 4), ("Dm9", 38, [53, 57, 60, 64], 4),
    ("Gm9", 43, [58, 62, 65, 69], 4), ("C9", 36, [52, 58, 62, 67], 4),
    ("Fmaj9", 41, [57, 60, 64, 67], 4), ("Am7", 45, [55, 60, 64, 69], 4),
    ("Bbmaj7", 46, [62, 65, 69, 72], 4), ("C9", 36, [52, 58, 62, 67], 4),
    ("Dm9", 38, [53, 57, 60, 64], 4), ("Gm9", 43, [58, 62, 65, 69], 4),
    ("C9", 36, [52, 58, 62, 67], 4), ("Fmaj9", 41, [57, 60, 64, 67], 4),
    ("Bbmaj7", 46, [62, 65, 69, 72], 4), ("Gm9", 43, [58, 62, 65, 69], 4),
    ("Am7", 45, [55, 60, 64, 69], 2), ("D9", 38, [54, 60, 64, 69], 2),
    ("Gm9", 43, [58, 62, 65, 69], 2), ("C9", 36, [52, 58, 62, 67], 2),
]
TOTAL_BEATS = sum(c[3] for c in CHORDS)
N = int(round(TOTAL_BEATS * BEAT * SR))
rng = np.random.default_rng(SEED)


def mtof(m):
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


def tpos(beat, jitter=0.0):
    """Numer próbki dla pozycji w ćwierćnutach, z humanizacją w sekundach."""
    return int(round((beat * BEAT + rng.normal(0, jitter)) * SR))


def swung(beat):
    """Ósemka 'i' (ułamek .5) dostaje swing."""
    return beat + (SWING if abs((beat % 1.0) - 0.5) < 1e-6 else 0.0)


def add(buf, start, sig, pan=0.0):
    start %= N
    L = len(sig)
    gl = np.cos((pan + 1) * np.pi / 4)
    gr = np.sin((pan + 1) * np.pi / 4)
    first = min(L, N - start)
    for ch, g in ((0, gl), (1, gr)):
        buf[ch, start:start + first] += sig[:first] * g
        if first < L:
            buf[ch, :L - first] += sig[first:] * g


def filt(x, lo=None, hi=None, order=2):
    """Zero-fazowy filtr o charakterze Butterwortha (FFT). lo = dolnoprzepustowy, hi = górnoprzepustowy."""
    n = len(x)
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(n, 1.0 / SR)
    g = np.ones_like(f)
    if lo:
        g *= 1.0 / np.sqrt(1.0 + (f / lo) ** (2 * order))
    if hi:
        g *= 1.0 / np.sqrt(1.0 + (hi / np.maximum(f, 1e-3)) ** (2 * order))
    return np.fft.irfft(X * g, n)


def env_ar(t, dur, attack, decay, rel):
    e = np.minimum(t / attack, 1.0) * np.exp(-t * decay)
    return e * np.where(t < dur, 1.0, np.exp(-(t - dur) * rel))


# ---------------------------------------------------------------- instrumenty
def rhodes(freq, dur, vel=1.0, bright=1.0):
    n = int((dur + 0.7) * SR)
    t = np.arange(n) / SR
    idx = (1.1 + 1.4 * vel * bright) * np.exp(-t * 3.2)
    tone = np.sin(2 * np.pi * freq * t + idx * np.sin(2 * np.pi * freq * t))
    bell = 0.22 * vel * bright * np.sin(2 * np.pi * freq * 14 * t) * np.exp(-t * 14)
    sub = 0.25 * np.sin(2 * np.pi * freq * 0.5 * t) * np.exp(-t * 2.0)
    sig = (tone + bell + sub) * env_ar(t, dur, 0.006, 1.5 + freq / 600.0, 9.0)
    return sig * vel * 0.5


def bass(freq, dur, vel=1.0):
    n = int((dur + 0.3) * SR)
    t = np.arange(n) / SR
    sig = np.sin(2 * np.pi * freq * t) + 0.3 * np.sin(2 * np.pi * freq * 2 * t)
    sig = np.tanh(sig * 1.4) * env_ar(t, dur, 0.01, 1.3, 14.0)
    return sig * vel * 0.55


def kick(vel=1.0):
    t = np.arange(int(0.4 * SR)) / SR
    ph = 2 * np.pi * np.cumsum(46 + 95 * np.exp(-t * 32)) / SR
    return np.sin(ph) * np.exp(-t * 8.5) * np.minimum(t / 0.002, 1) * vel * 0.9


NOISE = rng.normal(0, 1, SR)
SNARE_N = filt(NOISE, lo=5200, hi=1300)
HAT_N = filt(NOISE, hi=7500)


def snare(vel=1.0):
    t = np.arange(int(0.3 * SR)) / SR
    body = np.sin(2 * np.pi * 185 * t) * np.exp(-t * 28) * 0.45
    nz = SNARE_N[:len(t)] * np.exp(-t * 17) * 0.55
    return (body + nz) * np.minimum(t / 0.001, 1) * vel * 0.55


def hat(vel=1.0, open_=False):
    t = np.arange(int((0.35 if open_ else 0.08) * SR)) / SR
    return HAT_N[:len(t)] * np.exp(-t * (11 if open_ else 70)) * np.minimum(t / 0.001, 1) * vel * 0.16


def vinyl():
    out = np.zeros((2, N))
    out += rng.normal(0, 1, (2, N)) * 0.0016          # szum tła
    for ch in range(2):
        for _ in range(int(N / SR * 7)):                # drobne trzaski
            p = rng.integers(0, N)
            L = rng.integers(20, 90)
            click = rng.normal(0, 1, L) * np.exp(-np.arange(L) / (L / 4.0)) * rng.uniform(0.004, 0.02)
            idx = (p + np.arange(L)) % N
            out[ch, idx] += click
        for _ in range(int(N / SR * 0.35)):             # rzadkie głośniejsze
            p = rng.integers(0, N)
            L = rng.integers(60, 200)
            click = rng.normal(0, 1, L) * np.exp(-np.arange(L) / (L / 5.0)) * rng.uniform(0.03, 0.07)
            idx = (p + np.arange(L)) % N
            out[ch, idx] += click
    return out


def reverb_ir(rt=1.7, pre=0.014):
    n = int((rt + pre) * SR)
    t = np.arange(n) / SR
    irs = []
    for _ in range(2):
        ir = rng.normal(0, 1, n) * np.exp(-t * 6.9 / rt)
        ir[:int(pre * SR)] = 0
        irs.append(filt(ir, lo=3800, hi=250))
    ir = np.array(irs)
    return ir / np.sqrt((ir ** 2).sum(axis=1, keepdims=True))


def circ_conv(x, ir):
    out = np.zeros_like(x)
    for ch in range(2):
        h = np.zeros(N)
        h[:min(len(ir[ch]), N)] = ir[ch][:N]
        out[ch] = np.fft.irfft(np.fft.rfft(x[ch]) * np.fft.rfft(h), N)
    return out


def tape_wobble(x):
    k1 = max(1, round(0.42 * N / SR))
    k2 = max(1, round(2.3 * N / SR))
    n = np.arange(N)
    d = 24 * np.sin(2 * np.pi * k1 * n / N + 0.7) + 3.5 * np.sin(2 * np.pi * k2 * n / N + 2.1)
    pos = (n + d) % N
    i0 = np.floor(pos).astype(int)
    fr = pos - i0
    i1 = (i0 + 1) % N
    return x[:, i0] * (1 - fr) + x[:, i1] * fr


# ---------------------------------------------------------------- aranżacja
def render():
    keys = np.zeros((2, N))
    mel = np.zeros((2, N))
    bs = np.zeros((2, N))
    drums = np.zeros((2, N))
    snr = np.zeros((2, N))

    beat0 = 0.0
    chord_starts = []
    for ci, (name, broot, voic, blen) in enumerate(CHORDS):
        chord_starts.append((beat0, blen, voic))
        # Rhodes: akord na jedynce (lekko po czasie, rozłożony od dołu) + akcent na "i" dwójki
        hits = [(0.0, 1.0, 2.2)]
        if blen >= 4:
            if rng.random() < 0.75:
                hits.append((swung(2.5), 0.62, 1.1))
            if rng.random() < 0.35:
                hits.append((swung(3.5), 0.5, 0.8))
        else:
            if rng.random() < 0.6:
                hits.append((swung(1.5), 0.55, 0.8))
        for off, vel, dur in hits:
            for k, m in enumerate(voic):
                st = tpos(beat0 + off, 0.006) + int((0.011 * k + rng.uniform(0, 0.008)) * SR)
                pan = (m - 62) / 40.0
                add(keys, st, rhodes(mtof(m), dur * BEAT * 1.15, vel * rng.uniform(0.85, 1.0)), pan)
        # bas
        add(bs, tpos(beat0, 0.005), bass(mtof(broot), 1.7 * BEAT, 1.0))
        if blen >= 4:
            if rng.random() < 0.8:
                add(bs, tpos(swung(beat0 + 2.5), 0.006), bass(mtof(broot + (7 if rng.random() < 0.5 else 12)), 0.7 * BEAT, 0.7))
            if rng.random() < 0.3:
                add(bs, tpos(beat0 + 3.5, 0.006), bass(mtof(broot + 7), 0.4 * BEAT, 0.55))
        beat0 += blen

    # perkusja (takt po takcie)
    nbars = int(TOTAL_BEATS // 4)
    for b in range(nbars):
        o = b * 4.0
        add(drums, tpos(o, 0.004), kick(1.0), 0.0)
        if rng.random() < 0.85:
            add(drums, tpos(swung(o + 2.5), 0.006), kick(0.8), 0.0)
        if rng.random() < 0.3:
            add(drums, tpos(o + 3.75, 0.006), kick(0.55), 0.0)
        for sb in (1.0, 3.0):
            add(snr, tpos(o + sb + 0.045, 0.006), snare(rng.uniform(0.85, 1.0)), 0.05)
        if rng.random() < 0.4:
            add(snr, tpos(swung(o + 3.5) + 0.02, 0.006), snare(0.28), 0.05)   # ghost note
        for e in range(8):
            pos = swung(o + e * 0.5)
            if rng.random() < 0.12:
                continue
            v = (1.0 if e % 2 == 0 else 0.55) * rng.uniform(0.75, 1.0)
            if e == 7 and b % 4 == 3:
                add(drums, tpos(pos, 0.005), hat(0.9, True), 0.3)
            else:
                add(drums, tpos(pos, 0.005), hat(v), 0.3)

    # melodia: rzadkie nuty z tonów akordu piętro wyżej, losowy spacer
    pool_last = None
    for (b0, blen, voic) in chord_starts:
        if blen < 4 or rng.random() < 0.35:
            continue
        pool = sorted({m + 12 for m in voic} | {m + 24 for m in voic if m + 24 <= 84})
        pool = [m for m in pool if 69 <= m <= 84]
        idx = rng.integers(0, len(pool)) if pool_last is None else int(np.argmin([abs(m - pool_last) for m in pool]))
        for off in sorted(rng.choice([0.5, 1.5, 2.0, 2.5, 3.0, 3.5], size=rng.integers(1, 4), replace=False)):
            idx = int(np.clip(idx + rng.choice([-2, -1, 0, 1, 2]), 0, len(pool) - 1))
            pool_last = pool[idx]
            add(mel, tpos(swung(b0 + off), 0.008), rhodes(mtof(pool_last), 0.9 * BEAT, rng.uniform(0.55, 0.8), 1.2), 0.25)

    # echo melodii (3/8 nuty, cyklicznie)
    dly = int(round(BEAT * 1.5 * SR))
    echo = mel.copy()
    for k in range(1, 5):
        echo += np.roll(mel, dly * k, axis=1) * (0.42 ** k)

    # rhodes z tremolo
    k_trem = max(1, round(4.6 * N / SR))
    trem = 1.0 + 0.13 * np.sin(2 * np.pi * k_trem * np.arange(N) / N)
    keys *= trem

    # pogłos
    ir = reverb_ir()
    send = keys * 0.8 + echo * 0.9 + snr * 0.5
    wet = circ_conv(send, ir)

    mix = keys * 0.8 + echo * 0.8 + bs * 1.0 + drums * 1.5 + snr * 1.3 + wet * 0.6
    mix = filt_stereo(mix, lo=5800, hi=45, order=2)
    mix = tape_wobble(mix)
    mix = compress(mix, thr=0.10, ratio=3.5)
    mix = np.tanh(mix * 1.4) / 1.4
    mix += vinyl()
    mix = filt_stereo(mix, lo=9000, order=2)
    peak = np.abs(mix).max()
    return mix * (0.89 / peak)


def compress(x, thr=0.1, ratio=3.0):
    """Łagodny kompresor z podglądem (zero-fazowa obwiednia), cykliczny."""
    env = filt(np.maximum(np.abs(x[0]), np.abs(x[1])), lo=10)
    env = np.maximum(env, 1e-4)
    gain = np.where(env > thr, (env / thr) ** (1.0 / ratio - 1.0), 1.0)
    return x * gain


def filt_stereo(x, **kw):
    return np.array([filt(x[0], **kw), filt(x[1], **kw)])


def main():
    mix = render()
    pcm = (np.clip(mix, -1, 1) * 32767).astype("<i2").T.copy()
    OUT.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as td:
        wav = Path(td) / "loop.wav"
        with wave.open(str(wav), "wb") as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(pcm.tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav),
                        "-c:a", "libvorbis", "-q:a", "4", str(OUT)], check=True)
    rms = 20 * np.log10(np.sqrt((mix ** 2).mean()))
    print(f"{OUT}  {N / SR:.2f} s, RMS {rms:.1f} dBFS, {OUT.stat().st_size / 1024:.0f} kB")


if __name__ == "__main__":
    main()
