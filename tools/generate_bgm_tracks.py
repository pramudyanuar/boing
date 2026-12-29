#!/usr/bin/env python3
"""
Synthesizes warm, catchy, studio-quality seamlessly looping BGM tracks & crisp UI/SFX
for BOING! Bounce to Space (Lobby Cozy Pop, Bounce Arcade Synth-Pop, Space Cosmic Dream)
and installs them into both assets/sounds/ and Roblox Studio content/sounds/boing/.
"""
import math
import os
import shutil
import subprocess
import wave
from pathlib import Path
import numpy as np

SR = 44100
PROJECT_DIR = Path("/home/pramudyanuar/roblox-games/boing-bounce-to-space")
OUT_DIR = PROJECT_DIR / "assets" / "sounds"
STUDIO_SOUNDS_DIR = Path(
    "/home/pramudyanuar/.var/app/org.vinegarhq.Vinegar/data/vinegar/versions/"
    "version-f5b76192db064e09/content/sounds/boing"
)
OUT_DIR.mkdir(parents=True, exist_ok=True)
STUDIO_SOUNDS_DIR.mkdir(parents=True, exist_ok=True)


def midi_to_hz(m: float) -> float:
    return 440.0 * (2.0 ** ((m - 69.0) / 12.0))


def one_pole_lowpass(x: np.ndarray, cutoff_hz: float) -> np.ndarray:
    """Fast vectorized FFT brickwall-gentle lowpass filter (zero phase smear, seamless loop!)."""
    n = len(x)
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    # Smooth 2nd-order Butterworth-like rolloff
    H = 1.0 / np.sqrt(1.0 + (freqs / max(cutoff_hz, 40.0)) ** 4)
    return np.fft.irfft(np.fft.rfft(x) * H, n=n)


def stereo_reverb_loop(L: np.ndarray, R: np.ndarray, mix: float = 0.22, decay: float = 0.45) -> tuple[np.ndarray, np.ndarray]:
    """Circular stereo delay-tap reverb — 100% seamless at loop boundaries!"""
    n = len(L)
    wetL = np.zeros(n, dtype=np.float64)
    wetR = np.zeros(n, dtype=np.float64)
    taps = [
        (0.037, 0.55, True),
        (0.071, 0.42, False),
        (0.113, 0.34, True),
        (0.167, 0.25, False),
        (0.233, 0.18, True),
        (0.311, 0.12, False),
    ]
    for d_sec, gain, cross in taps:
        shift = int(d_sec * SR) % n
        g = gain * decay
        if cross:
            wetL += np.roll(R, shift) * g
            wetR += np.roll(L, shift) * g
        else:
            wetL += np.roll(L, shift) * g
            wetR += np.roll(R, shift) * g
    wetL = one_pole_lowpass(wetL, 3800.0)
    wetR = one_pole_lowpass(wetR, 3800.0)
    return L * (1.0 - mix) + wetL * mix, R * (1.0 - mix) + wetR * mix


def add_wrap(buf: np.ndarray, start_idx: int, seg: np.ndarray):
    """Add segment into buffer with circular wrap-around so tails loop seamlessly!"""
    n = len(buf)
    m = len(seg)
    s = start_idx % n
    end = s + m
    if end <= n:
        buf[s:end] += seg
    else:
        first = n - s
        buf[s:] += seg[:first]
        rem = m - first
        if rem <= n:
            buf[:rem] += seg[first:]
        else:
            buf[:n] += seg[first : first + n]


def synth_rhodes_note(midi: float, dur: float, amp: float = 0.20) -> np.ndarray:
    """Warm Fender Rhodes electric piano tone (rich fundamental + bell tine attack)."""
    n = int((dur + 0.35) * SR)
    t = np.arange(n) / SR
    f = midi_to_hz(midi)
    env = (1.0 - np.exp(-t * 140.0)) * np.exp(-t * (1.6 / max(dur, 0.25)))
    # Release fade near end
    rel_mask = t > dur
    env[rel_mask] *= np.exp(-(t[rel_mask] - dur) * 14.0)
    tine_env = np.exp(-t * 22.0)
    sig = (
        0.72 * np.sin(2 * math.pi * f * t)
        + 0.20 * np.sin(2 * math.pi * 2 * f * t) * np.exp(-t * 2.4)
        + 0.08 * np.sin(2 * math.pi * 3 * f * t) * np.exp(-t * 5.0)
        + 0.10 * np.sin(2 * math.pi * 7 * f * t) * tine_env
    )
    trem = 1.0 + 0.06 * np.sin(2 * math.pi * 4.2 * t)
    return sig * env * trem * amp


