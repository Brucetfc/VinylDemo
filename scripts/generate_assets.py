#!/usr/bin/env python3
"""
Procedural CC0 / copyright-free asset generator for VinylDemo.
Generates:
- 19 distinct musical WAV tracks (22050 Hz, 16-bit mono) across 3 albums
- 10 realistic procedural Foley WAV effects (22050 Hz, 16-bit mono)
- 3 Mid-Century Modern 512x512 album cover PNGs
- 1 opaque 1024x1024 AppIcon PNG (no alpha channel for iOS AppIcon compliance)

Uses only Python standard library modules (math, os, random, struct, wave, zlib).
"""

import argparse
import math
import os
import random
import struct
import wave
import zlib

SAMPLE_RATE = 22050
SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
PROJECT_ROOT = os.path.dirname(SCRIPT_DIR)
AUDIO_DIR = os.path.join(PROJECT_ROOT, "Resources", "Audio")
FOLEY_DIR = os.path.join(PROJECT_ROOT, "Resources", "Foley")
COVERS_DIR = os.path.join(PROJECT_ROOT, "Resources", "Covers")
APPICON_PATH = os.path.join(
    PROJECT_ROOT,
    "Resources",
    "Assets.xcassets",
    "AppIcon.appiconset",
    "AppIcon-1024.png",
)


def ensure_dirs() -> None:
    for d in (AUDIO_DIR, FOLEY_DIR, COVERS_DIR, os.path.dirname(APPICON_PATH)):
        os.makedirs(d, exist_ok=True)


def write_wav(path: str, samples: list[float], sample_rate: int = SAMPLE_RATE) -> None:
    """Write normalized [-1, 1] float samples to 16-bit mono PCM WAV."""
    n = len(samples)
    pcm = bytearray(n * 2)
    for i, s in enumerate(samples):
        # Soft clip for warmth and zero harsh digital clipping
        clamped = math.tanh(s * 0.92)
        val = int(max(-32767, min(32767, clamped * 32767.0)))
        struct.pack_into("<h", pcm, i * 2, val)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        wf.writeframes(pcm)


def midi_to_hz(midi: float) -> float:
    return 440.0 * (2.0 ** ((midi - 69.0) / 12.0))


