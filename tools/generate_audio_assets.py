#!/usr/bin/env python3
"""Generate original Cloud Shifters replacement music and effects.

The Project Spark catalog is used only to identify cue functions. This script
does not extract, sample, or recreate proprietary audio.
"""

from __future__ import annotations

import argparse
import math
import shutil
import subprocess
import tempfile
import wave
from array import array
from pathlib import Path


SAMPLE_RATE = 32_000
TAU = math.tau


MUSIC = {
    "glade_exploration": {
        "bpm": 96,
        "chords": [(62, 66, 69), (67, 71, 74), (59, 62, 66), (57, 61, 64)],
        "melody": [74, 76, 78, 81, 78, 76, 74, 69, 71, 74, 76, 78, 76, 74, 71, 69],
        "pad": 0.23,
        "pluck": 0.22,
        "drums": 0.08,
        "air": 0.025,
    },
    "school_challenges": {
        "bpm": 112,
        "chords": [(60, 64, 67), (65, 69, 72), (57, 60, 64), (67, 71, 74)],
        "melody": [72, 76, 79, 76, 74, 77, 81, 77, 76, 79, 83, 79, 74, 77, 79, 71],
        "pad": 0.16,
        "pluck": 0.28,
        "drums": 0.12,
        "air": 0.018,
    },
    "glade_attacked": {
        "bpm": 104,
        "chords": [(50, 53, 57), (48, 52, 55), (46, 50, 53), (45, 49, 52)],
        "melody": [62, 65, 69, 65, 60, 64, 67, 64, 58, 62, 65, 62, 57, 61, 64, 61],
        "pad": 0.25,
        "pluck": 0.19,
        "drums": 0.24,
        "air": 0.035,
    },
    "tiberius_territory": {
        "bpm": 72,
        "chords": [(37, 44, 49), (38, 45, 50), (36, 43, 48), (35, 42, 47)],
        "melody": [61, -1, 62, -1, 56, -1, 57, -1, 60, -1, 61, -1, 55, -1, 56, -1],
        "pad": 0.34,
        "pluck": 0.11,
        "drums": 0.08,
        "air": 0.065,
    },
    "boss_showdown": {
        "bpm": 132,
        "chords": [(40, 43, 47), (38, 42, 45), (36, 40, 43), (35, 39, 42)],
        "melody": [64, 67, 71, 67, 62, 66, 69, 66, 60, 64, 67, 64, 59, 63, 66, 63],
        "pad": 0.2,
        "pluck": 0.2,
        "drums": 0.34,
        "air": 0.025,
    },
}


SFX_DURATIONS = {
    "aura_strike": 0.42,
    "enemy_hit": 0.24,
    "player_hurt": 0.42,
    "jump": 0.28,
    "splash": 0.55,
    "pickup": 0.5,
    "quest_complete": 1.25,
    "portal": 1.1,
    "sentry_alert": 0.78,
    "gate_open": 1.2,
    "level_up": 1.5,
    "interact": 0.18,
    "locked": 0.42,
    "melee_swing": 0.32,
    "coin": 0.48,
    "purchase": 0.95,
    "switch": 0.72,
}

ADDITION_SFX = {"melee_swing", "coin", "purchase", "switch", "splash"}


def midi_frequency(note: int) -> float:
    return 440.0 * 2.0 ** ((note - 69) / 12.0)


def smooth_gate(local: float, length: float, attack: float, release: float) -> float:
    return min(1.0, local / max(attack, 1e-5), (length - local) / max(release, 1e-5))


def clamp_sample(value: float) -> int:
    return int(max(-1.0, min(1.0, value)) * 32767)