def synth_marimba_note(midi: float, dur: float, amp: float = 0.24) -> np.ndarray:
    """Warm wooden toy marimba / kalimba pluck."""
    n = int((dur + 0.22) * SR)
    t = np.arange(n) / SR
    f = midi_to_hz(midi)
    env = (1.0 - np.exp(-t * 260.0)) * np.exp(-t * 7.2)
    sig = (
        0.82 * np.sin(2 * math.pi * f * t)
        + 0.16 * np.sin(2 * math.pi * 4 * f * t) * np.exp(-t * 26.0)
        + 0.06 * np.sin(2 * math.pi * 2 * f * t) * np.exp(-t * 12.0)
    )
    return sig * env * amp


def synth_bass_note(midi: float, dur: float, amp: float = 0.28, bright: float = 0.25) -> np.ndarray:
    """Warm round sub+mid bass with tight groove envelope."""
    n = int((dur + 0.08) * SR)
    t = np.arange(n) / SR
    f = midi_to_hz(midi)
    env = (1.0 - np.exp(-t * 180.0)) * np.exp(-t * 1.4)
    rel = t > dur
    env[rel] *= np.exp(-(t[rel] - dur) * 28.0)
    sig = (
        0.78 * np.sin(2 * math.pi * f * t)
        + bright * np.sin(2 * math.pi * 2 * f * t) * np.exp(-t * 3.5)
        + (bright * 0.45) * np.sin(2 * math.pi * 3 * f * t) * np.exp(-t * 8.0)
    )
    return sig * env * amp


def synth_lead_note(midi: float, dur: float, amp: float = 0.22, vibrato: float = 4.5) -> np.ndarray:
    """Joyful Nintendo-style soft lead (warm triangle + sine + gentle vibrato)."""
    n = int((dur + 0.18) * SR)
    t = np.arange(n) / SR
    f = midi_to_hz(midi)
    vib_depth = 0.0045 * np.clip((t - 0.08) * 5.0, 0.0, 1.0)
    phase = 2 * math.pi * f * t + (vib_depth * f / vibrato) * np.sin(2 * math.pi * vibrato * t)
    # Soft band-limited pulse-triangle blend
    sig = (
        0.65 * np.sin(phase)
        + 0.24 * np.sin(2 * phase) * np.exp(-t * 2.0)
        + 0.12 * np.sin(3 * phase) * np.exp(-t * 3.5)
        + 0.05 * np.sin(5 * phase) * np.exp(-t * 8.0)
    )
    env = (1.0 - np.exp(-t * 160.0)) * (0.72 + 0.28 * np.exp(-t * 4.0))
    rel = t > dur
    env[rel] *= np.exp(-(t[rel] - dur) * 18.0)
    return sig * env * amp


def synth_pad_chord(midis: list[float], dur: float, amp: float = 0.14) -> tuple[np.ndarray, np.ndarray]:
    """Lush detuned stereo cosmic synth pad."""
    n = int((dur + 0.7) * SR)
    t = np.arange(n) / SR
    env = (1.0 - np.exp(-t * 3.8))
    rel = t > dur
    env[rel] *= np.exp(-(t[rel] - dur) * 4.2)
    L = np.zeros(n, dtype=np.float64)
    R = np.zeros(n, dtype=np.float64)
    for idx, m in enumerate(midis):
        f = midi_to_hz(m)
        # Detuned stereo pair
        dL = f * 0.9972
        dR = f * 1.0028
        wL = 0.7 * np.sin(2 * math.pi * dL * t) + 0.22 * np.sin(4 * math.pi * dL * t) + 0.08 * np.sin(6 * math.pi * dL * t)
        wR = 0.7 * np.sin(2 * math.pi * dR * t) + 0.22 * np.sin(4 * math.pi * dR * t) + 0.08 * np.sin(6 * math.pi * dR * t)
        pan = 0.35 + 0.3 * (idx / max(len(midis) - 1, 1))
        L += wL * (1.0 - pan * 0.4)
        R += wR * (0.6 + pan * 0.4)
    scale = amp / max(len(midis), 1)
    return L * env * scale, R * env * scale


