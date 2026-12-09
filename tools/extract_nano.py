#!/usr/bin/env python3
"""Extract transparent 2D sprites from Nano Banana generated sheets into main/assets/art
and regenerate game.atlas, lua_modules/art_sizes.lua, and captures/art_sheet.png."""

import os
import math
from collections import deque
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
ART = os.path.join(ROOT, "main", "assets", "art")
ATLAS = os.path.join(ROOT, "main", "assets", "game.atlas")
SIZES_LUA = os.path.join(ROOT, "lua_modules", "art_sizes.lua")
SHEET_OUT = os.path.join(ROOT, "captures", "art_sheet.png")
BRAIN = r"C:\Users\User\.gemini\antigravity\brain\23a60206-3b5b-462e-9fb8-272e43706b4c"

SRC = {
    "island": os.path.join(BRAIN, "island_main_1796573313026.jpg"),
    "units": os.path.join(BRAIN, "units_sheet_1796573281922.jpg"),
    "blocks": os.path.join(BRAIN, "blocks_sheet_1796573230604.jpg"),
    "proj": os.path.join(BRAIN, "proj_sheet_1796573231491.jpg"),
    "fx": os.path.join(BRAIN, "fx_portal_sheet_1796573232397.jpg"),
}


def flood_remove_bg(im: Image.Image, tol=36, soft=16, bg_color=None) -> Image.Image:
    """Remove exterior background via BFS flood-fill from borders so white interiors stay intact."""
    rgba = im.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()

    if bg_color is None:
        # Sample border corners
        samples = [px[0, 0][:3], px[w - 1, 0][:3], px[0, h - 1][:3], px[w - 1, h - 1][:3]]
        bg_color = tuple(sum(s[i] for s in samples) // 4 for i in range(3))

    br, bg_g, bb = bg_color

    def dist(x, y):
        r, g, b, _ = px[x, y]
        return math.sqrt((r - br) ** 2 + (g - bg_g) ** 2 + (b - bb) ** 2)

    visited = bytearray(w * h)
    bg_mask = bytearray(w * h)
    q = deque()

    for x in range(w):
        for y in (0, h - 1):
            idx = y * w + x
            if not visited[idx] and dist(x, y) <= tol:
                visited[idx] = 1
                bg_mask[idx] = 1
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            idx = y * w + x
            if not visited[idx] and dist(x, y) <= tol:
                visited[idx] = 1
                bg_mask[idx] = 1
                q.append((x, y))

    while q:
        cx, cy = q.popleft()
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < w and 0 <= ny < h:
                idx = ny * w + nx
                if not visited[idx]:
                    visited[idx] = 1
                    if dist(nx, ny) <= tol:
                        bg_mask[idx] = 1
                        q.append((nx, ny))

    # Clear background and softly feather/decontaminate 1-2px edge ring
    for y in range(h):
        for x in range(w):
            idx = y * w + x
            if bg_mask[idx]:
                px[x, y] = (0, 0, 0, 0)
            else:
                # Check if adjacent to bg
                near_bg = False
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                    if 0 <= nx < w and 0 <= ny < h and bg_mask[ny * w + nx]:
                        near_bg = True
                        break
                if near_bg:
                    d = dist(x, y)
                    if d < tol + soft:
                        a = max(0.0, min(1.0, (d - tol * 0.6) / (soft + tol * 0.4)))
                        r, g, b, oa = px[x, y]
                        if a > 0.05:
                            # Decontaminate background color spill
                            nr = int(max(0, min(255, (r - br * (1 - a)) / a)))
                            ng = int(max(0, min(255, (g - bg_g * (1 - a)) / a)))
                            nb = int(max(0, min(255, (b - bb * (1 - a)) / a)))
                            px[x, y] = (nr, ng, nb, int(oa * a))
                        else:
                            px[x, y] = (0, 0, 0, 0)
    return rgba


def glow_remove_bg(im: Image.Image, tol=22, ramp=135) -> Image.Image:
    """Extract glowing golden oval portal cleanly from flat blue background without blue fringe."""
    rgba = im.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    samples = [px[2, 2][:3], px[w - 3, 2][:3], px[2, h - 3][:3], px[w - 3, h - 3][:3]]
    br, bg_g, bb = tuple(sum(s[i] for s in samples) // 4 for i in range(3))

    for y in range(h):
        for x in range(w):
            r, g, b, _ = px[x, y]
            # Warmth + brightness above the flat blue backdrop
            warm = max(0.0, r - br) + max(0.0, g - bg_g) * 0.75
            if warm <= tol:
                px[x, y] = (0, 0, 0, 0)
            else:
                a = max(0.0, min(1.0, (warm - tol) / ramp))
                nr = int(max(0, min(255, (r - br * (1 - a)) / max(0.12, a))))
                ng = int(max(0, min(255, (g - bg_g * (1 - a)) / max(0.12, a))))
                nb = int(max(0, min(255, ng * 0.58)))
                px[x, y] = (nr, ng, nb, int(255 * a))
    return rgba


def trim_alpha(im: Image.Image, pad=2) -> Image.Image:
    bbox = im.getbbox()
    if not bbox:
        return im
    x0 = max(0, bbox[0] - pad)
    y0 = max(0, bbox[1] - pad)
    x1 = min(im.width, bbox[2] + pad)
    y1 = min(im.height, bbox[3] + pad)
    return im.crop((x0, y0, x1, y1))


def fit_box(im: Image.Image, target_w: int, target_h: int, pad=2) -> Image.Image:
    """Resize preserving aspect ratio and center inside (target_w, target_h)."""
    im = trim_alpha(im, pad=1)
    avail_w = max(1, target_w - pad * 2)
    avail_h = max(1, target_h - pad * 2)
    scale = min(avail_w / im.width, avail_h / im.height)
    nw = max(1, int(round(im.width * scale)))
    nh = max(1, int(round(im.height * scale)))
    resized = im.resize((nw, nh), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    canvas.paste(resized, ((target_w - nw) // 2, (target_h - nh) // 2), resized)
    return canvas


def stretch_box(im: Image.Image, target_w: int, target_h: int) -> Image.Image:
    im = trim_alpha(im, pad=0)
    return im.resize((target_w, target_h), Image.Resampling.LANCZOS)


def grid_cells(im: Image.Image, cols: int, rows: int, margin_frac=0.0):
    cw = im.width / cols
    ch = im.height / rows
    out = []
    for r in range(rows):
        for c in range(cols):
            x0 = int(c * cw + cw * margin_frac)
            y0 = int(r * ch + ch * margin_frac)
            x1 = int((c + 1) * cw - cw * margin_frac)
            y1 = int((r + 1) * ch - ch * margin_frac)
            out.append(im.crop((x0, y0, x1, y1)))
    return out


def blue_to_red(im: Image.Image) -> Image.Image:
    """Recolor blue fighter body pixels into vivid crimson red for enemy units."""
    out = im.copy()
    px = out.load()
    w, h = out.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 10 and b > r + 24 and b > g + 6:
                # Shift blue-cyan tones to warm red-crimson while preserving shading luminance
                nr = min(255, int(b * 0.96 + 14))
                ng = min(255, int(g * 0.42 + r * 0.15))
                nb = min(255, int(r * 0.65 + 12))
                px[x, y] = (nr, ng, nb, a)
    return out


def tint_image(im: Image.Image, mul_rgb) -> Image.Image:
    out = im.copy()
    px = out.load()
    w, h = out.size
    mr, mg, mb = mul_rgb
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 0:
                px[x, y] = (
                    min(255, int(r * mr)),
                    min(255, int(g * mg)),
                    min(255, int(b * mb)),
                    a,
                )
    return out


def make_rubble(im: Image.Image, w: int, h: int) -> Image.Image:
    """Build chunky rubble debris sprite from 4 cropped chunks of a source block."""
    canvas = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    sw, sh = im.size
    pieces = [
        (im.crop((4, 4, sw // 2 - 2, sh // 2 - 2)), (4, 18), 18),
        (im.crop((sw // 2 + 2, 4, sw - 4, sh // 2 - 2)), (24, 8), -22),
        (im.crop((sw // 3, sh // 2 + 2, sw - 6, sh - 4)), (22, 22), 14),
        (im.crop((4, sh // 2 + 4, sw // 3, sh - 4)), (8, 5), -10),
    ]
    for piece, pos, rot in pieces:
        p = piece.resize((16, 13), Image.Resampling.LANCZOS).rotate(rot, expand=True, resample=Image.Resampling.BICUBIC)
        canvas.paste(p, pos, p)
    return canvas


def save(name: str, im: Image.Image):
    import io, time
    dest = os.path.join(ART, f"{name}.png")
    buf = io.BytesIO()
    im.save(buf, "PNG", optimize=True)
    data = buf.getvalue()
    for attempt in range(5):
        try:
            with open(dest, "wb") as f:
                f.write(data)
            return
        except OSError:
            if attempt == 4:
                tmp = dest + ".tmp"
                with open(tmp, "wb") as f:
                    f.write(data)
                os.replace(tmp, dest)
                return
            time.sleep(0.1)


def main():
    os.makedirs(ART, exist_ok=True)

    # 1. Floating island
    isl = flood_remove_bg(Image.open(SRC["island"]), tol=32, soft=18)
    isl_trimmed = trim_alpha(isl, pad=2)
    save("island_main", fit_box(isl_trimmed, 520, 420, pad=4))

    # 2. 8 Units -> unit_blue_<role>, unit_red_<role>, portrait_<role>
    unit_roles = ["bombardier", "triplet", "driller", "sniper", "pyro", "barrel", "tank", "engineer"]
    units_im = Image.open(SRC["units"])
    for role, cell in zip(unit_roles, grid_cells(units_im, 4, 2, margin_frac=0.01)):
        clean = flood_remove_bg(cell, tol=36, soft=16)
        blue_u = fit_box(clean, 108, 108, pad=3)
        red_u = blue_to_red(blue_u)
        save(f"unit_blue_{role}", blue_u)
        save(f"unit_red_{role}", red_u)
        save(f"portrait_{role}", blue_u.resize((96, 96), Image.Resampling.LANCZOS))

    # 3. Blocks & rooms
    blocks_im = Image.open(SRC["blocks"])
    bcells = grid_cells(blocks_im, 4, 2, margin_frac=0.01)
    navy_0 = stretch_box(flood_remove_bg(bcells[0], tol=38, soft=14), 52, 44)
    wood_0 = stretch_box(flood_remove_bg(bcells[1], tol=38, soft=14), 52, 44)
    steel_0 = stretch_box(flood_remove_bg(bcells[2], tol=38, soft=14), 52, 44)
    barrel_0 = fit_box(flood_remove_bg(bcells[3], tol=38, soft=14), 64, 80, pad=2)
    navy_1 = stretch_box(flood_remove_bg(bcells[4], tol=38, soft=14), 52, 44)
    wood_1 = stretch_box(flood_remove_bg(bcells[5], tol=38, soft=14), 52, 44)
    room_win = stretch_box(flood_remove_bg(bcells[6], tol=38, soft=14), 168, 128)
    door_im = fit_box(flood_remove_bg(bcells[7], tol=38, soft=14), 112, 144, pad=2)

    # Player blue tower blocks (dark navy-slate), Enemy red castle (warm wood-terracotta)
    save("brick_blue_0", navy_0)
    save("brick_blue_1", navy_1)
    save("brick_blue_2", make_rubble(navy_0, 50, 42))

    red_0 = tint_image(wood_0, (1.06, 0.78, 0.65))
    red_1 = tint_image(wood_1, (1.06, 0.78, 0.65))
    save("brick_red_0", red_0)
    save("brick_red_1", red_1)
    save("brick_red_2", make_rubble(red_0, 50, 42))

    save("brick_wood_0", wood_0)
    save("brick_wood_1", wood_1)
    save("brick_wood_2", make_rubble(wood_0, 50, 42))

    stone_0 = tint_image(navy_0, (1.35, 1.25, 1.15))
    stone_1 = tint_image(navy_1, (1.35, 1.25, 1.15))
    save("brick_stone_0", stone_0)
    save("brick_stone_1", stone_1)
    save("brick_stone_2", make_rubble(stone_0, 50, 42))

    # Transfer dark cracks from navy_1 onto steel_0 for cracked steel
    steel_1 = steel_0.copy()
    npx = navy_1.load()
    spx = steel_1.load()
    for yy in range(4, steel_1.height - 4):
        for xx in range(4, steel_1.width - 4):
            r, g, b, a = npx[xx, yy]
            if a > 128 and r < 26 and g < 34 and b < 46:
                spx[xx, yy] = (24, 28, 36, 255)
    save("brick_steel_0", steel_0)
    save("brick_steel_1", steel_1)
    save("brick_steel_2", make_rubble(steel_0, 50, 42))

    save("barrel_0", barrel_0)
    save("barrel_1", tint_image(barrel_0, (0.85, 0.75, 0.75)))
    save("room_open", room_win)
    save("door", door_im)

    # Timber beam & post derived cleanly from hand-inked wood block
    beam = wood_0.crop((2, 10, 50, 26)).resize((200, 26), Image.Resampling.LANCZOS)
    save("beam_wood_0", beam)
    save("post_wood", wood_0.rotate(90, expand=True).crop((10, 2, 26, 50)).resize((28, 180), Image.Resampling.LANCZOS))

    # 4. Projectiles
    proj_names = [
        ("proj_bomb", (64, 64)),
        ("proj_pellet", (32, 32)),
        ("proj_drill", (88, 44)),
        ("proj_laser", (76, 28)),
        ("proj_molotov", (52, 70)),
        ("proj_barrel", (64, 64)),
        ("proj_orb", (62, 62)),
        ("proj_hammer", (60, 60)),
    ]
    proj_im = Image.open(SRC["proj"])
    for (pname, psize), cell in zip(proj_names, grid_cells(proj_im, 4, 2, margin_frac=0.01)):
        clean = flood_remove_bg(cell, tol=36, soft=16)
        save(pname, fit_box(clean, psize[0], psize[1], pad=2))

    # 5. Portal, multipliers, VFX, clouds & distant islands
    fx_im = Image.open(SRC["fx"])
    fx_cells = grid_cells(fx_im, 4, 2, margin_frac=0.01)
    # Gate portal (glowing oval)
    portal_gold = trim_alpha(glow_remove_bg(fx_cells[0], tol=24, ramp=120), pad=4)
    portal_gold = fit_box(portal_gold, 130, 200, pad=4)
    save("gate_x2", portal_gold)
    save("gate_x3", tint_image(portal_gold, (1.05, 0.95, 0.8)))
    save("gate_fire", tint_image(portal_gold, (1.1, 0.65, 0.35)))
    save("gate_giant", tint_image(portal_gold, (0.85, 0.55, 1.25)))
    save("gate_pierce", tint_image(portal_gold, (0.82, 0.90, 1.05)))
    save("gate_speed", tint_image(portal_gold, (0.55, 1.15, 0.65)))

    # x2, x3, burst, smoke, dust, cloud, bg_island
    save("balloon_x2", fit_box(flood_remove_bg(fx_cells[1], tol=40, soft=18), 96, 96, pad=4))
    save("balloon_x3", fit_box(flood_remove_bg(fx_cells[2], tol=40, soft=18), 96, 96, pad=4))
    save("fx_burst", fit_box(flood_remove_bg(fx_cells[3], tol=44, soft=18), 148, 148, pad=4))
    save("fx_smoke", fit_box(flood_remove_bg(fx_cells[4], tol=42, soft=16), 80, 80, pad=3))
    save("fx_dust", fit_box(flood_remove_bg(fx_cells[5], tol=42, soft=16), 80, 72, pad=3))
    save("fx_cloud", fit_box(flood_remove_bg(fx_cells[6], tol=38, soft=22), 300, 140, pad=4))
    save("bg_island", fit_box(flood_remove_bg(fx_cells[7], tol=36, soft=20), 260, 150, pad=4))

    # 6. Rebuild game.atlas, art_sizes.lua, and captures/art_sheet.png from all PNGs in main/assets/art
    files = sorted(f for f in os.listdir(ART) if f.endswith(".png"))
    atlas_lines = []
    size_lines = ["-- generated by tools/extract_nano.py + gen_sprites.js", "return {"]
    loaded = []
    for fname in files:
        name = fname[:-4]
        im = Image.open(os.path.join(ART, fname))
        w, h = im.size
        atlas_lines.append("images {")
        atlas_lines.append(f'  image: "/main/assets/art/{fname}"')
        atlas_lines.append("  sprite_trim_mode: SPRITE_TRIM_MODE_OFF")
        atlas_lines.append("}")
        size_lines.append(f'\t["{name}"] = {{ {w}, {h} }},')
        loaded.append((name, im))
    atlas_lines.append("margin: 2")
    atlas_lines.append("extrude_borders: 2")
    with open(ATLAS, "w", encoding="utf-8") as f:
        f.write("\n".join(atlas_lines) + "\n")
    size_lines.append("}")
    with open(SIZES_LUA, "w", encoding="utf-8") as f:
        f.write("\n".join(size_lines) + "\n")

    # Contact sheet
    SW, pad = 1600, 14
    x, y, row_h, max_y = pad, pad, 0, 0
    placed = []
    for name, im in loaded:
        k = min(1.0, (SW - pad * 2) / im.width, 220 / im.height)
        w, h = max(1, round(im.width * k)), max(1, round(im.height * k))
        if x + w + pad > SW:
            x = pad
            y += row_h + pad
            row_h = 0
        placed.append((im.resize((w, h), Image.Resampling.LANCZOS), x, y, w, h))
        x += w + pad
        row_h = max(row_h, h)
        max_y = max(max_y, y + h)
    sheet = Image.new("RGBA", (SW, max_y + pad), (32, 38, 54, 255))
    draw = ImageDraw.Draw(sheet)
    for yy in range(0, sheet.height, 24):
        for xx in range(0, SW, 24):
            if ((xx // 24) + (yy // 24)) % 2 == 0:
                draw.rectangle((xx, yy, xx + 23, yy + 23), fill=(38, 46, 66, 255))
    for sim, px0, py0, _, _ in placed:
        sheet.paste(sim, (px0, py0), sim)
    sheet.save(SHEET_OUT, "PNG", optimize=True)
    print(f"Extracted Nano Banana sprites: {len(files)} total sprites in {ART}")


if __name__ == "__main__":
    main()