def write_music(path: Path, config: dict[str, object]) -> None:
    bpm = float(config["bpm"])
    beat_seconds = 60.0 / bpm
    bars = 8
    duration = bars * 4.0 * beat_seconds
    frame_count = int(duration * SAMPLE_RATE)
    chords = config["chords"]
    melody = config["melody"]
    pad_level = float(config["pad"])
    pluck_level = float(config["pluck"])
    drum_level = float(config["drums"])
    air_level = float(config["air"])
    pcm = array("h")
    noise_state = 0xC10D5
    for frame in range(frame_count):
        t = frame / SAMPLE_RATE
        beat = t / beat_seconds
        bar = int(beat // 4)
        beat_in_bar = beat % 4.0
        bar_time = beat_in_bar * beat_seconds
        bar_length = beat_seconds * 4.0
        chord = chords[bar % len(chords)]
        pad_envelope = max(0.0, smooth_gate(bar_time, bar_length, 0.32, 0.5))
        pad_left = 0.0
        pad_right = 0.0
        for index, note in enumerate(chord):
            frequency = midi_frequency(note)
            phase = TAU * frequency * bar_time
            tone = math.sin(phase) + 0.2 * math.sin(phase * 2.0) + 0.08 * math.sin(phase * 0.5)
            if index % 2:
                pad_left += tone * 0.82
                pad_right += tone
            else:
                pad_left += tone
                pad_right += tone * 0.82
        pad_left *= pad_level * pad_envelope / len(chord)
        pad_right *= pad_level * pad_envelope / len(chord)

        half_beat = beat * 2.0
        step = int(half_beat)
        step_local = (half_beat - step) * beat_seconds * 0.5
        arp_note = chord[step % len(chord)] + 12
        arp_frequency = midi_frequency(arp_note)
        arp_envelope = math.exp(-step_local * 7.5)
        arp_phase = TAU * arp_frequency * step_local
        arp = (math.sin(arp_phase) + 0.32 * math.sin(arp_phase * 2.01)) * arp_envelope * pluck_level

        melody_step = int(beat * 2.0)
        melody_note = melody[melody_step % len(melody)]
        melody_local = ((beat * 2.0) % 1.0) * beat_seconds * 0.5
        lead = 0.0
        if melody_note >= 0:
            lead_frequency = midi_frequency(melody_note)
            lead_envelope = max(0.0, smooth_gate(melody_local, beat_seconds * 0.5, 0.018, 0.1))
            lead_phase = TAU * lead_frequency * melody_local
            lead = (math.sin(lead_phase) + 0.22 * math.sin(lead_phase * 3.0)) * lead_envelope * 0.13

        beat_local = (beat % 1.0) * beat_seconds
        beat_index = int(beat)
        kick_envelope = math.exp(-beat_local * 13.0)
        kick_frequency = 52.0 + 55.0 * math.exp(-beat_local * 20.0)
        kick = math.sin(TAU * kick_frequency * beat_local) * kick_envelope * drum_level
        noise_state = (1664525 * noise_state + 1013904223) & 0xFFFFFFFF
        noise = (((noise_state >> 8) & 0xFFFF) / 32767.5) - 1.0
        snare = 0.0
        if beat_index % 4 in (1, 3):
            snare = noise * math.exp(-beat_local * 18.0) * drum_level * 0.45
        shimmer = noise * air_level * (0.45 + 0.55 * math.sin(TAU * 0.07 * t) ** 2)

        loop_edge = min(1.0, t / 0.08, (duration - t) / 0.08)
        left = (pad_left + arp * 0.88 + lead + kick + snare + shimmer) * loop_edge
        right = (pad_right + arp + lead * 0.9 + kick + snare * 0.82 - shimmer * 0.65) * loop_edge
        pcm.append(clamp_sample(left * 0.82))
        pcm.append(clamp_sample(right * 0.82))
    write_wave(path, pcm, channels=2)


def write_sfx(path: Path, cue: str, duration: float) -> None:
    frame_count = int(duration * SAMPLE_RATE)
    pcm = array("h")
    noise_state = 0x51F15EED
    for frame in range(frame_count):
        t = frame / SAMPLE_RATE
        progress = t / duration
        noise_state = (1103515245 * noise_state + 12345) & 0x7FFFFFFF
        noise = ((noise_state & 0xFFFF) / 32767.5) - 1.0
        value = sfx_value(cue, t, duration, progress, noise)
        fade = min(1.0, t / 0.006, (duration - t) / 0.025)
        sample = clamp_sample(value * fade * 0.82)
        pcm.extend((sample, sample))
    write_wave(path, pcm, channels=2)


def write_level_up_fanfare(path: Path) -> None:
    """Write a short, non-looping orchestral celebration for the level-up screen."""
    duration = 4.8
    frame_count = int(duration * SAMPLE_RATE)
    pcm = array("h")
    chords = ((60, 64, 67), (65, 69, 72), (67, 71, 74), (72, 76, 79))
    melody = (72, 76, 79, 84, 81, 84, 88, 91)
    noise_state = 0x1E7E1
    for frame in range(frame_count):
        t = frame / SAMPLE_RATE
        progress = t / duration
        chord_index = min(3, int(progress * 4.0))
        chord_local = (progress * 4.0) % 1.0
        chord = chords[chord_index]
        swell = math.sin(math.pi * min(1.0, chord_local * 1.18)) ** 0.7
        brass_left = 0.0
        brass_right = 0.0
        for index, note in enumerate(chord):
            frequency = midi_frequency(note)
            phase = TAU * frequency * t
            tone = math.sin(phase) + 0.24 * math.sin(phase * 2.0) + 0.08 * math.sin(phase * 3.0)
            brass_left += tone * (1.0 if index != 1 else 0.76)
            brass_right += tone * (1.0 if index != 0 else 0.76)
        brass_left *= 0.16 * swell / len(chord)
        brass_right *= 0.16 * swell / len(chord)

        melody_step = min(len(melody) - 1, int(progress * len(melody)))
        melody_local = (progress * len(melody)) % 1.0
        lead_frequency = midi_frequency(melody[melody_step])
        lead_envelope = max(0.0, smooth_gate(melody_local, 1.0, 0.035, 0.24))
        lead = (
            math.sin(TAU * lead_frequency * t)
            + 0.18 * math.sin(TAU * lead_frequency * 2.0 * t)
        ) * lead_envelope * 0.22

        beat = t / 0.4
        beat_local = (beat % 1.0) * 0.4
        kick = math.sin(TAU * (78.0 - 30.0 * min(1.0, beat_local * 4.0)) * beat_local)
        kick *= math.exp(-beat_local * 13.0) * (0.13 if int(beat) % 2 == 0 else 0.07)
        noise_state = (1664525 * noise_state + 1013904223) & 0xFFFFFFFF
        noise = (((noise_state >> 8) & 0xFFFF) / 32767.5) - 1.0
        cymbal = noise * math.exp(-t * 1.8) * 0.09
        if t > 3.55:
            cymbal += noise * math.exp(-(t - 3.55) * 2.4) * 0.12

        edge = min(1.0, t / 0.025, (duration - t) / 0.3)
        finale = 1.0 + 0.18 * smoothstep(0.72, 1.0, progress)
        left = (brass_left + lead * 0.94 + kick + cymbal) * edge * finale
        right = (brass_right + lead + kick + cymbal * 0.82) * edge * finale
        pcm.append(clamp_sample(left * 0.9))
        pcm.append(clamp_sample(right * 0.9))
    write_wave(path, pcm, channels=2)


def smoothstep(edge0: float, edge1: float, value: float) -> float:
    normalized = max(0.0, min(1.0, (value - edge0) / max(1e-6, edge1 - edge0)))
    return normalized * normalized * (3.0 - 2.0 * normalized)


def sfx_value(cue: str, t: float, duration: float, progress: float, noise: float) -> float:
    if cue == "aura_strike":
        frequency = 900.0 * (1.0 - progress) + 105.0
        return math.sin(TAU * frequency * t) * math.exp(-t * 5.0) + noise * 0.28 * math.exp(-t * 8.0)
    if cue == "enemy_hit":
        return math.sin(TAU * (92.0 - 35.0 * progress) * t) * math.exp(-t * 15.0) + noise * 0.42 * math.exp(-t * 19.0)
    if cue == "player_hurt":
        return math.sin(TAU * (240.0 - 150.0 * progress) * t) * math.exp(-t * 5.5) + noise * 0.12 * math.exp(-t * 9.0)
    if cue == "jump":
        frequency = 180.0 + 620.0 * progress
        return math.sin(TAU * frequency * t) * math.sin(math.pi * progress) * 0.65
    if cue == "splash":
        water_noise = noise * math.exp(-t * 5.8) * 0.52
        bubble_frequency = 210.0 - 118.0 * progress
        bubble = math.sin(TAU * bubble_frequency * t) * math.sin(math.pi * progress) * 0.3
        droplets = math.sin(TAU * (720.0 + 180.0 * progress) * t) * math.exp(-t * 11.0) * 0.12
        return water_noise + bubble + droplets
    if cue == "pickup":
        step = min(2, int(progress * 3.0))
        local = (progress * 3.0) % 1.0
        frequency = midi_frequency((72, 76, 79)[step])
        return (math.sin(TAU * frequency * t) + 0.3 * math.sin(TAU * frequency * 2.0 * t)) * math.exp(-local * 3.0) * 0.65
    if cue == "quest_complete":
        step = min(3, int(progress * 4.0))
        frequency = midi_frequency((60, 64, 67, 72)[step])
        local = (progress * 4.0) % 1.0
        return (math.sin(TAU * frequency * t) + 0.25 * math.sin(TAU * frequency * 2.0 * t)) * math.exp(-local * 2.2) * 0.6
    if cue == "portal":
        frequency = 75.0 + 620.0 * progress * progress
        return math.sin(TAU * frequency * t) * math.sin(math.pi * progress) * 0.55 + noise * math.sin(math.pi * progress) * 0.18
    if cue == "sentry_alert":
        pulse = 1.0 if int(t * 8.0) % 2 == 0 else 0.32
        return (math.sin(TAU * 740.0 * t) + 0.4 * math.sin(TAU * 1110.0 * t)) * pulse * math.sin(math.pi * progress) * 0.48
    if cue == "gate_open":
        rumble = math.sin(TAU * (58.0 - 18.0 * progress) * t) * 0.5 + noise * 0.22
        return rumble * math.sin(math.pi * progress)
    if cue == "level_up":
        step = min(4, int(progress * 5.0))
        frequency = midi_frequency((60, 64, 67, 72, 76)[step])
        local = (progress * 5.0) % 1.0
        return (math.sin(TAU * frequency * t) + 0.2 * math.sin(TAU * frequency * 2.0 * t)) * math.exp(-local * 1.8) * 0.6
    if cue == "interact":
        return (math.sin(TAU * 620.0 * t) + 0.35 * math.sin(TAU * 930.0 * t)) * math.exp(-t * 20.0) * 0.55
    if cue == "locked":
        pulse = math.exp(-((t - 0.08) / 0.035) ** 2) + math.exp(-((t - 0.24) / 0.04) ** 2)
        return (math.sin(TAU * 105.0 * t) + noise * 0.35) * pulse * 0.62
    if cue == "melee_swing":
        frequency = 540.0 - 390.0 * progress
        return (
            noise * 0.32 + math.sin(TAU * frequency * t) * 0.42
        ) * math.sin(math.pi * progress) * math.exp(-t * 3.2)
    if cue == "coin":
        step = min(2, int(progress * 3.0))
        frequency = midi_frequency((79, 83, 88)[step])
        local = (progress * 3.0) % 1.0
        return (
            math.sin(TAU * frequency * t) + 0.42 * math.sin(TAU * frequency * 2.02 * t)
        ) * math.exp(-local * 4.0) * 0.52
    if cue == "purchase":
        step = min(3, int(progress * 4.0))
        frequency = midi_frequency((64, 67, 72, 76)[step])
        local = (progress * 4.0) % 1.0
        return (
            math.sin(TAU * frequency * t) + 0.22 * math.sin(TAU * frequency * 1.5 * t)
        ) * math.exp(-local * 2.4) * 0.58
    if cue == "switch":
        thunk = math.sin(TAU * (82.0 - 28.0 * progress) * t) * math.exp(-t * 7.0)
        chime = math.sin(TAU * 660.0 * t) * math.exp(-max(0.0, t - 0.18) * 5.5)
        return thunk * 0.62 + chime * (0.22 if t > 0.18 else 0.0)
    return 0.0


def write_wave(path: Path, pcm: array, channels: int) -> None:
    with wave.open(str(path), "wb") as output:
        output.setnchannels(channels)
        output.setsampwidth(2)
        output.setframerate(SAMPLE_RATE)
        output.writeframes(pcm.tobytes())


def encode_ogg(source: Path, destination: Path, quality: int) -> None:
    subprocess.run(
        [
            "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
            "-i", str(source), "-c:a", "libvorbis", "-q:a", str(quality),
            str(destination),
        ],
        check=True,
    )


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", type=Path, default=Path("game/assets/audio"))
    parser.add_argument(
        "--additions-only",
        action="store_true",
        help="Generate only the newer gameplay cues without rewriting existing assets.",
    )
    args = parser.parse_args()
    if shutil.which("ffmpeg") is None:
        raise SystemExit("ffmpeg is required to encode the generated OGG assets")
    music_dir = args.output / "music"
    sfx_dir = args.output / "sfx"
    music_dir.mkdir(parents=True, exist_ok=True)
    sfx_dir.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="cloud-shifters-audio-") as temporary:
        temp_dir = Path(temporary)
        if not args.additions_only:
            for cue, config in MUSIC.items():
                wav_path = temp_dir / f"{cue}.wav"
                write_music(wav_path, config)
                encode_ogg(wav_path, music_dir / f"{cue}.ogg", quality=4)
        fanfare_wav = temp_dir / "level_up_fanfare.wav"
        write_level_up_fanfare(fanfare_wav)
        encode_ogg(fanfare_wav, music_dir / "level_up_fanfare.ogg", quality=5)
        sfx_to_generate = (
            {cue: SFX_DURATIONS[cue] for cue in ADDITION_SFX}
            if args.additions_only
            else SFX_DURATIONS
        )
        for cue, duration in sfx_to_generate.items():
            wav_path = temp_dir / f"{cue}.wav"
            write_sfx(wav_path, cue, duration)
            encode_ogg(wav_path, sfx_dir / f"{cue}.ogg", quality=5)
    print(
        f"Generated level-up fanfare and {len(sfx_to_generate)} effects in {args.output}"
        if args.additions_only
        else f"Generated {len(MUSIC)} music loops, a fanfare, and {len(SFX_DURATIONS)} effects in {args.output}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
