#!/usr/bin/env python3
"""
Bake 2D normal-mapped directional lighting INTO watercolor sprites.

Why bake instead of a runtime canvas_item shader?
  The game draws every actor on one shared CanvasItem, Y-sorted together with
  lots of untextured colored polygons (pedestals, bushes, particles). A shader
  bound at node level would wrongly shade those pure-color draws, and splitting
  layers would break occlusion. Baking keeps the per-pixel normal lighting while
  staying a plain texture: zero runtime cost, zero layering changes.

Height source:
  * auto   - blurred alpha distance-field dome (all sprites): the "A" baseline.
  * authored - hand-placed semantic volume blobs (head / ears / body / tail /
               face for heroes; cloud lobes / horns / face for the Boss): the
               "B" upgrade for the hero and Boss, giving a much stronger relief.

Usage:
  python3 tools/gen_lit_sprites.py                    # bake every sprite
  python3 tools/gen_lit_sprites.py --only spr_hero_fox
  python3 tools/gen_lit_sprites.py --light-x -0.28 --light-y -0.90 --ambient 0.60
"""
import argparse
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SRC_DIR = ROOT / "assets" / "art"
OUT_DIR = SRC_DIR / "lit"

# Normalized semantic volume blobs: (cx, cy, rx, ry, height_peak).
# Coordinates are fractions of sprite width/height (origin top-left).
HERO_BLOBS = [
    (0.50, 0.27, 0.30, 0.23, 1.00),   # head dome
    (0.27, 0.09, 0.11, 0.11, 0.72),   # left ear
    (0.73, 0.09, 0.11, 0.11, 0.72),   # right ear
    (0.50, 0.44, 0.22, 0.11, 1.14),   # muzzle / cheeks (most forward)
    (0.50, 0.70, 0.25, 0.20, 0.66),   # body
    (0.84, 0.66, 0.14, 0.17, 0.70),   # tail
]
BOSS_BLOBS = [
    (0.50, 0.56, 0.42, 0.31, 0.92),   # main cloud body
    (0.19, 0.62, 0.18, 0.22, 0.72),   # left cloud lobe
    (0.81, 0.62, 0.18, 0.22, 0.72),   # right cloud lobe
    (0.30, 0.18, 0.08, 0.14, 1.06),   # left horn
    (0.70, 0.18, 0.08, 0.14, 1.06),   # right horn
    (0.50, 0.61, 0.24, 0.18, 1.10),   # face
]


def _is_hero(name: str) -> bool:
    return name.startswith("spr_hero_")


def _is_boss(name: str) -> bool:
    return name.startswith("spr_boss_cloud")


def auto_height(img: Image.Image, blur: int) -> np.ndarray:
    rgba = np.asarray(img, dtype=np.float32)
    alpha = rgba[..., 3] / 255.0
    lum = (0.299 * rgba[..., 0] + 0.587 * rgba[..., 1] + 0.114 * rgba[..., 2]) / 255.0
    a_img = Image.fromarray((alpha * 255).astype(np.uint8), mode="L")
    dome = np.asarray(a_img.filter(ImageFilter.GaussianBlur(radius=blur)), dtype=np.float32) / 255.0
    h = dome * 0.84 + dome * lum * 0.16
    h[alpha < 0.04] = 0.0
    return np.clip(h, 0.0, 1.0)


