"""Synthesize the game's mono WAV assets without external dependencies."""

import math
import os
import random
import struct
import wave


SAMPLE_RATE = 22050
MUSIC_SECONDS = 12
AUDIO_DIR = os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "game", "assets", "audio"
)

# Effect duration and voices (onset, duration, initial Hz, final Hz, gain, timbre).
EFFECTS = {
    "ui_click": (0.085, [(0, 0.080, 740, 570, 0.50, "lute")]),
    "ui_open": (0.26, [(0, 0.16, 330, 390, 0.42, "lute"),
                       (0.075, 0.18, 523, 587, 0.34, "bell")]),
    "forge_roll": (0.56, [(0, 0.50, 0, 0, 0.24, "noise"),
                          (0.04, 0.13, 294, 330, 0.34, "lute"),
                          (0.15, 0.12, 392, 440, 0.31, "lute"),
                          (0.26, 0.12, 494, 554, 0.30, "lute"),
                          (0.37, 0.18, 659, 698, 0.31, "bell")]),
    "forge_jackpot": (0.94, [(0, 0.31, 392, 392, 0.43, "lute"),
                             (0.11, 0.34, 494, 494, 0.37, "lute"),
                             (0.22, 0.43, 587, 587, 0.34, "bell"),
                             (0.34, 0.59, 784, 784, 0.33, "bell"),
                             (0.40, 0.52, 1175, 1175, 0.13, "bell")]),
    "forge_break": (0.44, [(0, 0.22, 235, 80, 0.52, "lute"),
                           (0.025, 0.29, 0, 0, 0.47, "noise"),
                           (0.11, 0.30, 154, 64, 0.36, "soft")]),
    "coin_sell": (0.42, [(0, 0.18, 784, 784, 0.43, "bell"),
                         (0.065, 0.28, 1047, 1047, 0.29, "bell"),
                         (0.14, 0.27, 1319, 1319, 0.17, "bell")]),
    "attack_shoot": (0.19, [(0, 0.16, 610, 240, 0.44, "reed"),
                            (0.014, 0.17, 0, 0, 0.38, "noise")]),
    "hit_normal": (0.15, [(0, 0.14, 175, 80, 0.59, "soft"),
                          (0, 0.085, 0, 0, 0.39, "noise")]),
    "hit_crit": (0.32, [(0, 0.19, 255, 76, 0.59, "reed"),
                        (0.01, 0.16, 0, 0, 0.40, "noise"),
                        (0.055, 0.25, 698, 600, 0.26, "bell")]),
    "status_fire": (0.37, [(0, 0.35, 0, 0, 0.48, "noise"),
                           (0.012, 0.22, 270, 128, 0.41, "reed"),
                           (0.16, 0.19, 196, 118, 0.22, "soft")]),
    "status_ice": (0.48, [(0, 0.33, 698, 784, 0.42, "bell"),
                          (0.065, 0.40, 1047, 1047, 0.21, "bell"),
                          (0.13, 0.28, 1319, 1175, 0.11, "bell")]),
    "status_shock": (0.28, [(0, 0.17, 395, 840, 0.38, "reed"),
                            (0.038, 0.14, 0, 0, 0.48, "noise"),
                            (0.10, 0.17, 800, 245, 0.32, "reed")]),
    "status_poison": (0.49, [(0, 0.18, 210, 325, 0.35, "soft"),
                             (0.12, 0.19, 176, 244, 0.36, "reed"),
                             (0.26, 0.22, 255, 148, 0.27, "soft"),
                             (0.08, 0.36, 0, 0, 0.19, "noise")]),
    "explosion": (0.67, [(0, 0.54, 117, 48, 0.55, "soft"),
                         (0.012, 0.65, 0, 0, 0.60, "noise"),
                         (0.04, 0.27, 205, 64, 0.28, "reed")]),
    "dash": (0.25, [(0, 0.24, 0, 0, 0.48, "noise"),
                    (0.013, 0.22, 410, 115, 0.32, "soft")]),
    "chest_open": (0.75, [(0, 0.17, 135, 87, 0.48, "lute"),
                          (0.10, 0.24, 330, 330, 0.30, "lute"),
                          (0.19, 0.35, 494, 494, 0.32, "bell"),
                          (0.31, 0.43, 659, 659, 0.29, "bell")]),
    "victory": (1.28, [(0, 0.35, 392, 392, 0.40, "lute"),
                        (0.13, 0.36, 494, 494, 0.37, "lute"),
                        (0.26, 0.43, 587, 587, 0.34, "lute"),
                        (0.42, 0.84, 784, 784, 0.31, "bell"),
                        (0.42, 0.78, 392, 392, 0.22, "soft")]),
    "defeat": (1.16, [(0, 0.40, 349, 349, 0.41, "lute"),
                       (0.19, 0.45, 294, 294, 0.38, "lute"),
                       (0.39, 0.73, 220, 220, 0.33, "reed"),
                       (0.43, 0.72, 147, 147, 0.22, "soft")]),
}


