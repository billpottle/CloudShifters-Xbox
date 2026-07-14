"""Generate compact, seamless painted base textures for the Cadin Blender asset."""

from __future__ import annotations

import math
from pathlib import Path

import numpy as np
from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "game" / "assets" / "art" / "blender" / "textures"
SIZE = 512


def texture(name: str, base: tuple[float, float, float], style: str) -> None:
    rng = np.random.default_rng(sum(ord(character) for character in name))
    yy, xx = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32)
    xx /= float(SIZE)
    yy /= float(SIZE)
    low = (
        np.sin(xx * math.tau * 3.0 + 0.4)
        + np.sin(yy * math.tau * 4.0 + 1.3)
        + np.sin((xx + yy) * math.tau * 2.0)
    ) / 3.0
    grain = rng.normal(0.0, 1.0, (SIZE, SIZE)).astype(np.float32)
    if style == "skin":
        variation = low * 0.025 + grain * 0.010
    elif style == "cloth":
        weave = (np.sin(xx * math.tau * 128.0) + np.sin(yy * math.tau * 128.0)) * 0.012
        variation = low * 0.025 + weave + grain * 0.008
    elif style == "leather":
        pores = np.sin((xx * 31.0 + np.sin(yy * 17.0)) * math.tau) * 0.010
        variation = low * 0.055 + pores + grain * 0.016
    elif style == "hair":
        strands = np.sin((xx * 92.0 + yy * 7.0) * math.tau) * 0.035
        variation = low * 0.025 + strands + grain * 0.008
    else:
        variation = low * 0.020 + grain * 0.006
    rgb = np.clip(
        np.asarray(base, dtype=np.float32)[None, None, :] * (1.0 + variation[:, :, None]),
        0.0,
        1.0,
    )
    output = (rgb * 255.0 + 0.5).astype(np.uint8)
    Image.fromarray(output, mode="RGB").save(OUTPUT / name, optimize=True)


def main() -> None:
    OUTPUT.mkdir(parents=True, exist_ok=True)
    texture("cadin_skin_base.png", (0.57, 0.255, 0.105), "skin")
    texture("cadin_cream_cloth.png", (0.74, 0.70, 0.56), "cloth")
    texture("cadin_navy_cloth.png", (0.025, 0.085, 0.18), "cloth")
    texture("cadin_leather.png", (0.23, 0.075, 0.025), "leather")
    texture("cadin_hair.png", (0.012, 0.018, 0.030), "hair")
    print(f"CADIN_TEXTURES_GENERATED {OUTPUT}")


if __name__ == "__main__":
    main()