def synth_kick(amp: float = 0.36, punch: float = 1.0) -> np.ndarray:
    """Warm tight electronic/lo-fi kick drum."""
    n = int(0.18 * SR)
    t = np.arange(n) / SR
    freq = 48.0 + 110.0 * punch * np.exp(-t * 36.0)
    phase = 2 * math.pi * np.cumsum(freq) / SR
    env = (1.0 - np.exp(-t * 500.0)) * np.exp(-t * 19.0)
    return np.sin(phase) * env * amp


def synth_rimshot(amp: float = 0.16) -> np.ndarray:
    """Soft lo-fi wooden rimshot / pop snap."""
    n = int(0.085 * SR)
    t = np.arange(n) / SR
    rng = np.random.default_rng(42)
    noise = rng.standard_normal(n) * np.exp(-t * 58.0) * 0.35
    wood = (np.sin(2 * math.pi * 620.0 * t) + 0.5 * np.sin(2 * math.pi * 1180.0 * t)) * np.exp(-t * 44.0)
    return (wood * 0.7 + noise) * amp


def synth_hihat(amp: float = 0.075, open_hat: bool = False) -> np.ndarray:
    """Soft crisp shaker/hi-hat."""
    dur = 0.14 if open_hat else 0.045
    n = int(dur * SR)
    t = np.arange(n) / SR
    rng = np.random.default_rng(99 if open_hat else 17)
    noise = rng.standard_normal(n)
    # Highpass via simple difference
    hp = np.diff(noise, prepend=0.0)
    hp = np.diff(hp, prepend=0.0)
    env = np.exp(-t * (22.0 if open_hat else 90.0))
    return hp * env * amp * 0.35


def save_ogg(name: str, L: np.ndarray, R: np.ndarray, peak_db: float = -1.5):
    """Normalize cleanly, soft-limit, write temp WAV, encode OGG Vorbis via ffmpeg, copy to Studio."""
    stereo = np.stack([L, R], axis=1)
    peak = np.max(np.abs(stereo)) + 1e-9
    target = 10.0 ** (peak_db / 20.0)
    stereo = stereo * (target / peak)
    # Gentle warm soft-clip safety
    stereo = np.tanh(stereo * 1.05) / np.tanh(1.05) * target
    pcm = np.clip(stereo * 32767.0, -32768, 32767).astype(np.int16)

    wav_tmp = OUT_DIR / f"{name}.wav"
    ogg_out = OUT_DIR / f"{name}.ogg"
    with wave.open(str(wav_tmp), "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())

    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav_tmp), "-c:a", "libvorbis", "-q:a", "5", str(ogg_out)],
        check=True,
    )
    wav_tmp.unlink()
    shutil.copy2(ogg_out, STUDIO_SOUNDS_DIR / ogg_out.name)
    kb = ogg_out.stat().st_size / 1024.0
    print(f"[AUDIO] Exported {ogg_out.name} ({kb:.1f} KB) -> assets/sounds & Studio content/sounds/boing/")


