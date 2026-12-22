#!/usr/bin/env python3
"""
Generate 2D normal maps for the watercolor sprites in《灵兽奇境》.

Godot's CanvasTexture expects normals in X+ / Y+ / Z+ (DirectX-style; green points down).
We have no authored height maps, so we synthesize a smooth "relief" height per sprite:
  1. Alpha mask -> blurred interior field (round, dome-like volume)
  2. Mild luminance modulation so painted highlights read as slightly raised
  3. Sobel gradients -> normal vector -> encoded RGB, alpha preserved from source

Usage:
  python3 tools/gen_normal_maps.py                       # all spr_*.png
  python3 tools/gen_normal_maps.py --strength 5 --blur 9
  python3 tools/gen_normal_maps.py --only spr_hero_fox   # one sprite
"""
import argparse
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SRC_DIR = ROOT / "assets" / "art"
OUT_DIR = SRC_DIR / "normals"


def height_from_sprite(img: Image.Image, blur: int) -> np.ndarray:
    rgba = np.asarray(img, dtype=np.float32)
    alpha = rgba[..., 3] / 255.0
    lum = (0.299 * rgba[..., 0] + 0.587 * rgba[..., 1] + 0.114 * rgba[..., 2]) / 255.0
    # Blurred alpha approximates a distance field: raised center, falling toward edges.
    alpha_img = Image.fromarray((alpha * 255).astype(np.uint8), mode="L")
    dome = np.asarray(alpha_img.filter(ImageFilter.GaussianBlur(radius=blur)), dtype=np.float32) / 255.0
    height = dome * 0.82 + dome * lum * 0.18
    height[alpha < 0.04] = 0.0
    return np.clip(height, 0.0, 1.0)


def normals_from_height(height: np.ndarray, strength: float, alpha8: np.ndarray) -> np.ndarray:
    gy, gx = np.gradient(height)
    nx = -gx * strength
    ny = gy * strength  # Godot Y+ points down; image gy is already top->bottom
    nz = np.ones_like(height)
    inv = 1.0 / np.maximum(np.sqrt(nx * nx + ny * ny + nz * nz), 1e-6)
    nx, ny, nz = nx * inv, ny * inv, nz * inv
    rgb = np.stack([
        (nx * 0.5 + 0.5) * 255.0,
        (ny * 0.5 + 0.5) * 255.0,
        (nz * 0.5 + 0.5) * 255.0,
    ], axis=-1)
    rgb = np.clip(rgb, 0, 255).astype(np.uint8)
    rgb[alpha8 < 8] = (128, 128, 255)
    return np.dstack([rgb, alpha8]).astype(np.uint8)


def process(path: Path, strength: float, blur: int) -> None:
    img = Image.open(path).convert("RGBA")
    alpha8 = np.asarray(img, dtype=np.uint8)[..., 3]
    height = height_from_sprite(img, blur)
    normal = normals_from_height(height, strength, alpha8)
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    out = OUT_DIR / (path.stem + "_normal.png")
    Image.fromarray(normal, mode="RGBA").save(out)
    print(f"  {path.name} -> normals/{out.name}")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--strength", type=float, default=4.0, help="normal bump strength")
    ap.add_argument("--blur", type=int, default=7, help="distance-field blur radius")
    ap.add_argument("--only", type=str, default="", help="only process files containing this substring")
    args = ap.parse_args()

    files = sorted(SRC_DIR.glob("spr_*.png"))
    if args.only:
        files = [f for f in files if args.only in f.name]
    if not files:
        print("No sprites found.", file=sys.stderr)
        return 1
    print(f"Generating {len(files)} normal map(s): strength={args.strength}, blur={args.blur}")
    for f in files:
        process(f, args.strength, args.blur)
    print("Done.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