def synth_musical_track(
    duration: float,
    chords: list[list[int]],
    melody_notes: list[int],
    bpm: float,
    style: str,
    seed: int,
) -> list[float]:
    """Synthesize warm, soothing copyright-free instrumental music."""
    rng = random.Random(seed)
    n_samples = int(duration * SAMPLE_RATE)
    out = [0.0] * n_samples

    beat_dur = 60.0 / bpm
    chord_dur = beat_dur * 4.0
    note_dur = beat_dur * (0.5 if style == "plucks" else 1.0)

    # Layer 1: Warm electric piano / Rhodes-like pad chords
    n_chords = int(math.ceil(duration / chord_dur))
    for c_idx in range(n_chords):
        t0 = c_idx * chord_dur
        t1 = min(duration, t0 + chord_dur)
        s0 = int(t0 * SAMPLE_RATE)
        s1 = int(t1 * SAMPLE_RATE)
        chord = chords[c_idx % len(chords)]
        freqs = [midi_to_hz(m) for m in chord]
        root_hz = midi_to_hz(chord[0] - 12)

        for i in range(s0, s1):
            lt = (i - s0) / SAMPLE_RATE
            seg_len = max(0.05, (s1 - s0) / SAMPLE_RATE)
            attack = min(1.0, lt / 0.045)
            release = min(1.0, max(0.0, (seg_len - lt) / 0.22))
            decay = math.exp(-lt * (0.35 if style == "pad" else 0.75))
            env = attack * release * (0.45 + 0.55 * decay)

            val = 0.0
            for k, f in enumerate(freqs):
                detune = 1.0 + (0.0018 if k % 2 == 0 else -0.0015)
                val += 0.20 * math.sin(2.0 * math.pi * f * detune * lt)
                val += 0.06 * math.sin(2.0 * math.pi * f * 2.0 * lt) * math.exp(-lt * 1.8)
            # Warm sub-bass root
            val += 0.22 * math.sin(2.0 * math.pi * root_hz * lt) * math.exp(-lt * 0.6)
            out[i] += val * env

    # Layer 2: Gentle melodic plucks / bells
    n_notes = int(math.floor(duration / note_dur))
    for n_idx in range(n_notes):
        if rng.random() < 0.16:
            continue  # natural rests for musical breathing room
        t0 = n_idx * note_dur + rng.uniform(0.0, 0.015)
        if t0 >= duration - 0.1:
            continue
        midi = melody_notes[(n_idx + (n_idx // 4)) % len(melody_notes)]
        if rng.random() < 0.25:
            midi += 12
        hz = midi_to_hz(midi)
        note_len = min(duration - t0, 1.4 if style == "bells" else 0.85)
        s0 = int(t0 * SAMPLE_RATE)
        s1 = int((t0 + note_len) * SAMPLE_RATE)
        amp = 0.18 if style == "bells" else 0.22
        for i in range(s0, s1):
            lt = (i - s0) / SAMPLE_RATE
            atk = min(1.0, lt / 0.008)
            dec = math.exp(-lt * (2.6 if style == "bells" else 4.2))
            tone = math.sin(2.0 * math.pi * hz * lt)
            if style == "bells":
                tone += 0.35 * math.sin(2.0 * math.pi * hz * 2.0 * lt) * math.exp(-lt * 5.0)
                tone += 0.12 * math.sin(2.0 * math.pi * hz * 3.0 * lt) * math.exp(-lt * 8.0)
            else:
                tone += 0.28 * math.sin(2.0 * math.pi * hz * 2.0 * lt) * math.exp(-lt * 6.5)
            out[i] += amp * atk * dec * tone

    # Layer 3: Subtle brushed lo-fi groove pulse
    if style in ("rhodes", "plucks"):
        step_dur = beat_dur * 0.5
        n_steps = int(duration / step_dur)
        for st in range(n_steps):
            t0 = st * step_dur
            s0 = int(t0 * SAMPLE_RATE)
            if st % 4 == 0:
                # Soft muted kick thump
                k_len = min(n_samples - s0, int(0.11 * SAMPLE_RATE))
                for j in range(k_len):
                    lt = j / SAMPLE_RATE
                    f = 95.0 * math.exp(-lt * 26.0) + 42.0
                    out[s0 + j] += 0.16 * math.sin(2.0 * math.pi * f * lt) * math.exp(-lt * 22.0)
            elif st % 2 == 1:
                # Ultra-soft brush tick
                b_len = min(n_samples - s0, int(0.03 * SAMPLE_RATE))
                prev = 0.0
                for j in range(b_len):
                    lt = j / SAMPLE_RATE
                    w = rng.uniform(-1.0, 1.0)
                    hp = w - prev
                    prev = w
                    out[s0 + j] += 0.028 * hp * math.exp(-lt * 95.0)

    # Fade in & fade out smoothly
    fade_in = int(0.08 * SAMPLE_RATE)
    fade_out = int(0.45 * SAMPLE_RATE)
    for i in range(min(fade_in, n_samples)):
        out[i] *= i / max(1, fade_in)
    for i in range(min(fade_out, n_samples)):
        idx = n_samples - 1 - i
        out[idx] *= i / max(1, fade_out)

    # Normalize peak to ~0.78
    peak = max((abs(x) for x in out), default=1.0)
    if peak > 0.001:
        scale = 0.78 / peak
        out = [x * scale for x in out]
    return out


def generate_music_catalog() -> None:
    # Album 1: Midnight in Kyoto (5 tracks, sealed initially)
    kyoto_specs = [
        ("kyoto_01.wav", 16.0, [[57, 60, 64, 67], [53, 57, 60, 64], [55, 59, 62, 65], [52, 55, 59, 62]], [69, 72, 74, 76, 79, 76, 72], 74, "bells", 101),
        ("kyoto_02.wav", 22.0, [[55, 59, 62, 66], [52, 55, 59, 62], [50, 54, 57, 62], [48, 52, 55, 59]], [67, 71, 74, 78, 74, 71], 80, "rhodes", 102),
        ("kyoto_03.wav", 13.0, [[50, 53, 57, 60], [55, 58, 62, 65], [53, 57, 60, 64], [52, 55, 58, 62]], [65, 69, 72, 74, 72, 69], 68, "pad", 103),
        ("kyoto_04.wav", 25.0, [[53, 57, 60, 64], [50, 53, 57, 60], [55, 59, 62, 65], [48, 52, 55, 60]], [72, 74, 76, 79, 81, 79, 76], 76, "plucks", 104),
        ("kyoto_05.wav", 18.0, [[57, 61, 64, 68], [54, 57, 61, 64], [52, 56, 59, 64], [50, 54, 57, 61]], [73, 76, 78, 81, 78, 76], 70, "bells", 105),
    ]

    # Album 2: Analog Horizon (2-Side LP, 10 tracks > 8 -> Side A / Side B)
    horizon_specs = [
        ("horizon_01.wav", 12.0, [[48, 52, 55, 59], [53, 57, 60, 64], [55, 59, 62, 65], [57, 60, 64, 67]], [72, 76, 79, 83, 79], 92, "rhodes", 201),
        ("horizon_02.wav", 16.0, [[50, 54, 57, 61], [55, 59, 62, 66], [52, 56, 59, 64], [57, 61, 64, 69]], [74, 78, 81, 78, 74], 88, "plucks", 202),
        ("horizon_03.wav", 10.0, [[55, 59, 62, 65], [53, 57, 60, 64], [50, 53, 57, 60], [48, 52, 55, 59]], [71, 74, 76, 79, 74], 84, "bells", 203),
        ("horizon_04.wav", 14.0, [[52, 55, 59, 62], [57, 60, 64, 67], [53, 57, 60, 64], [55, 59, 62, 67]], [76, 79, 83, 79, 76], 94, "rhodes", 204),
        ("horizon_05.wav", 13.0, [[48, 52, 55, 60], [50, 53, 57, 62], [55, 59, 62, 67], [48, 52, 55, 59]], [67, 72, 74, 76, 72], 78, "pad", 205),
        ("horizon_06.wav", 14.0, [[58, 62, 65, 69], [55, 58, 62, 65], [53, 57, 60, 65], [51, 55, 58, 62]], [74, 77, 81, 79, 77], 86, "rhodes", 206),
        ("horizon_07.wav", 11.0, [[53, 57, 60, 64], [51, 55, 58, 62], [48, 51, 55, 58], [55, 58, 62, 65]], [72, 75, 79, 75, 72], 90, "plucks", 207),
        ("horizon_08.wav", 17.0, [[51, 55, 58, 62], [56, 60, 63, 67], [58, 62, 65, 69], [55, 58, 62, 65]], [75, 79, 82, 84, 79], 82, "pad", 208),
        ("horizon_09.wav", 12.0, [[56, 60, 63, 67], [53, 56, 60, 63], [51, 55, 58, 63], [58, 62, 65, 68]], [75, 77, 80, 82, 77], 96, "bells", 209),
        ("horizon_10.wav", 15.0, [[53, 57, 60, 65], [58, 62, 65, 69], [55, 59, 62, 67], [48, 52, 55, 60]], [72, 76, 77, 79, 84], 76, "rhodes", 210),
    ]

    # Album 3: Amber Room Sessions (4 tracks, sealed initially)
    amber_specs = [
        ("amber_01.wav", 14.0, [[54, 57, 61, 64], [52, 56, 59, 63], [49, 52, 56, 59], [50, 54, 57, 61]], [73, 76, 78, 80, 76], 72, "rhodes", 301),
        ("amber_02.wav", 19.0, [[50, 54, 57, 62], [57, 61, 64, 67], [54, 57, 61, 66], [52, 56, 59, 64]], [74, 78, 81, 83, 78], 78, "plucks", 302),
        ("amber_03.wav", 12.0, [[49, 52, 56, 59], [54, 57, 61, 64], [52, 56, 59, 63], [47, 50, 54, 57]], [71, 73, 76, 78, 73], 66, "pad", 303),
        ("amber_04.wav", 17.0, [[52, 56, 59, 63], [49, 52, 56, 61], [54, 57, 61, 64], [57, 61, 64, 68]], [76, 80, 81, 83, 80], 82, "bells", 304),
    ]

    for spec_list in (kyoto_specs, horizon_specs, amber_specs):
        for fname, dur, chords, melody, bpm, style, seed in spec_list:
            samples = synth_musical_track(dur, chords, melody, bpm, style, seed)
            write_wav(os.path.join(AUDIO_DIR, fname), samples)


def generate_foley_effects() -> None:
    rng = random.Random(999)

    # 1. Plastic tear (1.1s): Crisp high-passed cellophane rip with micro-bursts
    n = int(1.1 * SAMPLE_RATE)
    s = [0.0] * n
    prev = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        w = rng.uniform(-1.0, 1.0)
        hp = w - 0.85 * prev
        prev = w
        burst = 0.55 + 0.45 * math.sin(2.0 * math.pi * 17.0 * t + 2.5 * math.sin(t * 9.0))
        env = math.sin(math.pi * min(1.0, t / 1.1)) ** 0.45
        s[i] = 0.55 * hp * burst * env
    write_wav(os.path.join(FOLEY_DIR, "foley_plastic_tear.wav"), s)

    # 2. Plastic crinkle (0.30s): Short interactive shrink-wrap crinkle
    n = int(0.30 * SAMPLE_RATE)
    s = [0.0] * n
    prev = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        w = rng.uniform(-1.0, 1.0)
        hp = w - 0.82 * prev
        prev = w
        pop = 1.0 if rng.random() < 0.02 else 0.35
        env = math.sin(math.pi * (t / 0.30))
        s[i] = 0.50 * hp * pop * env
    write_wav(os.path.join(FOLEY_DIR, "foley_plastic_crinkle.wav"), s)

    # 3. Sleeve slide (0.85s): Warm fibrous matte cardboard friction
    n = int(0.85 * SAMPLE_RATE)
    s = [0.0] * n
    lp = 0.0
    prev = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        w = rng.uniform(-1.0, 1.0)
        # Band-pass roughly 400Hz - 2200Hz
        lp = 0.72 * lp + 0.28 * w
        bp = lp - 0.65 * prev
        prev = lp
        env = math.sin(math.pi * (t / 0.85)) * (0.7 + 0.3 * math.sin(2.0 * math.pi * 6.0 * t))
        s[i] = 0.75 * bp * env
    write_wav(os.path.join(FOLEY_DIR, "foley_sleeve_slide.wav"), s)

    # 4. Platter thud (0.35s): Heavy damped aluminum platter settle
    n = int(0.35 * SAMPLE_RATE)
    s = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        f = 68.0 * math.exp(-t * 14.0) + 34.0
        thump = math.sin(2.0 * math.pi * f * t) * math.exp(-t * 15.0)
        click = math.sin(2.0 * math.pi * 420.0 * t) * math.exp(-t * 75.0) * 0.22
        s[i] = 0.80 * thump + click
    write_wav(os.path.join(FOLEY_DIR, "foley_platter_thud.wav"), s)

    # 5. Tonearm lift (0.14s): Delicate mechanical cue-lever click
    n = int(0.14 * SAMPLE_RATE)
    s = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        c1 = math.sin(2.0 * math.pi * 1150.0 * t) * math.exp(-t * 90.0)
        c2 = math.sin(2.0 * math.pi * 320.0 * t) * math.exp(-t * 45.0) * 0.5
        s[i] = 0.50 * (c1 + c2)
    write_wav(os.path.join(FOLEY_DIR, "foley_tonearm_lift.wav"), s)

    # 6. Track tick (0.045s): Crisp high-definition detent click when crossing track boundary
    n = int(0.045 * SAMPLE_RATE)
    s = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        c = math.sin(2.0 * math.pi * 1680.0 * t) * math.exp(-t * 150.0)
        body = math.sin(2.0 * math.pi * 480.0 * t) * math.exp(-t * 110.0) * 0.45
        s[i] = 0.65 * (c + body)
    write_wav(os.path.join(FOLEY_DIR, "foley_track_tick.wav"), s)

    # 7. Needle drop (0.45s): Damped stylus landing + warm lead-in groove pops
    n = int(0.45 * SAMPLE_RATE)
    s = [0.0] * n
    lp = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        thump = math.sin(2.0 * math.pi * (82.0 * math.exp(-t * 18.0) + 40.0) * t) * math.exp(-t * 20.0)
        # Subtle lead-in groove pop around 0.04s and 0.17s
        pop1 = math.exp(-((t - 0.035) / 0.0025) ** 2) * rng.choice([-0.32, 0.32])
        pop2 = math.exp(-((t - 0.165) / 0.002) ** 2) * 0.22
        w = rng.uniform(-1.0, 1.0)
        lp = 0.85 * lp + 0.15 * w
        groove = lp * 0.09 * min(1.0, t / 0.05) * math.exp(-max(0.0, t - 0.25) * 4.5)
        s[i] = 0.65 * thump + pop1 + pop2 + groove
    write_wav(os.path.join(FOLEY_DIR, "foley_needle_drop.wav"), s)

    # 8. Vinyl crackle loop (5.0s): Cozy gentle surface warmth + subtle micro-pops, seamlessly looped
    n = int(5.0 * SAMPLE_RATE)
    s = [0.0] * n
    b0 = b1 = b2 = 0.0
    for i in range(n):
        w = rng.uniform(-1.0, 1.0)
        b0 = 0.992 * b0 + w * 0.055
        b1 = 0.960 * b1 + w * 0.095
        b2 = 0.780 * b2 + w * 0.160
        pink = (b0 + b1 + b2) * 0.18
        s[i] = pink
    # Add sparse gentle micro-pops
    for _ in range(38):
        pos = rng.randint(100, n - 100)
        amp = rng.uniform(0.08, 0.24) * rng.choice([-1.0, 1.0])
        for k in range(-18, 19):
            s[pos + k] += amp * math.exp(-abs(k) * 0.35) * math.cos(k * 0.9)
    # Crossfade loop boundaries (first/last 0.1s) for clickless infinite looping
    xf = int(0.1 * SAMPLE_RATE)
    for i in range(xf):
        alpha = i / xf
        mixed = s[i] * alpha + s[n - xf + i] * (1.0 - alpha)
        s[i] = mixed
        s[n - xf + i] = mixed
    write_wav(os.path.join(FOLEY_DIR, "foley_vinyl_crackle.wav"), s)

    # 9. Lid close (0.38s): Acrylic resonance + damped rubber feet stop
    n = int(0.38 * SAMPLE_RATE)
    s = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        thud = math.sin(2.0 * math.pi * (95.0 * math.exp(-t * 16.0) + 46.0) * t) * math.exp(-t * 17.0)
        acrylic = math.sin(2.0 * math.pi * 620.0 * t) * math.exp(-t * 36.0) * 0.22
        s[i] = 0.68 * thud + acrylic
    write_wav(os.path.join(FOLEY_DIR, "foley_lid_close.wav"), s)

    # 10. Record flip (0.32s): Airy swoosh + gentle tap
    n = int(0.32 * SAMPLE_RATE)
    s = [0.0] * n
    lp = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        w = rng.uniform(-1.0, 1.0)
        lp = 0.78 * lp + 0.22 * w
        swoosh = lp * math.sin(math.pi * (t / 0.32)) * 0.45
        tap = math.sin(2.0 * math.pi * 240.0 * max(0.0, t - 0.22)) * math.exp(-max(0.0, t - 0.22) * 55.0) * (1.0 if t > 0.22 else 0.0) * 0.4
        s[i] = swoosh + tap
    write_wav(os.path.join(FOLEY_DIR, "foley_record_flip.wav"), s)


def encode_png(width: int, height: int, rgb_bytes: bytearray, has_alpha: bool = False) -> bytes:
    """Minimal pure-Python PNG encoder using zlib."""
    channels = 4 if has_alpha else 3
    color_type = 6 if has_alpha else 2
    stride = width * channels
    raw = bytearray((stride + 1) * height)
    for y in range(height):
        row_start = y * (stride + 1)
        raw[row_start] = 0  # filter type None
        src_start = y * stride
        raw[row_start + 1 : row_start + 1 + stride] = rgb_bytes[src_start : src_start + stride]

    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    ihdr = struct.pack(">IIBBBBB", width, height, 8, color_type, 0, 0, 0)
    idat = zlib.compress(bytes(raw), level=6)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b"")


def clamp_u8(v: float) -> int:
    return max(0, min(255, int(round(v))))


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def generate_cover_kyoto(size: int = 512) -> bytes:
    buf = bytearray(size * size * 3)
    rng = random.Random(42)
    for y in range(size):
        ny = y / (size - 1)
        for x in range(size):
            nx = x / (size - 1)
            # Deep midnight indigo-obsidian gradient
            r = lerp(12.0, 26.0, ny)
            g = lerp(18.0, 32.0, ny)
            b = lerp(38.0, 56.0, ny)

            # Warm vermilion moon offset slightly up-right
            dx = nx - 0.56
            dy = ny - 0.38
            dist = math.hypot(dx, dy)
            if dist < 0.21:
                blend = 1.0 - max(0.0, (dist - 0.205) * 200.0)
                moon_r = lerp(228.0, 245.0, 1.0 - ny)
                moon_g = lerp(74.0, 148.0, max(0.0, 0.55 - ny) * 1.8)
                moon_b = 58.0
                r = lerp(r, moon_r, blend)
                g = lerp(g, moon_g, blend)
                b = lerp(b, moon_b, blend)

            # Subtle golden concentric water/sound ripples in lower half
            if ny > 0.58:
                ry = (ny - 0.62) * 2.4
                rx = nx - 0.50
                rad = math.hypot(rx, ry)
                ring = math.exp(-((rad * 18.0) % 1.0 - 0.5) ** 2 * 40.0) * math.exp(-rad * 2.2)
                r += ring * 95.0
                g += ring * 70.0
                b += ring * 28.0

            # Fine warm archival paper grain
            grain = rng.uniform(-4.5, 4.5)
            idx = (y * size + x) * 3
            buf[idx] = clamp_u8(r + grain)
            buf[idx + 1] = clamp_u8(g + grain)
            buf[idx + 2] = clamp_u8(b + grain)
    return encode_png(size, size, buf, has_alpha=False)


def generate_cover_horizon(size: int = 512) -> bytes:
    buf = bytearray(size * size * 3)
    rng = random.Random(77)
    for y in range(size):
        ny = y / (size - 1)
        for x in range(size):
            nx = x / (size - 1)
            # Warm cream Bauhaus background
            r, g, b = 236.0, 224.0, 202.0

            # Outer subtle inset frame
            border = min(nx, 1.0 - nx, ny, 1.0 - ny)
            if border < 0.045:
                r, g, b = 218.0, 204.0, 180.0
            else:
                dx = nx - 0.50
                dy = ny - 0.54
                dist = math.hypot(dx, dy)
                if ny < 0.54:
                    # Concentric retro sunrise bands
                    if dist < 0.34:
                        band = int(dist * 18.0) % 3
                        if band == 0:
                            r, g, b = 204.0, 82.0, 52.0
                        elif band == 1:
                            r, g, b = 228.0, 152.0, 58.0
                        else:
                            r, g, b = 46.0, 108.0, 114.0
                else:
                    # Deep teal & terracotta horizon stripes
                    stripe = int((ny - 0.54) * 16.0)
                    if stripe == 0:
                        r, g, b = 36.0, 58.0, 68.0
                    elif stripe % 2 == 1:
                        r, g, b = 44.0, 92.0, 98.0
                    else:
                        r, g, b = 224.0, 206.0, 178.0

            grain = rng.uniform(-4.0, 4.0)
            idx = (y * size + x) * 3
            buf[idx] = clamp_u8(r + grain)
            buf[idx + 1] = clamp_u8(g + grain)
            buf[idx + 2] = clamp_u8(b + grain)
    return encode_png(size, size, buf, has_alpha=False)


def generate_cover_amber(size: int = 512) -> bytes:
    buf = bytearray(size * size * 3)
    rng = random.Random(108)
    for y in range(size):
        ny = y / (size - 1)
        for x in range(size):
            nx = x / (size - 1)
            # Espresso-mahogany radial glow
            dx = nx - 0.45
            dy = ny - 0.46
            dist = math.hypot(dx, dy)
            glow = math.exp(-dist * 2.4)
            r = lerp(30.0, 198.0, glow)
            g = lerp(18.0, 118.0, glow)
            b = lerp(14.0, 38.0, glow)

            # Geometric champagne-gold resonance rings
            for rad in (0.14, 0.22, 0.31, 0.41):
                ring = math.exp(-((dist - rad) / 0.0045) ** 2)
                r = lerp(r, 238.0, ring * 0.78)
                g = lerp(g, 194.0, ring * 0.78)
                b = lerp(b, 106.0, ring * 0.78)

            # Diagonal minimalist brass needle line
            line_dist = abs((nx - 0.72) * 0.85 + (ny - 0.24) * 0.52)
            if nx > 0.44 and ny < 0.54 and line_dist < 0.006:
                r, g, b = 240.0, 206.0, 132.0

            grain = rng.uniform(-3.5, 3.5)
            idx = (y * size + x) * 3
            buf[idx] = clamp_u8(r + grain)
            buf[idx + 1] = clamp_u8(g + grain)
            buf[idx + 2] = clamp_u8(b + grain)
    return encode_png(size, size, buf, has_alpha=False)


def generate_app_icon(size: int = 1024) -> bytes:
    """Opaque 1024x1024 iOS AppIcon: walnut plinth + vinyl disc + brass sheen + tonearm."""
    buf = bytearray(size * size * 3)
    for y in range(size):
        ny = y / (size - 1)
        for x in range(size):
            nx = x / (size - 1)
            # Dark walnut grain base
            grain = 8.0 * math.sin(nx * 58.0 + math.sin(ny * 12.0) * 1.4)
            r = 48.0 + grain * 0.65 - ny * 12.0
            g = 31.0 + grain * 0.45 - ny * 8.0
            b = 22.0 + grain * 0.30 - ny * 6.0

            # Centered vinyl disc (slightly left to leave room for tonearm)
            cx, cy = 0.47, 0.52
            dx = nx - cx
            dy = ny - cy
            dist = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)

            if dist < 0.415:
                # Platter silver rim
                if dist > 0.402:
                    r, g, b = 152.0, 146.0, 138.0
                elif dist > 0.145:
                    # Black vinyl grooves + anisotropic specular butterfly
                    groove = 0.5 + 0.5 * math.sin(dist * 460.0)
                    lobe = (math.cos(ang - 0.72) ** 2) ** 3.2
                    spec = lobe * 78.0 + groove * 9.0
                    r = 16.0 + spec * 1.05
                    g = 16.0 + spec * 0.96
                    b = 19.0 + spec * 0.88
                elif dist > 0.022:
                    # Champagne-gold & vermilion center label
                    r, g, b = 208.0, 152.0, 68.0
                    if dist < 0.055:
                        r, g, b = 176.0, 68.0, 48.0
                else:
                    # Spindle
                    r, g, b = 216.0, 206.0, 184.0

            # Tonearm pivot top-right (0.83, 0.22) to cartridge (0.67, 0.64)
            px, py = 0.83, 0.22
            pdist = math.hypot(nx - px, ny - py)
            if pdist < 0.068:
                r, g, b = 194.0, 178.0, 148.0
            if pdist < 0.036:
                r, g, b = 78.0, 74.0, 70.0

            # Tonearm wand line segment from (0.83, 0.22) to (0.68, 0.62)
            ax, ay = 0.83, 0.22
            bx, by = 0.68, 0.62
            abx, aby = bx - ax, by - ay
            ab2 = abx * abx + aby * aby
            t = max(0.0, min(1.0, ((nx - ax) * abx + (ny - ay) * aby) / ab2))
            proj_x = ax + t * abx
            proj_y = ay + t * aby
            ldist = math.hypot(nx - proj_x, ny - proj_y)
            if ldist < 0.012:
                r, g, b = 218.0, 212.0, 202.0

            # Headshell near (0.675, 0.635)
            if abs(nx - 0.675) < 0.022 and abs(ny - 0.645) < 0.038:
                r, g, b = 42.0, 40.0, 42.0

            idx = (y * size + x) * 3
            buf[idx] = clamp_u8(r)
            buf[idx + 1] = clamp_u8(g)
            buf[idx + 2] = clamp_u8(b)
    return encode_png(size, size, buf, has_alpha=False)


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate CC0 audio, foley, and fallback image assets.")
    parser.add_argument(
        "--overwrite-images",
        action="store_true",
        help="Overwrite existing album covers and AppIcon with procedural fallbacks.",
    )
    args = parser.parse_args()

    ensure_dirs()
    print("Generating musical demo tracks...")
    generate_music_catalog()
    print("Generating procedural foley effects...")
    generate_foley_effects()

    if args.overwrite_images:
        print("Generating fallback album covers and AppIcon...")
        with open(os.path.join(COVERS_DIR, "cover_midnight_kyoto.png"), "wb") as f:
            f.write(generate_cover_kyoto(512))
        with open(os.path.join(COVERS_DIR, "cover_analog_horizon.png"), "wb") as f:
            f.write(generate_cover_horizon(512))
        with open(os.path.join(COVERS_DIR, "cover_amber_room.png"), "wb") as f:
            f.write(generate_cover_amber(512))
        with open(APPICON_PATH, "wb") as f:
            f.write(generate_app_icon(1024))
    else:
        print("Skipping album covers and AppIcon (pass --overwrite-images to overwrite).")
    print("Asset generation complete.")


if __name__ == "__main__":
    main()