# =============================================================================
# TRACK 1: BGM_LOBBY (Cozy Sunny Toy-Town Rhodes & Marimba Groove, 104 BPM)
# =============================================================================
def build_bgm_lobby():
    bpm = 104.0
    beat = 60.0 / bpm
    bars = 8
    total_beats = bars * 4
    n = int(round(total_beats * beat * SR))
    L = np.zeros(n, dtype=np.float64)
    R = np.zeros(n, dtype=np.float64)

    # 8-bar cozy jazzy pop progression (Key of C major)
    chords = [
        ([53, 57, 60, 64], 41),  # Fmaj7
        ([52, 55, 59, 62], 40),  # Em7
        ([50, 53, 57, 60], 38),  # Dm7
        ([48, 52, 55, 59], 36),  # Cmaj7
        ([53, 57, 60, 64], 41),  # Fmaj7
        ([52, 56, 59, 62], 40),  # E7
        ([57, 60, 64, 67], 45),  # Am7
        ([55, 59, 62, 65], 43),  # G7
    ]

    for bar_i, (notes, bass_root) in enumerate(chords):
        bar_beat = bar_i * 4.0
        # Syncopated Bossa-Pop Rhodes chords (beats 0, 1.5, 3.0)
        for off, dur, vel in [(0.0, 1.4, 0.14), (1.5, 1.3, 0.11), (3.0, 0.9, 0.12)]:
            idx = int((bar_beat + off) * beat * SR)
            for ni, m in enumerate(notes):
                sig = synth_rhodes_note(m, dur * beat, amp=vel)
                pan = 0.35 + 0.3 * (ni / 3.0)
                add_wrap(L, idx + ni * 320, sig * (1.0 - pan * 0.35))
                add_wrap(R, idx + ni * 320, sig * (0.65 + pan * 0.35))

        # Warm bouncy bass groove
        bass_pattern = [(0.0, bass_root, 1.2), (1.5, bass_root + 7, 0.8), (2.5, bass_root, 0.8), (3.5, bass_root + 5, 0.45)]
        for off, bm, bdur in bass_pattern:
            sig = synth_bass_note(bm, bdur * beat, amp=0.26, bright=0.18)
            idx = int((bar_beat + off) * beat * SR)
            add_wrap(L, idx, sig)
            add_wrap(R, idx, sig)

        # Chill Bossa/Lo-fi percussion
        for k_off in (0.0, 2.5):
            k = synth_kick(0.30, punch=0.75)
            idx = int((bar_beat + k_off) * beat * SR)
            add_wrap(L, idx, k)
            add_wrap(R, idx, k)
        for s_off in (1.0, 3.0):
            s = synth_rimshot(0.14)
            idx = int((bar_beat + s_off) * beat * SR)
            add_wrap(L, idx, s * 0.9)
            add_wrap(R, idx, s * 1.1)
        for h_step in range(8):
            h = synth_hihat(0.06 if h_step % 2 == 0 else 0.035)
            idx = int((bar_beat + h_step * 0.5) * beat * SR)
            add_wrap(L, idx, h * 1.08)
            add_wrap(R, idx, h * 0.92)

    # Catchy cheerful Marimba/Celesta melody over 8 bars (beat_pos, midi, dur_beats)
    melody = [
        # Bar 0 (Fmaj7)
        (0.0, 72, 0.5), (0.5, 76, 0.5), (1.0, 79, 0.75), (2.0, 76, 0.5), (2.5, 72, 0.5), (3.0, 74, 0.75),
        # Bar 1 (Em7)
        (4.0, 76, 1.0), (5.5, 74, 0.5), (6.0, 71, 0.75), (7.0, 74, 0.75),
        # Bar 2 (Dm7)
        (8.0, 72, 0.5), (8.5, 69, 0.5), (9.0, 72, 0.75), (10.0, 74, 0.5), (10.5, 76, 0.5), (11.0, 77, 0.75),
        # Bar 3 (Cmaj7)
        (12.0, 76, 1.25), (13.5, 72, 0.5), (14.0, 79, 1.5),
        # Bar 4 (Fmaj7)
        (16.0, 81, 0.75), (17.0, 79, 0.5), (17.5, 76, 0.5), (18.0, 72, 0.75), (19.0, 76, 0.75),
        # Bar 5 (E7)
        (20.0, 76, 0.5), (20.5, 74, 0.5), (21.0, 76, 0.75), (22.0, 80, 0.75), (23.0, 76, 0.75),
        # Bar 6 (Am7)
        (24.0, 81, 0.75), (25.0, 79, 0.5), (25.5, 76, 0.5), (26.0, 74, 0.5), (26.5, 72, 0.5), (27.0, 76, 0.75),
        # Bar 7 (G7)
        (28.0, 74, 0.75), (29.0, 72, 0.5), (29.5, 74, 0.5), (30.0, 76, 0.5), (30.5, 74, 0.5), (31.0, 71, 0.75),
    ]
    for bpos, m, d in melody:
        idx = int(bpos * beat * SR)
        m_sig = synth_marimba_note(m, d * beat, amp=0.22)
        r_sig = synth_rhodes_note(m, d * beat, amp=0.07)
        add_wrap(L, idx, m_sig * 0.92)
        add_wrap(R, idx, m_sig * 1.08)
        add_wrap(L, idx, r_sig * 0.92)
        add_wrap(R, idx, r_sig * 1.08)

    L, R = stereo_reverb_loop(L, R, mix=0.24, decay=0.45)
    L = one_pole_lowpass(L, 9500.0)
    R = one_pole_lowpass(R, 9500.0)
    save_ogg("bgm_lobby", L, R, peak_db=-2.0)


