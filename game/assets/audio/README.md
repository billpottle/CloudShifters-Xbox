# Original replacement audio

This directory contains original music and sound effects generated specifically
for the open Cloud Shifters remake. The recovered Project Spark catalog and the
preserved playthrough were used only to identify cue roles and broad moods. No
Microsoft or Project Spark audio was extracted, sampled, or redistributed.

Music states:

- `glade_exploration`: bright fantasy exploration.
- `school_challenges`: playful challenge-campus loop.
- `glade_attacked`: tense village-defense loop.
- `tiberius_territory`: dark alien-palace ambience.
- `boss_showdown`: faster combat escalation.
- `level_up_fanfare`: non-looping ascension music for the level-up screen.

The `sfx` directory covers regular and Aura attacks, impacts, player damage,
jumping, coins, purchases, switches, pickups, quest completion, portals, sentry
alerts, gates, leveling, interaction, locked objects, and river/lake splashes. All assets are stereo
OGG Vorbis at 32 kHz.

Regenerate the complete library with:

```sh
python3 tools/generate_audio_assets.py
```

Use `--additions-only` to regenerate only the fanfare and newer combat/economy/water
effects without rewriting the existing soundtrack.