def smoothstep(value):
    return value * value * (3.0 - 2.0 * value)


def add_voice(mix, start, duration, pitch, end_pitch, gain, timbre, adsr, *, rng=None, loop=False):
    """Mix a continuous pitch sweep with a zero-ended ADSR envelope."""
    start_sample = round(start * SAMPLE_RATE)
    count = round(duration * SAMPLE_RATE)
    attack, decay, sustain, release = adsr
    attack_samples = min(max(1, round(attack * SAMPLE_RATE)), count // 3)
    release_samples = min(max(1, round(release * SAMPLE_RATE)), count // 2)
    release_start = count - 1 - release_samples
    decay_samples = min(max(1, round(decay * SAMPLE_RATE)), release_start - attack_samples)
    sweep = (end_pitch - pitch) * SAMPLE_RATE / (2.0 * (count - 1))
    noise = 0.0

    for index in range(count):
        destination = start_sample + index
        if loop:
            destination %= len(mix)
        elif destination >= len(mix):
            break

        if index < attack_samples:
            envelope = smoothstep(index / attack_samples)
        elif index < attack_samples + decay_samples:
            envelope = 1.0 - (1.0 - sustain) * smoothstep(
                (index - attack_samples) / decay_samples
            )
        elif index < release_start:
            envelope = sustain
        else:
            envelope = sustain * (1.0 - smoothstep((index - release_start) / release_samples))

        time = index / SAMPLE_RATE
        phase = math.tau * time * (pitch + time * sweep)
        fundamental = math.sin(phase)

        if timbre == "lute":
            sample = fundamental * 0.72 + math.exp(-9.0 * time) * (
                0.19 * math.sin(phase * 2.0) + 0.08 * math.sin(phase * 3.0)
            )
        elif timbre == "bell":
            sample = fundamental * 0.74 + math.exp(-13.0 * time) * (
                0.17 * math.sin(phase * 2.0) + 0.08 * math.sin(phase * 3.01)
            )
        elif timbre == "reed":
            sample = fundamental * 0.84 + 0.11 * math.sin(phase * 3.0)
        elif timbre == "noise":
            noise += 0.17 * (rng.uniform(-1.0, 1.0) - noise)
            sample = noise
        else:
            sample = fundamental * 0.88 + 0.08 * math.sin(phase * 2.0)

        mix[destination] += gain * envelope * sample


def make_effects():
    rng = random.Random(20261212)
    for key, (duration, voices) in EFFECTS.items():
        mix = [0.0] * round(duration * SAMPLE_RATE)
        for start, length, pitch, end_pitch, gain, timbre in voices:
            adsr = (0.012, 0.065, 0.38, length * 0.48)
            add_voice(mix, start, length, pitch, end_pitch, gain, timbre, adsr, rng=rng)
        yield key, mix


def music_note(mix, start, duration, note, gain, timbre):
    pitch = 440.0 * 2.0 ** ((note - 69) / 12.0)
    adsr = (0.018, duration * 0.25, 0.30, duration * 0.42)
    # Notes extending beyond bar six continue at the beginning of the PCM loop.
    add_voice(mix, start, duration, pitch, pitch, gain, timbre, adsr, loop=True)


def make_shop_music():
    mix = [0.0] * (MUSIC_SECONDS * SAMPLE_RATE)
    # Six bars of 3/4 at 90 BPM, with the dominant resolving at the loop.
    chords = (
        (48, 55, 60, 64, 67),  # C
        (45, 52, 57, 60, 64),  # Am
        (41, 53, 57, 60, 65),  # F
        (48, 55, 60, 64, 67),  # C
        (43, 53, 59, 62, 67),  # G7
        (43, 50, 55, 59, 62),  # G
    )
    melody = (72, 69, 65, 67, 71, 74)
    for bar, chord in enumerate(chords):
        bar_start = bar * 2.0
        music_note(mix, bar_start, 1.20, chord[0], 0.33, "lute")
        for step, chord_index in enumerate((1, 2, 3, 4, 3, 2)):
            swing = 0.035 if step % 2 else 0.0
            music_note(
                mix, bar_start + step / 3.0 + swing, 0.65,
                chord[chord_index], 0.22 if step % 2 else 0.26, "lute",
            )
        music_note(mix, bar_start + 0.69, 0.72, melody[bar], 0.13, "bell")
        music_note(mix, bar_start + 1.66, 0.57, chord[3] + 12, 0.10, "lute")
    return mix


def make_dungeon_music():
    mix = [0.0] * (MUSIC_SECONDS * SAMPLE_RATE)
    rng = random.Random(43)
    # Six bars of 4/4 at 120 BPM, with an A-major turnaround into D minor.
    chords = (
        (38, 50, 57, 62, 65),  # Dm
        (34, 46, 53, 58, 62),  # Bb
        (43, 50, 55, 58, 62),  # Gm
        (38, 50, 57, 62, 65),  # Dm
        (41, 48, 53, 57, 60),  # F
        (45, 52, 57, 61, 64),  # A
    )
    for bar, chord in enumerate(chords):
        bar_start = bar * 2.0
        for beat in range(4):
            start = bar_start + beat * 0.5
            music_note(mix, start, 0.39, chord[0], 0.28 if beat % 2 else 0.43, "reed")
            if beat % 2 == 0:
                add_voice(mix, start, 0.22, 94, 45, 0.20, "soft",
                          (0.012, 0.04, 0.22, 0.10), loop=True)
            else:
                add_voice(mix, start, 0.12, 0, 0, 0.13, "noise",
                          (0.012, 0.03, 0.23, 0.06), rng=rng, loop=True)
        for step, chord_index in enumerate((1, 2, 3, 2, 1, 4, 2, 3)):
            music_note(
                mix, bar_start + step * 0.25, 0.36,
                chord[chord_index], 0.24 if step % 2 else 0.18, "lute",
            )
        music_note(mix, bar_start + 1.25, 1.04, chord[4] + 12, 0.13, "reed")
    return mix


def write_wav(path, mix, peak):
    softened = [math.tanh(sample * 1.25) for sample in mix]
    scale = peak * 32767 / max(abs(sample) for sample in softened)
    pcm = struct.pack(f"<{len(softened)}h", *(round(scale * item) for item in softened))
    with wave.open(path, "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(SAMPLE_RATE)
        wav.writeframes(pcm)


def main():
    os.makedirs(AUDIO_DIR, exist_ok=True)
    expected = {}
    for key, mix in make_effects():
        path = os.path.join(AUDIO_DIR, key + ".wav")
        write_wav(path, mix, peak=0.68)
        expected[path] = len(mix)
    for key, make_music in (("bgm_shop", make_shop_music), ("bgm_dungeon", make_dungeon_music)):
        path = os.path.join(AUDIO_DIR, key + ".wav")
        write_wav(path, make_music(), peak=0.57)
        expected[path] = MUSIC_SECONDS * SAMPLE_RATE

    if len(expected) != 20:
        raise RuntimeError(f"Expected 20 WAV files, generated {len(expected)}")
    for path, frames in expected.items():
        if not os.path.isfile(path) or os.path.getsize(path) <= 44:
            raise RuntimeError(f"Missing or empty WAV: {path}")
        with wave.open(path, "rb") as wav:
            if (wav.getnchannels(), wav.getsampwidth(), wav.getframerate()) != (1, 2, SAMPLE_RATE):
                raise RuntimeError(f"Incorrect PCM format: {path}")
            if wav.getnframes() != frames or len(wav.readframes(frames)) != frames * 2:
                raise RuntimeError(f"Incorrect PCM length: {path}")
    print("PASS: 18 SFX and 2 twelve-second BGM WAV files")


if __name__ == "__main__":
    main()