# =============================================================================
# TRACK 2: BGM_BOUNCE (Upbeat Bouncy Arcade / Mario-Wonder Synth-Pop, 126 BPM)
# =============================================================================
def build_bgm_bounce():
    bpm = 126.0
    beat = 60.0 / bpm
    bars = 8
    n = int(round(bars * 4 * beat * SR))
    L = np.zeros(n, dtype=np.float64)
    R = np.zeros(n, dtype=np.float64)

    chords = [
        ([60, 64, 67], 36),  # C
        ([59, 62, 67], 43),  # G/B
        ([57, 60, 64], 45),  # Am
        ([53, 57, 60], 41),  # F
        ([50, 53, 57], 38),  # Dm
        ([55, 59, 62], 43),  # G
        ([52, 55, 59], 40),  # Em -> A
        ([55, 59, 62, 65], 43),  # G7
    ]

    for bar_i, (notes, bass_root) in enumerate(chords):
        bar_beat = bar_i * 4.0
        # Energetic off-beat synth stabs
        for off in (0.0, 0.75, 1.5, 2.5, 3.25):
            idx = int((bar_beat + off) * beat * SR)
            for ni, m in enumerate(notes):
                sig = synth_rhodes_note(m, 0.42 * beat, amp=0.11)
                add_wrap(L, idx, sig * (0.85 if ni % 2 == 0 else 1.1))
                add_wrap(R, idx, sig * (1.1 if ni % 2 == 0 else 0.85))

        # Bouncy octave funk bassline!
        for step in range(8):
            bm = bass_root if step % 2 == 0 else (bass_root + 12)
            sig = synth_bass_note(bm, 0.42 * beat, amp=0.25, bright=0.35)
            idx = int((bar_beat + step * 0.5) * beat * SR)
            add_wrap(L, idx, sig)
            add_wrap(R, idx, sig)

        # Punchy 4-on-the-floor pop beat!
        for k_off in (0.0, 1.0, 2.0, 3.0):
            k = synth_kick(0.36, punch=1.15)
            idx = int((bar_beat + k_off) * beat * SR)
            add_wrap(L, idx, k)
            add_wrap(R, idx, k)
        for s_off in (1.0, 3.0):
            s = synth_rimshot(0.18)
            idx = int((bar_beat + s_off) * beat * SR)
            add_wrap(L, idx, s)
            add_wrap(R, idx, s)
        for h_step in range(8):
            h = synth_hihat(0.085 if h_step % 2 == 1 else 0.04, open_hat=(h_step == 7))
            idx = int((bar_beat + h_step * 0.5) * beat * SR)
            add_wrap(L, idx, h * 0.9)
            add_wrap(R, idx, h * 1.1)

    # Catchy jumping arcade lead melody!
    melody = [
        (0.0, 72, 0.5), (0.5, 76, 0.5), (1.0, 79, 0.5), (1.5, 84, 0.75), (2.5, 79, 0.5), (3.0, 76, 0.75),
        (4.0, 74, 0.5), (4.5, 79, 0.5), (5.0, 83, 0.75), (6.0, 79, 0.5), (6.5, 74, 0.5), (7.0, 76, 0.75),
        (8.0, 72, 0.5), (8.5, 76, 0.5), (9.0, 81, 0.75), (10.0, 79, 0.5), (10.5, 76, 0.5), (11.0, 72, 0.75),
        (12.0, 77, 0.5), (12.5, 81, 0.5), (13.0, 84, 0.75), (14.0, 81, 0.5), (14.5, 79, 0.5), (15.0, 76, 0.75),
        (16.0, 74, 0.5), (16.5, 77, 0.5), (17.0, 81, 0.75), (18.0, 79, 0.5), (18.5, 77, 0.5), (19.0, 74, 0.75),
        (20.0, 79, 0.5), (20.5, 83, 0.5), (21.0, 86, 0.75), (22.0, 83, 0.5), (22.5, 79, 0.5), (23.0, 81, 0.75),
        (24.0, 79, 0.75), (25.0, 76, 0.5), (25.5, 79, 0.5), (26.0, 81, 0.75), (27.0, 84, 0.75),
        (28.0, 83, 0.5), (28.5, 79, 0.5), (29.0, 74, 0.5), (29.5, 79, 0.5), (30.0, 83, 0.5), (30.5, 86, 0.5), (31.0, 84, 0.75),
    ]
    for bpos, m, d in melody:
        idx = int(bpos * beat * SR)
        sig = synth_lead_note(m, d * beat, amp=0.22)
        add_wrap(L, idx, sig * 1.05)
        add_wrap(R, idx, sig * 0.95)

    L, R = stereo_reverb_loop(L, R, mix=0.20, decay=0.40)
    L = one_pole_lowpass(L, 11500.0)
    R = one_pole_lowpass(R, 11500.0)
    save_ogg("bgm_bounce", L, R, peak_db=-1.8)