def authored_height(img: Image.Image, blobs: list, blur: int) -> np.ndarray:
    """Hand-placed semantic volumes, softened, then masked by the alpha dome."""
    w, h_px = img.size
    rgba = np.asarray(img, dtype=np.float32)
    alpha = rgba[..., 3] / 255.0
    lum = (0.299 * rgba[..., 0] + 0.587 * rgba[..., 1] + 0.114 * rgba[..., 2]) / 255.0
    yy, xx = np.mgrid[0:h_px, 0:w]
    u = xx / max(w - 1, 1)
    v = yy / max(h_px - 1, 1)

    field = np.zeros((h_px, w), dtype=np.float32)
    for cx, cy, rx, ry, peak in blobs:
        d2 = ((u - cx) / rx) ** 2 + ((v - cy) / ry) ** 2
        blob = peak * np.exp(-1.9 * d2)
        field = np.maximum(field, blob)

    # Smooth the union of blobs so normals are rounded, not faceted.
    field_img = Image.fromarray(np.clip(field * 255, 0, 255).astype(np.uint8), mode="L")
    field = np.asarray(field_img.filter(ImageFilter.GaussianBlur(radius=blur)), dtype=np.float32) / 255.0

    # Alpha dome guarantees the volume dies off at the transparent silhouette.
    a_img = Image.fromarray((alpha * 255).astype(np.uint8), mode="L")
    dome = np.asarray(a_img.filter(ImageFilter.GaussianBlur(radius=max(2, blur // 2))), dtype=np.float32) / 255.0
    height = field * (0.35 + 0.65 * dome) + dome * lum * 0.10
    height[alpha < 0.04] = 0.0
    return np.clip(height, 0.0, 1.0)


def normal_map(height: np.ndarray, alpha8: np.ndarray, strength: float) -> np.ndarray:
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
    return rgb.astype(np.float32) / 255.0 * 2.0 - 1.0  # back to [-1,1]


def bake(img: Image.Image, normal: np.ndarray, light: np.ndarray, ambient: float, strength: float) -> Image.Image:
    rgba = np.asarray(img, dtype=np.float32)
    rgb = rgba[..., :3] / 255.0
    alpha = rgba[..., 3]

    n = normal.copy()
    n[..., 0] *= strength
    n[..., 1] *= strength
    n = n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-6)
    diff = np.maximum(np.sum(n * light, axis=-1), 0.0)
    shade = ambient + (1.0 - ambient) * diff

    out_rgb = np.clip(rgb * shade[..., None], 0, 1)
    out = np.dstack([out_rgb * 255.0, alpha]).astype(np.uint8)
    return Image.fromarray(out, mode="RGBA")


def process(path: Path, args) -> None:
    img = Image.open(path).convert("RGBA")
    name = path.stem
    alpha8 = np.asarray(img, dtype=np.uint8)[..., 3]

    if _is_hero(name):
        height = authored_height(img, HERO_BLOBS, args.blur)
        strength = args.authored_strength
        kind = "authored-hero"
    elif _is_boss(name):
        height = authored_height(img, BOSS_BLOBS, args.blur)
        strength = args.authored_strength
        kind = "authored-boss"
    else:
        height = auto_height(img, args.blur)
        strength = args.auto_strength
        kind = "auto"

    normal = normal_map(height, alpha8, strength)

    ldir = np.array([args.light_x, args.light_y], dtype=np.float32)
    ldir = ldir / np.maximum(np.linalg.norm(ldir), 1e-6)
    light = np.array([ldir[0], ldir[1], 0.85], dtype=np.float32)
    light = light / np.linalg.norm(light)

    lit = bake(img, normal, light, args.ambient, args.light_strength)
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    out = OUT_DIR / (name + "_lit.png")
    lit.save(out)
    print(f"  [{kind:13}] {path.name} -> lit/{out.name}")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--blur", type=int, default=6, help="height smoothing radius")
    ap.add_argument("--auto-strength", type=float, default=4.0, help="normal bump strength for auto sprites")
    ap.add_argument("--authored-strength", type=float, default=6.0, help="normal bump strength for authored hero/boss")
    ap.add_argument("--light-x", type=float, default=-0.28, help="light direction X (mostly top-down to survive flips)")
    ap.add_argument("--light-y", type=float, default=-0.90, help="light direction Y")
    ap.add_argument("--ambient", type=float, default=0.62, help="ambient floor so watercolor stays bright")
    ap.add_argument("--light-strength", type=float, default=1.15, help="shader-equivalent normal strength at bake time")
    ap.add_argument("--only", type=str, default="", help="only process files containing this substring")
    args = ap.parse_args()

    files = sorted(SRC_DIR.glob("spr_*.png"))
    if args.only:
        files = [f for f in files if args.only in f.name]
    if not files:
        print("No sprites found.", file=sys.stderr)
        return 1
    print(f"Baking {len(files)} sprite(s) -> assets/art/lit/")
    for f in files:
        process(f, args)
    print("Done.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
