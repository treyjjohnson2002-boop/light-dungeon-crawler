#!/usr/bin/env python3
"""Procedural audio synthesizer for Light Dungeon Crawler.

Generates crisp, lightweight 22050 Hz 16-bit mono PCM WAV files under:
  - assets/audio/sfx/      (combat swings, elemental casts, impacts, loot, doors, UI)
  - assets/audio/ambient/  (seamless biome loops, torch fire bed, environmental accents)

Uses only the Python standard library so it can be re-run anywhere with zero dependencies.
"""

from __future__ import annotations

import array
import math
import os
import random
import struct
import wave

SAMPLE_RATE = 22050
TWO_PI = 2.0 * math.pi


def clamp(v: float, lo: float = -1.0, hi: float = 1.0) -> float:
    if v < lo:
        return lo
    if v > hi:
        return hi
    return v


def normalize(samples: list[float], peak: float = 0.88) -> list[float]:
    mx = max((abs(s) for s in samples), default=0.0)
    if mx < 1e-6:
        return samples
    scale = peak / mx
    return [clamp(s * scale, -0.98, 0.98) for s in samples]


def fade_edges(samples: list[float], fade_in_s: float = 0.004, fade_out_s: float = 0.012) -> list[float]:
    n = len(samples)
    fi = min(n // 2, int(fade_in_s * SAMPLE_RATE))
    fo = min(n // 2, int(fade_out_s * SAMPLE_RATE))
    out = list(samples)
    for i in range(fi):
        out[i] *= i / max(1, fi)
    for i in range(fo):
        idx = n - 1 - i
        out[idx] *= i / max(1, fo)
    return out


def biquad_filter(
    samples: list[float],
    mode: str,
    cutoff_hz: float,
    q: float = 0.707,
) -> list[float]:
    """Second-order RBJ biquad filter (lp, hp, bp)."""
    fc = clamp(cutoff_hz, 20.0, SAMPLE_RATE * 0.45)
    w0 = TWO_PI * fc / SAMPLE_RATE
    cos_w0 = math.cos(w0)
    sin_w0 = math.sin(w0)
    alpha = sin_w0 / (2.0 * max(0.05, q))

    if mode == "lp":
        b0 = (1.0 - cos_w0) * 0.5
        b1 = 1.0 - cos_w0
        b2 = (1.0 - cos_w0) * 0.5
    elif mode == "hp":
        b0 = (1.0 + cos_w0) * 0.5
        b1 = -(1.0 + cos_w0)
        b2 = (1.0 + cos_w0) * 0.5
    elif mode == "bp":
        b0 = alpha
        b1 = 0.0
        b2 = -alpha
    else:
        return list(samples)

    a0 = 1.0 + alpha
    a1 = -2.0 * cos_w0
    a2 = 1.0 - alpha

    b0 /= a0
    b1 /= a0
    b2 /= a0
    a1 /= a0
    a2 /= a0

    out = [0.0] * len(samples)
    x1 = x2 = y1 = y2 = 0.0
    for i, x0 in enumerate(samples):
        y0 = b0 * x0 + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        out[i] = y0
        x2, x1 = x1, x0
        y2, y1 = y1, y0
    return out


def add_cavern_reverb(
    samples: list[float],
    wet: float = 0.28,
    tail_s: float = 0.45,
    decay: float = 0.45,
) -> list[float]:
    """Lightweight multi-tap feedback delay reverb for dungeon acoustic space."""
    extra = int(tail_s * SAMPLE_RATE)
    n = len(samples) + extra
    buf = samples + [0.0] * extra
    taps = [
        (int(0.037 * SAMPLE_RATE), decay * 0.65),
        (int(0.071 * SAMPLE_RATE), decay * 0.52),
        (int(0.113 * SAMPLE_RATE), decay * 0.40),
        (int(0.173 * SAMPLE_RATE), decay * 0.30),
    ]
    rev = [0.0] * n
    for delay, gain in taps:
        d_line = [0.0] * n
        for i in range(n):
            v = buf[i]
            if i >= delay:
                v += d_line[i - delay] * gain
            d_line[i] = v
            rev[i] += d_line[i] * 0.35
    rev = biquad_filter(rev, "lp", 3400.0, 0.7)
    return [buf[i] * (1.0 - wet * 0.35) + rev[i] * wet for i in range(n)]


def make_loopable(samples: list[float], crossfade_s: float = 0.65) -> list[float]:
    """Turns a slightly longer buffer into a click-free seamless loop via equal-power overlap."""
    cf = int(crossfade_s * SAMPLE_RATE)
    if len(samples) <= cf * 2:
        return samples
    body_len = len(samples) - cf
    out = list(samples[:body_len])
    for i in range(cf):
        t = i / float(cf)
        fade_in = math.sin(t * math.pi * 0.5)
        fade_out = math.cos(t * math.pi * 0.5)
        out[i] = out[i] * fade_in + samples[body_len + i] * fade_out
    return out


def write_wav(path: str, samples: list[float], loop: bool = False) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    pcm = array.array("h", (int(clamp(s, -0.99, 0.99) * 32767.0) for s in samples))
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(pcm.tobytes())

    if loop:
        # Append a standard RIFF 'smpl' chunk so Godot and audio tools recognize seamless loops
        n_frames = len(samples)
        smpl_payload = struct.pack(
            "<9I6I",
            0, 0, int(1e9 / SAMPLE_RATE), 60, 0, 0, 0, 1, 0,
            0, 0, 0, max(0, n_frames - 1), 0, 0,
        )
        smpl_chunk = b"smpl" + struct.pack("<I", len(smpl_payload)) + smpl_payload
        with open(path, "rb") as rf:
            raw = rf.read()
        new_riff_size = len(raw) - 8 + len(smpl_chunk)
        patched = raw[:4] + struct.pack("<I", new_riff_size) + raw[8:] + smpl_chunk
        with open(path, "wb") as wf_bin:
            wf_bin.write(patched)


def pink_noise(n: int, rng: random.Random) -> list[float]:
    b0 = b1 = b2 = b3 = b4 = b5 = b6 = 0.0
    out = [0.0] * n
    for i in range(n):
        white = rng.uniform(-1.0, 1.0)
        b0 = 0.99886 * b0 + white * 0.0555179
        b1 = 0.99332 * b1 + white * 0.0750759
        b2 = 0.96900 * b2 + white * 0.1538520
        b3 = 0.86650 * b3 + white * 0.3104856
        b4 = 0.55000 * b4 + white * 0.5329522
        b5 = -0.7616 * b5 - white * 0.0168980
        out[i] = (b0 + b1 + b2 + b3 + b4 + b5 + b6 + white * 0.5362) * 0.11
        b6 = white * 0.115926
    return out


def brown_noise(n: int, rng: random.Random) -> list[float]:
    acc = 0.0
    out = [0.0] * n
    for i in range(n):
        acc = (acc + rng.uniform(-1.0, 1.0) * 0.06) * 0.992
        out[i] = acc * 2.4
    return out


def mix_into(dst: list[float], src: list[float], offset: int = 0, gain: float = 1.0) -> None:
    n = len(dst)
    for i, s in enumerate(src):
        idx = i + offset
        if 0 <= idx < n:
            dst[idx] += s * gain


# ---------------------------------------------------------------------------
# SPELL CASTING & RANGED SFX
# ---------------------------------------------------------------------------

def gen_cast_arcane(rng: random.Random) -> list[float]:
    dur = 0.36
    n = int(dur * SAMPLE_RATE)
    out = [0.0] * n
    noise = biquad_filter([rng.uniform(-1.0, 1.0) for _ in range(n)], "bp", 2200.0, 1.8)
    phase1 = phase2 = phase3 = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        env = math.sin(min(1.0, t / 0.05) * math.pi * 0.5) * math.exp(-t * 8.5)
        f1 = 520.0 + 680.0 * (1.0 - math.exp(-t * 9.0))
        f2 = f1 * 1.498
        f3 = f1 * 2.01
        phase1 += TWO_PI * f1 / SAMPLE_RATE
        phase2 += TWO_PI * f2 / SAMPLE_RATE
        phase3 += TWO_PI * f3 / SAMPLE_RATE
        shimmer = (
            math.sin(phase1) * 0.45
            + math.sin(phase2) * 0.32
            + math.sin(phase3) * 0.22
        )
        whoosh_env = math.exp(-((t - 0.06) ** 2) / 0.004)
        out[i] = shimmer * env + noise[i] * whoosh_env * 0.55
    return normalize(fade_edges(add_cavern_reverb(out, 0.22, 0.22, 0.38)), 0.85)


def gen_cast_fire(rng: random.Random) -> list[float]:
    dur = 0.46
    n = int(dur * SAMPLE_RATE)
    raw = pink_noise(n, rng)
    low = biquad_filter(raw, "lp", 680.0, 0.9)
    mid = biquad_filter(raw, "bp", 1350.0, 1.1)
    out = [0.0] * n
    phase = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        attack = min(1.0, t / 0.025)
        roar_env = attack * math.exp(-t * 5.6)
        pop_env = math.exp(-t * 24.0)
        freq = 160.0 * math.exp(-t * 9.0) + 52.0
        phase += TWO_PI * freq / SAMPLE_RATE
        crackle = (rng.uniform(-1.0, 1.0) if rng.random() < 0.015 else 0.0) * math.exp(-t * 6.5) * 0.9
        out[i] = low[i] * roar_env * 1.45 + mid[i] * roar_env * 0.95 + math.sin(phase) * pop_env * 0.72 + crackle
    return normalize(fade_edges(add_cavern_reverb(out, 0.18, 0.20, 0.35)), 0.88)


def gen_cast_frost(rng: random.Random) -> list[float]:
    dur = 0.40
    n = int(dur * SAMPLE_RATE)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    air = biquad_filter(raw, "hp", 2800.0, 0.8)
    out = [0.0] * n
    freqs = [1320.0, 1980.0, 2637.0, 3520.0]
    phases = [0.0] * len(freqs)
    for i in range(n):
        t = i / SAMPLE_RATE
        chime_env = min(1.0, t / 0.008) * math.exp(-t * 8.2)
        hiss_env = min(1.0, t / 0.04) * math.exp(-t * 6.8)
        tone = 0.0
        for idx, f in enumerate(freqs):
            f_mod = f * (1.0 + 0.04 * math.exp(-t * 14.0))
            phases[idx] += TWO_PI * f_mod / SAMPLE_RATE
            tone += math.sin(phases[idx]) * (0.34 / (idx + 1))
        out[i] = tone * chime_env * 1.25 + air[i] * hiss_env * 0.38
    return normalize(fade_edges(add_cavern_reverb(out, 0.28, 0.28, 0.42)), 0.84)


def gen_cast_lightning(rng: random.Random) -> list[float]:
    dur = 0.34
    n = int(dur * SAMPLE_RATE)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    snap = biquad_filter(raw, "hp", 1800.0, 0.8)
    buzz = biquad_filter(raw, "bp", 950.0, 1.6)
    out = [0.0] * n
    phase = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        # Stuttered electric arcs
        gate = 1.0 if math.sin(t * 95.0) > -0.25 else 0.22
        env = math.exp(-t * 10.5) * gate
        freq = 1200.0 * math.exp(-t * 16.0) + 140.0
        phase += TWO_PI * freq / SAMPLE_RATE
        saw = (phase % TWO_PI) / math.pi - 1.0
        out[i] = (snap[i] * 0.85 + buzz[i] * 0.65 + saw * 0.42) * env
    return normalize(fade_edges(add_cavern_reverb(out, 0.18, 0.18, 0.35)), 0.88)


def gen_cast_poison(rng: random.Random) -> list[float]:
    dur = 0.42
    n = int(dur * SAMPLE_RATE)
    raw = pink_noise(n, rng)
    sizzle = biquad_filter(raw, "bp", 2400.0, 1.3)
    out = [0.0] * n
    # Bubbling upward frequency-modulated droplets
    bubbles = [(0.01, 240.0, 560.0), (0.07, 310.0, 740.0), (0.14, 210.0, 490.0), (0.21, 360.0, 820.0)]
    for start, f0, f1 in bubbles:
        s0 = int(start * SAMPLE_RATE)
        b_len = int(0.085 * SAMPLE_RATE)
        ph = 0.0
        for j in range(b_len):
            idx = s0 + j
            if idx >= n:
                break
            u = j / float(b_len)
            f = f0 + (f1 - f0) * (u * u)
            ph += TWO_PI * f / SAMPLE_RATE
            b_env = math.sin(u * math.pi)
            out[idx] += math.sin(ph) * b_env * 0.55
    for i in range(n):
        t = i / SAMPLE_RATE
        env = min(1.0, t / 0.03) * math.exp(-t * 6.2)
        out[i] += sizzle[i] * env * 0.72
    return normalize(fade_edges(out), 0.84)


def gen_cast_enemy(rng: random.Random) -> list[float]:
    dur = 0.40
    n = int(dur * SAMPLE_RATE)
    raw = pink_noise(n, rng)
    dark = biquad_filter(raw, "bp", 560.0, 1.8)
    out = [0.0] * n
    ph1 = ph2 = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        env = min(1.0, t / 0.04) * math.exp(-t * 6.5)
        f1 = 310.0 * math.exp(-t * 3.8) + 95.0
        f2 = f1 * 1.414  # Tritone dissonance for cultist/dark magic
        ph1 += TWO_PI * f1 / SAMPLE_RATE
        ph2 += TWO_PI * f2 / SAMPLE_RATE
        out[i] = (math.sin(ph1) * 0.55 + math.sin(ph2) * 0.35 + dark[i] * 0.75) * env
    return normalize(fade_edges(add_cavern_reverb(out, 0.25, 0.24, 0.4)), 0.84)


def gen_bow_draw(rng: random.Random) -> list[float]:
    dur = 0.34
    n = int(dur * SAMPLE_RATE)
    raw = brown_noise(n, rng)
    creak = biquad_filter(raw, "bp", 420.0, 2.8)
    out = [0.0] * n
    ph = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        env = math.sin(min(1.0, t / dur) * math.pi)
        f = 135.0 + 95.0 * (t / dur) + 12.0 * math.sin(t * 52.0)
        ph += TWO_PI * f / SAMPLE_RATE
        grain = 0.5 + 0.5 * math.sin(t * 68.0)
        out[i] = (creak[i] * 1.15 + math.sin(ph) * 0.16 * grain) * env
    return normalize(fade_edges(out, 0.015, 0.03), 0.58)


def gen_bow_release(rng: random.Random) -> list[float]:
    dur = 0.34
    n = int(dur * SAMPLE_RATE)
    # Karplus-Strong plucked bowstring twang
    period = max(20, int(SAMPLE_RATE / 195.0))
    ring = [rng.uniform(-1.0, 1.0) for _ in range(period)]
    ks = [0.0] * n
    for i in range(n):
        v = ring[i % period]
        ks[i] = v
        nxt = ring[(i + 1) % period]
        ring[i % period] = 0.986 * 0.5 * (v + nxt)
    # Arrow flight air-whistle
    air = biquad_filter([rng.uniform(-1.0, 1.0) for _ in range(n)], "bp", 2600.0, 2.2)
    out = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        twang_env = math.exp(-t * 10.5)
        zip_env = math.exp(-((t - 0.035) ** 2) / 0.0022)
        out[i] = ks[i] * twang_env * 0.78 + air[i] * zip_env * 0.65
    return normalize(fade_edges(out, 0.002, 0.015), 0.86)


def gen_spell_cycle(rng: random.Random) -> list[float]:
    dur = 0.24
    n = int(dur * SAMPLE_RATE)
    out = [0.0] * n
    notes = [(0.0, 659.25), (0.055, 880.0)]
    for start, freq in notes:
        s0 = int(start * SAMPLE_RATE)
        for j in range(n - s0):
            t = j / SAMPLE_RATE
            env = min(1.0, t / 0.005) * math.exp(-t * 14.0)
            out[s0 + j] += (math.sin(TWO_PI * freq * t) * 0.6 + math.sin(TWO_PI * freq * 2.0 * t) * 0.25) * env
    return normalize(fade_edges(out), 0.68)


# ---------------------------------------------------------------------------
# MELEE SWINGS & IMPACT SFX
# ---------------------------------------------------------------------------

def gen_swing_whoosh(rng: random.Random, dur: float, fc_start: float, fc_end: float, body_freq: float) -> list[float]:
    n = int(dur * SAMPLE_RATE)
    raw = pink_noise(n, rng)
    low_band = biquad_filter(raw, "bp", fc_end, 1.3)
    hi_band = biquad_filter(raw, "bp", fc_start, 1.6)
    out = [0.0] * n
    ph = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        u = t / dur
        env = (math.sin(u * math.pi) ** 1.35) * math.exp(-u * 1.4)
        blend = min(1.0, u * 1.35)
        whoosh = hi_band[i] * (1.0 - blend * 0.55) + low_band[i] * (0.45 + blend * 0.65)
        f = body_freq * (1.3 - 0.65 * u)
        ph += TWO_PI * f / SAMPLE_RATE
        out[i] = (whoosh * 1.25 + math.sin(ph) * 0.14) * env
    return normalize(fade_edges(out, 0.004, 0.015), 0.80)


def gen_hit_melee(rng: random.Random) -> list[float]:
    dur = 0.22
    n = int(dur * SAMPLE_RATE)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    crunch = biquad_filter(raw, "bp", 1500.0, 1.1)
    ring_noise = biquad_filter(raw, "bp", 3800.0, 4.5)
    out = [0.0] * n
    ph = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        thud_env = math.exp(-t * 24.0)
        f = 195.0 * math.exp(-t * 22.0) + 58.0
        ph += TWO_PI * f / SAMPLE_RATE
        crunch_env = math.exp(-t * 32.0)
        metal_env = math.exp(-t * 18.0)
        out[i] = math.sin(ph) * thud_env * 0.95 + crunch[i] * crunch_env * 0.90 + ring_noise[i] * metal_env * 0.35
    return normalize(fade_edges(out, 0.001, 0.012), 0.90)


def gen_hit_heavy(rng: random.Random) -> list[float]:
    dur = 0.34
    n = int(dur * SAMPLE_RATE)
    raw = pink_noise(n, rng)
    crunch = biquad_filter(raw, "bp", 920.0, 0.9)
    crack = biquad_filter([rng.uniform(-1.0, 1.0) for _ in range(n)], "hp", 2200.0, 0.8)
    out = [0.0] * n
    ph = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        f = 155.0 * math.exp(-t * 16.0) + 42.0
        ph += TWO_PI * f / SAMPLE_RATE
        sub = math.tanh(math.sin(ph) * 1.6) * math.exp(-t * 13.0)
        out[i] = sub * 1.0 + crunch[i] * math.exp(-t * 16.0) * 1.1 + crack[i] * math.exp(-t * 42.0) * 0.45
    return normalize(fade_edges(add_cavern_reverb(out, 0.20, 0.16, 0.34)), 0.92)


def gen_hit_arrow(rng: random.Random) -> list[float]:
    dur = 0.16
    n = int(dur * SAMPLE_RATE)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    wood = biquad_filter(raw, "bp", 1900.0, 2.4)
    out = [0.0] * n
    ph = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        f = 340.0 * math.exp(-t * 36.0) + 95.0
        ph += TWO_PI * f / SAMPLE_RATE
        out[i] = math.sin(ph) * math.exp(-t * 34.0) * 0.78 + wood[i] * math.exp(-t * 45.0) * 0.85
    return normalize(fade_edges(out, 0.001, 0.008), 0.86)


def gen_hit_fire(rng: random.Random) -> list[float]:
    dur = 0.48
    n = int(dur * SAMPLE_RATE)
    raw = pink_noise(n, rng)
    boom = biquad_filter(raw, "lp", 520.0, 0.8)
    sizzle = biquad_filter(raw, "bp", 1900.0, 1.0)
    out = [0.0] * n
    ph = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        f = 130.0 * math.exp(-t * 12.0) + 38.0
        ph += TWO_PI * f / SAMPLE_RATE
        sub = math.tanh(math.sin(ph) * 1.5) * math.exp(-t * 9.5)
        out[i] = sub * 0.95 + boom[i] * math.exp(-t * 6.5) * 1.35 + sizzle[i] * math.exp(-t * 7.5) * 0.75
    return normalize(fade_edges(add_cavern_reverb(out, 0.24, 0.24, 0.40)), 0.90)


def gen_hit_frost(rng: random.Random) -> list[float]:
    dur = 0.36
    n = int(dur * SAMPLE_RATE)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    glass = biquad_filter(raw, "hp", 3200.0, 0.9)
    out = [0.0] * n
    shards = [(0.0, 2240.0), (0.014, 3180.0), (0.028, 2760.0), (0.045, 4120.0), (0.068, 3580.0)]
    for start, freq in shards:
        s0 = int(start * SAMPLE_RATE)
        for j in range(n - s0):
            t = j / SAMPLE_RATE
            env = math.exp(-t * 22.0)
            out[s0 + j] += (math.sin(TWO_PI * freq * t) + 0.4 * math.sin(TWO_PI * freq * 1.47 * t)) * env * 0.32
    for i in range(n):
        t = i / SAMPLE_RATE
        out[i] += glass[i] * math.exp(-t * 18.0) * 0.62
    return normalize(fade_edges(add_cavern_reverb(out, 0.24, 0.22, 0.38)), 0.86)


def gen_hit_lightning(rng: random.Random) -> list[float]:
    dur = 0.32
    n = int(dur * SAMPLE_RATE)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    crack = biquad_filter(raw, "hp", 1600.0, 0.7)
    mid = biquad_filter(raw, "bp", 820.0, 1.5)
    out = [0.0] * n
    ph = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        burst = 1.0 if (i // 260) % 2 == 0 else 0.35
        env = math.exp(-t * 12.0) * burst
        f = 180.0 * math.exp(-t * 14.0) + 55.0
        ph += TWO_PI * f / SAMPLE_RATE
        out[i] = (crack[i] * 0.95 + mid[i] * 0.75) * env + math.sin(ph) * math.exp(-t * 18.0) * 0.55
    return normalize(fade_edges(add_cavern_reverb(out, 0.20, 0.18, 0.35)), 0.90)


def gen_hit_poison(rng: random.Random) -> list[float]:
    dur = 0.36
    n = int(dur * SAMPLE_RATE)
    raw = pink_noise(n, rng)
    splat = biquad_filter(raw, "bp", 1250.0, 1.2)
    hiss = biquad_filter([rng.uniform(-1.0, 1.0) for _ in range(n)], "hp", 2600.0, 0.9)
    out = [0.0] * n
    ph = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        f = 290.0 * math.exp(-t * 14.0) + 110.0 + 35.0 * math.sin(t * 75.0)
        ph += TWO_PI * f / SAMPLE_RATE
        out[i] = math.sin(ph) * math.exp(-t * 15.0) * 0.48 + splat[i] * math.exp(-t * 10.5) * 0.95 + hiss[i] * math.exp(-t * 8.0) * 0.48
    return normalize(fade_edges(out), 0.85)


def gen_hit_wall(rng: random.Random) -> list[float]:
    dur = 0.18
    n = int(dur * SAMPLE_RATE)
    raw = brown_noise(n, rng)
    stone = biquad_filter(raw, "bp", 480.0, 1.4)
    out = [0.0] * n
    ph = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        f = 150.0 * math.exp(-t * 25.0) + 55.0
        ph += TWO_PI * f / SAMPLE_RATE
        out[i] = math.sin(ph) * math.exp(-t * 28.0) * 0.72 + stone[i] * math.exp(-t * 22.0) * 0.9
    return normalize(fade_edges(out, 0.001, 0.01), 0.72)


def gen_player_hurt(rng: random.Random) -> list[float]:
    dur = 0.28
    n = int(dur * SAMPLE_RATE)
    raw = pink_noise(n, rng)
    armor = biquad_filter(raw, "bp", 720.0, 1.4)
    out = [0.0] * n
    ph1 = ph2 = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        f1 = 170.0 * math.exp(-t * 11.0) + 58.0
        f2 = 430.0 * math.exp(-t * 14.0) + 190.0
        ph1 += TWO_PI * f1 / SAMPLE_RATE
        ph2 += TWO_PI * f2 / SAMPLE_RATE
        out[i] = (
            math.tanh(math.sin(ph1) * 1.4) * math.exp(-t * 12.0) * 0.85
            + math.sin(ph2) * math.exp(-t * 20.0) * 0.30
            + armor[i] * math.exp(-t * 18.0) * 0.65
        )
    return normalize(fade_edges(out, 0.001, 0.015), 0.90)


def gen_enemy_death(rng: random.Random) -> list[float]:
    dur = 0.42
    n = int(dur * SAMPLE_RATE)
    raw = pink_noise(n, rng)
    crumble = biquad_filter(raw, "bp", 980.0, 1.0)
    out = [0.0] * n
    ph = 0.0
    # Bone / armor rattle pops
    clicks = [0.02, 0.07, 0.13, 0.20, 0.26]
    for c_t in clicks:
        c0 = int(c_t * SAMPLE_RATE)
        cf = rng.uniform(520.0, 1150.0)
        for j in range(min(int(0.045 * SAMPLE_RATE), n - c0)):
            tj = j / SAMPLE_RATE
            out[c0 + j] += math.sin(TWO_PI * cf * tj) * math.exp(-tj * 65.0) * 0.42
    for i in range(n):
        t = i / SAMPLE_RATE
        f = 240.0 * math.exp(-t * 7.5) + 46.0
        ph += TWO_PI * f / SAMPLE_RATE
        out[i] += math.sin(ph) * math.exp(-t * 9.0) * 0.58 + crumble[i] * math.exp(-t * 6.5) * 0.72
    return normalize(fade_edges(add_cavern_reverb(out, 0.24, 0.20, 0.36)), 0.86)


def gen_boss_slam(rng: random.Random) -> list[float]:
    dur = 0.72
    n = int(dur * SAMPLE_RATE)
    raw = brown_noise(n, rng)
    rumble = biquad_filter(raw, "lp", 340.0, 0.8)
    debris = biquad_filter([rng.uniform(-1.0, 1.0) for _ in range(n)], "bp", 1100.0, 1.0)
    out = [0.0] * n
    ph = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        f = 125.0 * math.exp(-t * 9.5) + 32.0
        ph += TWO_PI * f / SAMPLE_RATE
        sub = math.tanh(math.sin(ph) * 2.0) * math.exp(-t * 5.2)
        out[i] = sub * 1.05 + rumble[i] * math.exp(-t * 3.8) * 1.45 + debris[i] * math.exp(-t * 8.5) * 0.65
    return normalize(fade_edges(add_cavern_reverb(out, 0.30, 0.38, 0.45)), 0.94)


def gen_boss_roar(rng: random.Random) -> list[float]:
    dur = 1.05
    n = int(dur * SAMPLE_RATE)
    raw = pink_noise(n, rng)
    throat = biquad_filter(raw, "bp", 420.0, 2.2)
    out = [0.0] * n
    ph1 = ph2 = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        u = t / dur
        env = min(1.0, t / 0.12) * math.exp(-max(0.0, t - 0.35) * 3.4)
        f1 = 135.0 * (1.0 - 0.42 * u) + 8.0 * math.sin(t * 28.0)
        f2 = f1 * 1.52
        ph1 += TWO_PI * f1 / SAMPLE_RATE
        ph2 += TWO_PI * f2 / SAMPLE_RATE
        growl = math.tanh((math.sin(ph1) + 0.55 * math.sin(ph2) + 0.35 * math.sin(ph1 * 2.01)) * 1.7)
        out[i] = (growl * 0.72 + throat[i] * 1.15) * env
    return normalize(fade_edges(add_cavern_reverb(out, 0.36, 0.50, 0.52)), 0.90)


# ---------------------------------------------------------------------------
# MOVEMENT, LOOT, DUNGEON & UI SFX
# ---------------------------------------------------------------------------

def gen_footstep_stone(rng: random.Random) -> list[float]:
    dur = 0.10
    n = int(dur * SAMPLE_RATE)
    raw = brown_noise(n, rng)
    grit = biquad_filter([rng.uniform(-1.0, 1.0) for _ in range(n)], "bp", 1200.0, 1.5)
    thud = biquad_filter(raw, "lp", 360.0, 0.9)
    out = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        env = min(1.0, t / 0.005) * math.exp(-t * 42.0)
        out[i] = (thud[i] * 1.3 + grit[i] * 0.35) * env
    return normalize(fade_edges(out, 0.002, 0.008), 0.52)


def gen_dash_whoosh(rng: random.Random) -> list[float]:
    return gen_swing_whoosh(rng, 0.22, 1800.0, 420.0, 130.0)


def gen_jump_whoosh(rng: random.Random) -> list[float]:
    dur = 0.18
    n = int(dur * SAMPLE_RATE)
    raw = pink_noise(n, rng)
    air = biquad_filter(raw, "bp", 920.0, 1.4)
    out = [0.0] * n
    ph = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        u = t / dur
        env = math.sin(u * math.pi) * math.exp(-u * 1.6)
        f = 140.0 + 180.0 * u
        ph += TWO_PI * f / SAMPLE_RATE
        out[i] = (air[i] * 0.85 + math.sin(ph) * 0.32) * env
    return normalize(fade_edges(out), 0.62)


def gen_pickup_gold(rng: random.Random) -> list[float]:
    dur = 0.30
    n = int(dur * SAMPLE_RATE)
    out = [0.0] * n
    clinks = [(0.0, 1760.0), (0.045, 2349.3)]
    for start, f in clinks:
        s0 = int(start * SAMPLE_RATE)
        for j in range(n - s0):
            t = j / SAMPLE_RATE
            env = min(1.0, t / 0.002) * math.exp(-t * 15.0)
            sig = (
                math.sin(TWO_PI * f * t) * 0.62
                + math.sin(TWO_PI * f * 2.02 * t) * 0.28
                + math.sin(TWO_PI * f * 3.11 * t) * 0.14
            )
            out[s0 + j] += sig * env
    return normalize(fade_edges(out), 0.76)


def gen_pickup_item(rng: random.Random) -> list[float]:
    dur = 0.42
    n = int(dur * SAMPLE_RATE)
    out = [0.0] * n
    notes = [(0.0, 587.33), (0.06, 880.0), (0.12, 1174.66)]
    for start, f in notes:
        s0 = int(start * SAMPLE_RATE)
        for j in range(n - s0):
            t = j / SAMPLE_RATE
            env = min(1.0, t / 0.005) * math.exp(-t * 9.5)
            out[s0 + j] += (math.sin(TWO_PI * f * t) * 0.6 + math.sin(TWO_PI * f * 2.0 * t) * 0.25) * env
    return normalize(fade_edges(add_cavern_reverb(out, 0.24, 0.22, 0.38)), 0.78)


def gen_potion_drink(rng: random.Random) -> list[float]:
    dur = 0.48
    n = int(dur * SAMPLE_RATE)
    out = [0.0] * n
    # Soft gulps + warm healing sparkle
    gulps = [(0.02, 260.0, 440.0), (0.13, 300.0, 520.0)]
    for start, f0, f1 in gulps:
        s0 = int(start * SAMPLE_RATE)
        gl = int(0.085 * SAMPLE_RATE)
        ph = 0.0
        for j in range(gl):
            u = j / float(gl)
            ph += TWO_PI * (f0 + (f1 - f0) * u) / SAMPLE_RATE
            out[s0 + j] += math.sin(ph) * math.sin(u * math.pi) * 0.50
    chimes = [(0.16, 523.25), (0.22, 659.25), (0.28, 783.99), (0.34, 1046.5)]
    for start, f in chimes:
        s0 = int(start * SAMPLE_RATE)
        for j in range(n - s0):
            t = j / SAMPLE_RATE
            env = min(1.0, t / 0.008) * math.exp(-t * 10.5)
            out[s0 + j] += math.sin(TWO_PI * f * t) * env * 0.34
    return normalize(fade_edges(add_cavern_reverb(out, 0.24, 0.22, 0.36)), 0.78)


def gen_chest_open(rng: random.Random) -> list[float]:
    dur = 0.90
    n = int(dur * SAMPLE_RATE)
    raw = brown_noise(n, rng)
    creak = biquad_filter(raw, "bp", 310.0, 2.5)
    out = [0.0] * n
    # Lid creak first 0.28s
    for i in range(int(0.32 * SAMPLE_RATE)):
        t = i / SAMPLE_RATE
        env = math.sin((t / 0.32) * math.pi)
        out[i] += creak[i] * env * 0.85
    # Treasure golden chord arpeggio
    chord = [(0.16, 523.25), (0.24, 659.25), (0.32, 783.99), (0.40, 1046.5), (0.48, 1318.5)]
    for start, f in chord:
        s0 = int(start * SAMPLE_RATE)
        for j in range(n - s0):
            t = j / SAMPLE_RATE
            env = min(1.0, t / 0.01) * math.exp(-t * 5.0)
            out[s0 + j] += (math.sin(TWO_PI * f * t) * 0.5 + math.sin(TWO_PI * f * 2.0 * t) * 0.22) * env
    return normalize(fade_edges(add_cavern_reverb(out, 0.30, 0.35, 0.44)), 0.86)


def gen_door_open(rng: random.Random) -> list[float]:
    dur = 0.56
    n = int(dur * SAMPLE_RATE)
    raw = brown_noise(n, rng)
    creak = biquad_filter(raw, "bp", 260.0, 3.0)
    clunk = biquad_filter([rng.uniform(-1.0, 1.0) for _ in range(n)], "lp", 520.0, 1.0)
    out = [0.0] * n
    ph = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        # Initial iron latch clunk
        latch = clunk[i] * math.exp(-t * 32.0) * 1.1
        # Heavy wooden hinge groan
        u = max(0.0, (t - 0.05) / (dur - 0.05))
        hinge_env = math.sin(min(1.0, u) * math.pi) * 0.9 if t > 0.05 else 0.0
        f = 115.0 + 38.0 * math.sin(t * 22.0)
        ph += TWO_PI * f / SAMPLE_RATE
        out[i] = latch + (creak[i] * 1.1 + math.sin(ph) * 0.22) * hinge_env
    return normalize(fade_edges(add_cavern_reverb(out, 0.28, 0.26, 0.40)), 0.84)


def gen_gate_slide(rng: random.Random) -> list[float]:
    dur = 0.82
    n = int(dur * SAMPLE_RATE)
    raw = brown_noise(n, rng)
    grind_low = biquad_filter(raw, "lp", 260.0, 0.8)
    grind_mid = biquad_filter(pink_noise(n, rng), "bp", 620.0, 1.8)
    out = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        u = t / dur
        env = min(1.0, t / 0.08) * (1.0 - max(0.0, (u - 0.72) / 0.28))
        rough = 0.78 + 0.22 * math.sin(t * 34.0) * math.sin(t * 11.0)
        out[i] = (grind_low[i] * 1.45 + grind_mid[i] * 0.65) * env * rough
    # Heavy stone thump at end
    end_idx = int(0.68 * SAMPLE_RATE)
    for j in range(n - end_idx):
        tj = j / SAMPLE_RATE
        out[end_idx + j] += math.sin(TWO_PI * 62.0 * tj) * math.exp(-tj * 18.0) * 0.65
    return normalize(fade_edges(add_cavern_reverb(out, 0.30, 0.32, 0.44)), 0.86)


def gen_level_up(rng: random.Random) -> list[float]:
    dur = 0.96
    n = int(dur * SAMPLE_RATE)
    out = [0.0] * n
    notes = [(0.0, 440.0), (0.10, 554.37), (0.20, 659.25), (0.30, 880.0)]
    for start, f in notes:
        s0 = int(start * SAMPLE_RATE)
        for j in range(n - s0):
            t = j / SAMPLE_RATE
            env = min(1.0, t / 0.012) * math.exp(-t * 3.8)
            sig = (
                math.sin(TWO_PI * f * t) * 0.55
                + math.sin(TWO_PI * f * 2.0 * t) * 0.22
                + math.sin(TWO_PI * f * 3.0 * t) * 0.08
            )
            out[s0 + j] += sig * env
    return normalize(fade_edges(add_cavern_reverb(out, 0.32, 0.40, 0.46)), 0.86)


def gen_room_clear(rng: random.Random) -> list[float]:
    dur = 0.88
    n = int(dur * SAMPLE_RATE)
    out = [0.0] * n
    notes = [(0.0, 392.0), (0.11, 493.88), (0.22, 587.33), (0.33, 783.99)]
    for start, f in notes:
        s0 = int(start * SAMPLE_RATE)
        for j in range(n - s0):
            t = j / SAMPLE_RATE
            env = min(1.0, t / 0.015) * math.exp(-t * 4.2)
            out[s0 + j] += (math.sin(TWO_PI * f * t) * 0.58 + math.sin(TWO_PI * f * 2.0 * t) * 0.20) * env
    return normalize(fade_edges(add_cavern_reverb(out, 0.34, 0.42, 0.48)), 0.84)


def gen_player_death(rng: random.Random) -> list[float]:
    dur = 1.05
    n = int(dur * SAMPLE_RATE)
    out = [0.0] * n
    notes = [(0.0, 293.66), (0.18, 261.63), (0.36, 220.0), (0.54, 164.81)]
    for start, f in notes:
        s0 = int(start * SAMPLE_RATE)
        for j in range(n - s0):
            t = j / SAMPLE_RATE
            env = min(1.0, t / 0.02) * math.exp(-t * 4.2)
            out[s0 + j] += (math.sin(TWO_PI * f * t) * 0.60 + math.sin(TWO_PI * f * 0.5 * t) * 0.35) * env
    return normalize(fade_edges(add_cavern_reverb(out, 0.36, 0.45, 0.48)), 0.84)


def gen_ui_click(rng: random.Random) -> list[float]:
    dur = 0.075
    n = int(dur * SAMPLE_RATE)
    out = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        env = min(1.0, t / 0.002) * math.exp(-t * 58.0)
        out[i] = (math.sin(TWO_PI * 980.0 * t) * 0.6 + math.sin(TWO_PI * 1960.0 * t) * 0.3) * env
    return normalize(fade_edges(out, 0.001, 0.006), 0.58)


# ---------------------------------------------------------------------------
# SEAMLESS ENVIRONMENTAL AMBIENT LOOPS & ONE-SHOT ACCENTS
# ---------------------------------------------------------------------------

def gen_amb_cave(rng: random.Random) -> list[float]:
    """Hollow subterranean cavern breeze + deep rock air resonance (seamless ~6.5s loop)."""
    raw_dur = 7.3
    n = int(raw_dur * SAMPLE_RATE)
    bn = brown_noise(n, rng)
    pn = pink_noise(n, rng)
    deep = biquad_filter(bn, "lp", 180.0, 0.7)
    wind = biquad_filter(pn, "bp", 380.0, 1.8)
    air = biquad_filter(pn, "bp", 780.0, 2.5)
    out = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        swell1 = 0.65 + 0.35 * math.sin(TWO_PI * t / 6.5)
        swell2 = 0.60 + 0.40 * math.sin(TWO_PI * t / 3.25 + 1.3)
        sub_hum = math.sin(TWO_PI * 55.0 * t) * 0.05 + math.sin(TWO_PI * 82.4 * t) * 0.03
        out[i] = deep[i] * 0.95 + wind[i] * 0.55 * swell1 + air[i] * 0.24 * swell2 + sub_hum
    looped = make_loopable(out, 0.80)
    return normalize(looped, 0.52)


def gen_amb_ruins(rng: random.Random) -> list[float]:
    """Damp sunken ruins draft + hollow stone chamber resonance (seamless ~6.5s loop)."""
    raw_dur = 7.3
    n = int(raw_dur * SAMPLE_RATE)
    bn = brown_noise(n, rng)
    pn = pink_noise(n, rng)
    deep = biquad_filter(bn, "lp", 210.0, 0.8)
    hollow = biquad_filter(pn, "bp", 510.0, 2.4)
    trickle = biquad_filter(pn, "bp", 1650.0, 1.6)
    out = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        swell = 0.68 + 0.32 * math.sin(TWO_PI * t / 6.5 + 0.7)
        murmur = 0.55 + 0.45 * math.sin(TWO_PI * t * 0.85) * math.sin(TWO_PI * t * 0.31)
        drone = math.sin(TWO_PI * 65.41 * t) * 0.055 + math.sin(TWO_PI * 98.0 * t) * 0.035
        out[i] = deep[i] * 0.85 + hollow[i] * 0.50 * swell + trickle[i] * 0.16 * murmur + drone
    looped = make_loopable(out, 0.80)
    return normalize(looped, 0.52)


def gen_amb_fortress(rng: random.Random) -> list[float]:
    """Vaulted stone fortress draft + low solemn hall resonance (seamless ~6.5s loop)."""
    raw_dur = 7.3
    n = int(raw_dur * SAMPLE_RATE)
    bn = brown_noise(n, rng)
    pn = pink_noise(n, rng)
    deep = biquad_filter(bn, "lp", 165.0, 0.75)
    draft = biquad_filter(pn, "bp", 310.0, 2.1)
    out = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        swell = 0.65 + 0.35 * math.sin(TWO_PI * t / 6.5 + 2.1)
        chord = (
            math.sin(TWO_PI * 73.42 * t) * 0.08
            + math.sin(TWO_PI * 110.0 * t) * 0.05
            + math.sin(TWO_PI * 146.83 * t) * 0.025
        ) * (0.78 + 0.22 * math.sin(TWO_PI * t / 3.25))
        out[i] = deep[i] * 0.88 + draft[i] * 0.52 * swell + chord
    looped = make_loopable(out, 0.80)
    return normalize(looped, 0.54)


def gen_amb_citadel(rng: random.Random) -> list[float]:
    """Dark arcane obsidian citadel & void sanctum hum + eerie shimmer (seamless ~6.5s loop)."""
    raw_dur = 7.3
    n = int(raw_dur * SAMPLE_RATE)
    bn = brown_noise(n, rng)
    pn = pink_noise(n, rng)
    deep = biquad_filter(bn, "lp", 150.0, 0.8)
    void_air = biquad_filter(pn, "bp", 880.0, 3.2)
    out = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        pulse = 0.72 + 0.28 * math.sin(TWO_PI * t / 3.25)
        shimmer = 0.55 + 0.45 * math.sin(TWO_PI * t / 2.166 + 0.9)
        drone = (
            math.sin(TWO_PI * 55.0 * t) * 0.11
            + math.sin(TWO_PI * 82.41 * t) * 0.06
            + math.sin(TWO_PI * 116.54 * t) * 0.045  # Minor/eerie tension
            + math.sin(TWO_PI * 220.0 * t) * 0.020 * shimmer
        ) * pulse
        out[i] = deep[i] * 0.78 + void_air[i] * 0.28 * shimmer + drone
    looped = make_loopable(out, 0.80)
    return normalize(looped, 0.56)


def gen_amb_boss(rng: random.Random) -> list[float]:
    """Tense pulsing deep subterranean boss chamber drone (seamless ~6.0s loop)."""
    raw_dur = 6.8
    n = int(raw_dur * SAMPLE_RATE)
    bn = brown_noise(n, rng)
    deep = biquad_filter(bn, "lp", 160.0, 0.9)
    out = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        # Slow menacing heartbeat pulse (1 Hz)
        beat_phase = (t * 1.0) % 1.0
        beat = math.exp(-beat_phase * 7.0) + 0.55 * math.exp(-((beat_phase - 0.22) % 1.0) * 11.0)
        drone = (
            math.sin(TWO_PI * 48.99 * t) * 0.16
            + math.sin(TWO_PI * 73.42 * t) * 0.08
            + math.sin(TWO_PI * 103.83 * t) * 0.045
        ) * (0.65 + 0.35 * beat)
        out[i] = deep[i] * 0.75 + drone
    looped = make_loopable(out, 0.80)
    return normalize(looped, 0.58)


def gen_amb_torch_fire(rng: random.Random) -> list[float]:
    """Warm flickering dungeon brazier / campfire bed with organic crackles (seamless ~6.0s loop)."""
    raw_dur = 6.7
    n = int(raw_dur * SAMPLE_RATE)
    bn = brown_noise(n, rng)
    pn = pink_noise(n, rng)
    rumble = biquad_filter(bn, "lp", 240.0, 0.75)
    flame = biquad_filter(pn, "bp", 680.0, 1.1)
    out = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        flicker = 0.72 + 0.18 * math.sin(TWO_PI * t * 2.5) + 0.10 * math.sin(TWO_PI * t * 6.3 + 0.8)
        out[i] = rumble[i] * 0.72 * flicker + flame[i] * 0.36 * flicker

    # Add gentle organic ember crackles & pops scattered throughout
    crackle_count = 34
    for _ in range(crackle_count):
        c0 = rng.randint(int(0.2 * SAMPLE_RATE), n - int(0.25 * SAMPLE_RATE))
        c_dur = rng.uniform(0.008, 0.026)
        c_len = int(c_dur * SAMPLE_RATE)
        c_amp = rng.uniform(0.16, 0.42)
        c_freq = rng.uniform(1800.0, 4800.0)
        for j in range(c_len):
            tj = j / SAMPLE_RATE
            pop = (rng.uniform(-1.0, 1.0) * 0.65 + math.sin(TWO_PI * c_freq * tj) * 0.35)
            out[c0 + j] += pop * math.exp(-tj / (c_dur * 0.28)) * c_amp

    looped = make_loopable(out, 0.70)
    return normalize(looped, 0.48)


def gen_env_drip(rng: random.Random) -> list[float]:
    """Echoing cave water droplet with upward resonant bubble chirp & cavern tail."""
    dur = 0.22
    n = int(dur * SAMPLE_RATE)
    out = [0.0] * n
    ph = 0.0
    f0 = 780.0
    f1 = 1780.0
    for i in range(n):
        t = i / SAMPLE_RATE
        u = min(1.0, t / 0.065)
        f = f0 + (f1 - f0) * (u * u)
        ph += TWO_PI * f / SAMPLE_RATE
        env = min(1.0, t / 0.003) * math.exp(-t * 26.0)
        out[i] = math.sin(ph) * env
    return normalize(fade_edges(add_cavern_reverb(out, 0.52, 0.55, 0.58)), 0.55)


def gen_env_wind_gust(rng: random.Random) -> list[float]:
    """Distant hollow corridor wind gust swelling and fading smoothly."""
    dur = 2.6
    n = int(dur * SAMPLE_RATE)
    pn = pink_noise(n, rng)
    gust1 = biquad_filter(pn, "bp", 420.0, 3.2)
    gust2 = biquad_filter(pn, "bp", 680.0, 4.0)
    out = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        u = t / dur
        env = math.sin(u * math.pi) ** 1.8
        out[i] = (gust1[i] * 0.85 + gust2[i] * 0.45 * math.sin(u * math.pi)) * env
    return normalize(fade_edges(out, 0.15, 0.25), 0.44)


def gen_env_stone_creak(rng: random.Random) -> list[float]:
    """Distant settling dungeon stone / timber groan."""
    dur = 1.4
    n = int(dur * SAMPLE_RATE)
    bn = brown_noise(n, rng)
    low = biquad_filter(bn, "bp", 170.0, 2.6)
    out = [0.0] * n
    ph = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        u = t / dur
        env = math.sin(u * math.pi) ** 1.5
        f = 84.0 - 18.0 * u + 6.0 * math.sin(t * 15.0)
        ph += TWO_PI * f / SAMPLE_RATE
        out[i] = (low[i] * 1.15 + math.sin(ph) * 0.16) * env
    return normalize(fade_edges(add_cavern_reverb(out, 0.42, 0.40, 0.48)), 0.46)


def gen_env_void_whisper(rng: random.Random) -> list[float]:
    """Subtle eerie arcane shimmer/whisper for Citadel & Cultist Sanctum."""
    dur = 1.9
    n = int(dur * SAMPLE_RATE)
    pn = pink_noise(n, rng)
    air = biquad_filter(pn, "bp", 1450.0, 4.2)
    out = [0.0] * n
    ph1 = ph2 = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        u = t / dur
        env = math.sin(u * math.pi) ** 1.8
        f1 = 440.0 + 42.0 * math.sin(t * 3.1)
        f2 = 622.25 - 28.0 * math.sin(t * 2.4)
        ph1 += TWO_PI * f1 / SAMPLE_RATE
        ph2 += TWO_PI * f2 / SAMPLE_RATE
        out[i] = (air[i] * 0.65 + (math.sin(ph1) * 0.18 + math.sin(ph2) * 0.14)) * env
    return normalize(fade_edges(add_cavern_reverb(out, 0.48, 0.48, 0.50)), 0.42)


def main() -> None:
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
    sfx_dir = os.path.join(root, "assets", "audio", "sfx")
    amb_dir = os.path.join(root, "assets", "audio", "ambient")

    rng = random.Random(20261228)

    sfx_specs = {
        # Casting & Ranged
        "cast_arcane.wav": gen_cast_arcane(rng),
        "cast_fire.wav": gen_cast_fire(rng),
        "cast_frost.wav": gen_cast_frost(rng),
        "cast_lightning.wav": gen_cast_lightning(rng),
        "cast_poison.wav": gen_cast_poison(rng),
        "cast_enemy.wav": gen_cast_enemy(rng),
        "bow_draw.wav": gen_bow_draw(rng),
        "bow_release.wav": gen_bow_release(rng),
        "spell_cycle.wav": gen_spell_cycle(rng),
        # Melee swings & hits
        "swing_sword.wav": gen_swing_whoosh(rng, 0.21, 1650.0, 520.0, 185.0),
        "swing_heavy.wav": gen_swing_whoosh(rng, 0.34, 920.0, 260.0, 105.0),
        "swing_dagger.wav": gen_swing_whoosh(rng, 0.13, 2800.0, 1100.0, 290.0),
        "hit_melee.wav": gen_hit_melee(rng),
        "hit_heavy.wav": gen_hit_heavy(rng),
        "hit_arrow.wav": gen_hit_arrow(rng),
        "hit_fire.wav": gen_hit_fire(rng),
        "hit_frost.wav": gen_hit_frost(rng),
        "hit_lightning.wav": gen_hit_lightning(rng),
        "hit_poison.wav": gen_hit_poison(rng),
        "hit_wall.wav": gen_hit_wall(rng),
        "player_hurt.wav": gen_player_hurt(rng),
        "enemy_death.wav": gen_enemy_death(rng),
        "boss_slam.wav": gen_boss_slam(rng),
        "boss_roar.wav": gen_boss_roar(rng),
        # Movement, Loot, Dungeon & UI
        "footstep_stone.wav": gen_footstep_stone(rng),
        "dash_whoosh.wav": gen_dash_whoosh(rng),
        "jump_whoosh.wav": gen_jump_whoosh(rng),
        "pickup_gold.wav": gen_pickup_gold(rng),
        "pickup_item.wav": gen_pickup_item(rng),
        "potion_drink.wav": gen_potion_drink(rng),
        "chest_open.wav": gen_chest_open(rng),
        "door_open.wav": gen_door_open(rng),
        "gate_slide.wav": gen_gate_slide(rng),
        "level_up.wav": gen_level_up(rng),
        "room_clear.wav": gen_room_clear(rng),
        "player_death.wav": gen_player_death(rng),
        "ui_click.wav": gen_ui_click(rng),
    }

    amb_loops = {
        "amb_cave.wav": gen_amb_cave(rng),
        "amb_ruins.wav": gen_amb_ruins(rng),
        "amb_fortress.wav": gen_amb_fortress(rng),
        "amb_citadel.wav": gen_amb_citadel(rng),
        "amb_boss.wav": gen_amb_boss(rng),
        "amb_torch_fire.wav": gen_amb_torch_fire(rng),
    }

    amb_accents = {
        "env_drip.wav": gen_env_drip(rng),
        "env_wind_gust.wav": gen_env_wind_gust(rng),
        "env_stone_creak.wav": gen_env_stone_creak(rng),
        "env_void_whisper.wav": gen_env_void_whisper(rng),
    }

    total_bytes = 0
    for name, data in sfx_specs.items():
        path = os.path.join(sfx_dir, name)
        write_wav(path, data, loop=False)
        total_bytes += os.path.getsize(path)

    for name, data in amb_loops.items():
        path = os.path.join(amb_dir, name)
        write_wav(path, data, loop=True)
        total_bytes += os.path.getsize(path)

    for name, data in amb_accents.items():
        path = os.path.join(amb_dir, name)
        write_wav(path, data, loop=False)
        total_bytes += os.path.getsize(path)

    print(
        f"Generated {len(sfx_specs)} SFX, {len(amb_loops)} seamless ambient loops, "
        f"and {len(amb_accents)} ambient accents ({total_bytes / 1024.0:.1f} KB total)."
    )


if __name__ == "__main__":
    main()