# =============================================================================
# TRACK 3: BGM_SPACE (Dreamy Cosmic Synthwave / Mario Galaxy Vibe, 108 BPM)
# =============================================================================
def build_bgm_space():
    bpm = 108.0
    beat = 60.0 / bpm
    bars = 8
    n = int(round(bars * 4 * beat * SR))
    L = np.zeros(n, dtype=np.float64)
    R = np.zeros(n, dtype=np.float64)

    chords = [
        ([57, 60, 64, 71], 45),  # Am9
        ([53, 57, 60, 64], 41),  # Fmaj7
        ([48, 52, 55, 59], 36),  # Cmaj7
        ([55, 59, 62, 64], 43),  # G6
        ([57, 60, 64, 71], 45),  # Am9
        ([53, 57, 60, 64], 41),  # Fmaj7
        ([50, 53, 57, 64], 38),  # Dm9
        ([52, 56, 59, 64], 40),  # E7
    ]

    for bar_i, (notes, bass_root) in enumerate(chords):
        bar_beat = bar_i * 4.0
        pL, pR = synth_pad_chord(notes, 3.85 * beat, amp=0.24)
        idx0 = int(bar_beat * beat * SR)
        add_wrap(L, idx0, pL)
        add_wrap(R, idx0, pR)

        # Pulsing synthwave 8th-note deep bass
        for step in range(8):
            sig = synth_bass_note(bass_root, 0.36 * beat, amp=0.20, bright=0.22)
            idx = int((bar_beat + step * 0.5) * beat * SR)
            add_wrap(L, idx, sig)
            add_wrap(R, idx, sig)

        # Sparkling crystalline starlight arpeggios
        arp_seq = notes + [notes[1] + 12, notes[2] + 12, notes[3] + 12, notes[2] + 12]
        for step, am in enumerate(arp_seq):
            sig = synth_marimba_note(am + 12, 0.38 * beat, amp=0.095)
            idx = int((bar_beat + step * 0.5) * beat * SR)
            pan = 0.2 + 0.6 * ((step % 4) / 3.0)
            add_wrap(L, idx, sig * (1.0 - pan * 0.5))
            add_wrap(R, idx, sig * (0.5 + pan * 0.5))

        # Soft dreamy cosmic heartbeat kick
        for k_off in (0.0, 2.0):
            k = synth_kick(0.24, punch=0.65)
            idx = int((bar_beat + k_off) * beat * SR)
            add_wrap(L, idx, k)
            add_wrap(R, idx, k)

    # Soaring space lead melody
    melody = [
        (0.0, 76, 1.5), (1.5, 79, 0.5), (2.0, 81, 1.75),
        (4.0, 79, 1.5), (5.5, 76, 0.5), (6.0, 72, 1.75),
        (8.0, 74, 1.5), (9.5, 76, 0.5), (10.0, 79, 1.75),
        (12.0, 76, 1.5), (13.5, 74, 0.5), (14.0, 71, 1.75),
        (16.0, 81, 1.5), (17.5, 83, 0.5), (18.0, 84, 1.75),
        (20.0, 81, 1.5), (21.5, 79, 0.5), (22.0, 76, 1.75),
        (24.0, 77, 1.5), (25.5, 76, 0.5), (26.0, 74, 1.75),
        (28.0, 76, 1.5), (29.5, 79, 0.5), (30.0, 80, 1.75),
    ]
    for bpos, m, d in melody:
        idx = int(bpos * beat * SR)
        sig = synth_lead_note(m, d * beat, amp=0.18, vibrato=5.2)
        add_wrap(L, idx, sig * 0.95)
        add_wrap(R, idx, sig * 1.05)

    L, R = stereo_reverb_loop(L, R, mix=0.34, decay=0.58)
    L = one_pole_lowpass(L, 9800.0)
    R = one_pole_lowpass(R, 9800.0)
    save_ogg("bgm_space", L, R, peak_db=-2.2)


# =============================================================================
# CRISP POLISHED SFX (Replacing ugly volume_slider.ogg clicks!)
# =============================================================================
def build_clean_sfx():
    # 1. Crisp cheerful coin chime (B5 -> E6 sparkling bell!)
    n = int(0.32 * SR)
    L = np.zeros(n)
    R = np.zeros(n)
    n1 = synth_marimba_note(83, 0.10, 0.5)
    n2 = synth_marimba_note(88, 0.20, 0.55)
    add_wrap(L, 0, n1[: min(len(n1), n)])
    add_wrap(R, 0, n1[: min(len(n1), n)])
    off = int(0.065 * SR)
    add_wrap(L, off, n2[: min(len(n2), n - off)])
    add_wrap(R, off, n2[: min(len(n2), n - off)])
    save_ogg("sfx_coin", L, R, peak_db=-2.0)

    # 2. Clean bubbly UI pop click
    n = int(0.09 * SR)
    t = np.arange(n) / SR
    freq = 520.0 + 380.0 * np.exp(-t * 48.0)
    phase = 2 * math.pi * np.cumsum(freq) / SR
    pop = np.sin(phase) * (1.0 - np.exp(-t * 380.0)) * np.exp(-t * 42.0)
    save_ogg("sfx_ui_click", pop, pop, peak_db=-3.0)

    # 3. Musical Perfect Chime (bright C6 sparkle chord)
    n = int(0.45 * SR)
    L = np.zeros(n)
    R = np.zeros(n)
    for idx_i, m in enumerate([72, 76, 79, 84]):
        seg = synth_rhodes_note(m, 0.28, 0.28)
        off = int(idx_i * 0.018 * SR)
        m_len = min(len(seg), n - off)
        L[off : off + m_len] += seg[:m_len]
        R[off : off + m_len] += seg[:m_len]
    save_ogg("sfx_perfect", L, R, peak_db=-1.8)


if __name__ == "__main__":
    print("=== Synthesizing BOING! Studio BGM & Crisp SFX ===")
    build_bgm_lobby()
    build_bgm_bounce()
    build_bgm_space()
    build_clean_sfx()
    print("=== ALL AUDIO GENERATED & INSTALLED ===")
