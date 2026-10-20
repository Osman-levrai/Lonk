# Ancienne projection en trapèze. Le combat d'aventure actuel est dans test_horizon_3d.py.
# Le sol du calque de tuiles, une animation et les créatures doivent tomber au même endroit.
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

ZFAR = 1.12
HORIZON = 0.04
OBLIQUE = 1.55
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(os.path.dirname(__file__), "out")
W, H = 960, 540


def frac(wx, wy, cadre, u):
    fx0 = (wx - cadre["x"]) / cadre["w"]
    fy0 = (wy - cadre["y"]) / cadre["h"]
    if u < 0.001:
        return fx0, fy0
    cx = cadre["x"] + cadre["w"] * 0.5
    t = ((cadre["y"] + cadre["h"]) - wy) / cadre["h"]
    den = (1 - t) + t * ZFAR
    if abs(den) < 0.0001:
        den = 0.0001
    s = 1.0 / den
    r = 1.0 / ZFAR
    fy1 = ((1 - t) + t * HORIZON * r) / ((1 - t) + t * r)
    fx1 = 0.5 + (wx - cx) / cadre["w"] * s
    return fx0 + (fx1 - fx0) * u, fy0 + (fy1 - fy0) * u


def ecran(wx, wy, cadre, u, w, h):
    fx, fy = frac(wx, wy, cadre, u)
    return fx * w, fy * h


def popup_proj(lx, ly, ang, pince=1.0):
    cs = math.cos(math.radians(ang))
    sn = math.sin(math.radians(ang))
    ys = ly * cs
    zs = -ly * sn
    return lx * pince, ys - zs * OBLIQUE


def _triangle(gx, gy, p, i0, i1, i2):
    v0, v1, v2 = p[i0], p[i1], p[i2]
    den = (v1[1] - v2[1]) * (v0[0] - v2[0]) + (v2[0] - v1[0]) * (v0[1] - v2[1])
    if abs(den) < 1e-8:
        return None
    a = ((v1[1] - v2[1]) * (gx - v2[0]) + (v2[0] - v1[0]) * (gy - v2[1])) / den
    b = ((v2[1] - v0[1]) * (gx - v2[0]) + (v0[0] - v2[0]) * (gy - v2[1])) / den
    c = 1 - a - b
    inside = (a >= -0.001) & (b >= -0.001) & (c >= -0.001)
    return inside, a, b, c


def paint_quad(buf, pts, sample):
    # Coins TL, TR, BR, BL. UV (0,0), (1,0), (1,1), (0,1).
    p = np.asarray(pts, dtype=np.float64)
    if p.shape != (4, 2) or not np.isfinite(p).all():
        return 0
    minx = max(0, int(np.floor(p[:, 0].min())))
    maxx = min(buf.shape[1] - 1, int(np.ceil(p[:, 0].max())))
    miny = max(0, int(np.floor(p[:, 1].min())))
    maxy = min(buf.shape[0] - 1, int(np.ceil(p[:, 1].max())))
    if maxx < minx or maxy < miny:
        return 0
    xs = np.arange(minx, maxx + 1)
    ys = np.arange(miny, maxy + 1)
    gx, gy = np.meshgrid(xs, ys)
    tri_a = _triangle(gx, gy, p, 0, 1, 2)
    tri_b = _triangle(gx, gy, p, 0, 2, 3)
    if tri_a is None and tri_b is None:
        return 0
    uv = np.zeros(gx.shape + (2,), dtype=np.float64)
    inside = np.zeros(gx.shape, dtype=bool)
    if tri_a is not None:
        ia, aa, ba, ca = tri_a
        # a*(0,0) + b*(1,0) + c*(1,1)
        uv[..., 0] = np.where(ia, ba + ca, uv[..., 0])
        uv[..., 1] = np.where(ia, ca, uv[..., 1])
        inside |= ia
    if tri_b is not None:
        ib, ab, bb, cb = tri_b
        seul = ib & ~inside
        # a*(0,0) + b*(1,1) + c*(0,1)
        uv[..., 0] = np.where(seul, bb, uv[..., 0])
        uv[..., 1] = np.where(seul, bb + cb, uv[..., 1])
        inside |= ib
    if not inside.any():
        return 0
    cols = sample(np.clip(uv[..., 0], 0, 1), np.clip(uv[..., 1], 0, 1))
    buf[miny:maxy + 1, minx:maxx + 1][inside] = cols[inside]
    return int(inside.sum())


def quad_screen(coins, cadre, u, w, h):
    return [ecran(px, py, cadre, u, w, h) for px, py in coins]


def load_floor():
    path = os.path.join(ROOT, "rooms", "test", "test.tmj")
    with open(path, "r", encoding="utf-8") as f:
        doc = json.load(f)
    layer = None
    for calque in doc["layers"]:
        if "tuile" in calque.get("name", "").lower() and "chunks" in calque:
            layer = calque
            break
    if layer is None:
        raise SystemExit("calque de tuiles introuvable")
    cells = {}
    for chunk in layer["chunks"]:
        data = chunk["data"]
        cw, ch = chunk["width"], chunk["height"]
        ox, oy = chunk["x"], chunk["y"]
        for i, gid in enumerate(data):
            gid &= 0x1FFFFFFF
            if gid == 0:
                continue
            tx = ox + (i % cw)
            ty = oy + (i // cw)
            cells[(tx, ty)] = gid
    sheet = Image.open(os.path.join(ROOT, "sprites", "tm_futaie arterielle", "a7d71e88-9af3-4ddf-b034-9ff09e01f7b1.png")).convert("RGBA")
    return cells, np.asarray(sheet)


def tile_sample(sheet, gid):
    local = (gid & 0x1FFFFFFF) - 1
    if local < 0 or local >= 25:
        return None

    def sample(uu, vv):
        col = local % 5
        row = local // 5
        x = (col + uu) * 32
        y = (row + vv) * 32
        xi = np.clip(x.astype(np.int32), 0, sheet.shape[1] - 1)
        yi = np.clip(y.astype(np.int32), 0, sheet.shape[0] - 1)
        return sheet[yi, xi]

    return sample


def render(cells, sheet, cadre, u, titre):
    buf = np.zeros((H, W, 4), dtype=np.uint8)
    buf[:, :] = (7, 11, 22, 255)
    tw = th = 32
    # Marge autour du cadre : les tuiles du bord remplissent les côtés du trapèze.
    l = cadre["x"] - cadre["w"] * 0.55
    t = cadre["y"] - cadre["h"] * 0.35
    r = cadre["x"] + cadre["w"] * 1.55
    b = cadre["y"] + cadre["h"] * 1.15
    x0, y0 = int(math.floor(l / tw)) - 1, int(math.floor(t / th)) - 1
    x1, y1 = int(math.ceil(r / tw)) + 1, int(math.ceil(b / th)) + 1
    poses = 0
    for ty in range(y0, y1 + 1):
        for tx in range(x0, x1 + 1):
            gid = cells.get((tx, ty), 0)
            if gid == 0:
                continue
            sample = tile_sample(sheet, gid)
            if sample is None:
                continue
            coins = [
                (tx * tw, ty * th),
                ((tx + 1) * tw, ty * th),
                ((tx + 1) * tw, (ty + 1) * th),
                (tx * tw, (ty + 1) * th),
            ]
            poses += paint_quad(buf, quad_screen(coins, cadre, u, W, H), sample) > 0
    return buf, poses


def checker_cells(x0, y0, x1, y1):
    # Deux gids du sol (18 et 22) en damier, pour voir la perspective sans trou.
    cells = {}
    for ty in range(y0, y1):
        for tx in range(x0, x1):
            cells[(tx, ty)] = 18 if (tx + ty) % 2 == 0 else 22
    return cells


def draw_marker(img, x, y, color, rad=4):
    d = ImageDraw.Draw(img)
    d.ellipse((x - rad, y - rad, x + rad, y + rad), fill=color)


def main():
    os.makedirs(OUT, exist_ok=True)
    fails = []

    def check(cond, msg):
        if not cond:
            fails.append(msg)
            print("ECHEC", msg)
        else:
            print("ok", msg)

    # Même borne que aventure_vue_dans_room : la vue reste sur le sol peint.
    cadre = {"x": -416.0, "y": -510.0, "w": 1366.0, "h": 768.0}
    # Livre fermé : les coins du cadre restent les coins de l'écran.
    for wx, wy, ex, ey in ((cadre["x"], cadre["y"], 0, 0), (cadre["x"] + cadre["w"], cadre["y"] + cadre["h"], 1, 1)):
        fx, fy = frac(wx, wy, cadre, 0)
        check(abs(fx - ex) < 1e-6 and abs(fy - ey) < 1e-6, "livre fermé, coin")

    cells, sheet = load_floor()
    # Grille pleine, même projection, pour juger le dessin sans les trous de la carte.
    pleine = checker_cells(-80, -80, 80, 80)
    scene, n_pleine = render(pleine, sheet, cadre, 1, "plein")
    check(n_pleine > 400, "le sol plein pose des tuiles (%d)" % n_pleine)
    sky = np.all(scene[:, :, :3] == (7, 11, 22), axis=2)
    cover = 1.0 - sky.mean()
    check(cover > 0.90, "le sol couvre l'écran (%.1f %%)" % (cover * 100))
    # Le haut est plus étroit : une ligne à 12 % de la hauteur a moins de sol sur les bords qu'une ligne à 90 %.
    def largeur(y):
        row = ~sky[y]
        if not row.any():
            return 0
        xs = np.nonzero(row)[0]
        return int(xs[-1] - xs[0])

    # Une case du haut du cadre est plus étroite qu'une case du bas. Les tuiles autour bouchent les bords.
    def largeur_case(wy):
        a = ecran(cadre["x"] + cadre["w"] * 0.5, wy, cadre, 1, W, H)
        b = ecran(cadre["x"] + cadre["w"] * 0.5 + 32, wy, cadre, 1, W, H)
        return abs(b[0] - a[0])

    haut = largeur_case(cadre["y"] + 16)
    bas = largeur_case(cadre["y"] + cadre["h"] - 16)
    check(bas > haut * 1.08 and bas < haut * 1.25, "une tuile du fond est plus étroite (%.1f / %.1f)" % (haut, bas))

    # Créatures sur les cases du 1vs1. Le pied est le point projeté.
    fracs = [(0.21, 0.25), (0.21, 0.50), (0.21, 0.75), (0.79, 0.25), (0.79, 0.50), (0.79, 0.75)]
    couleurs = [(220, 80, 70, 255), (230, 160, 60, 255), (80, 170, 220, 255), (160, 90, 200, 255), (90, 190, 120, 255), (230, 210, 90, 255)]
    img = Image.fromarray(scene, "RGBA")
    draw = ImageDraw.Draw(img)
    for (fx, fy), col in zip(fracs, couleurs):
        wx = cadre["x"] + fx * cadre["w"]
        wy = cadre["y"] + fy * cadre["h"]
        sx, sy = ecran(wx, wy, cadre, 1, W, H)
        cote = ecran(wx + 1, wy, cadre, 1, W, H)
        sc = abs(cote[0] - sx)
        if sc < 0.05:
            sc = 1
        bw, bh = 28 * sc, 46 * sc
        box = [sx - bw * 0.5, sy - bh, sx + bw * 0.5, sy]
        draw.rectangle(box, fill=col)
        draw_marker(img, sx, sy, (255, 255, 255, 255), 3)
        check(0 < sx < W and 0 < sy < H, "créature dans l'écran (%.0f, %.0f)" % (sx, sy))
        # Le marqueur du quadrillage est le pied.
        check(abs(box[2] - sx) > 4, "le sprite a une largeur")
        check(box[1] < sy - 8, "le sprite se dresse au-dessus du pied")

    # Arbre : le pied ne bouge pas, la cime monte.
    piv = (cadre["x"] + cadre["w"] * 0.50, cadre["y"] + cadre["h"] * 0.62)
    glisse = popup_proj(0, 0, 32)
    sommet = popup_proj(0, -90, 32)
    check(abs(glisse[0]) < 1e-6 and abs(glisse[1]) < 1e-6, "pied d'arbre fixe")
    pied = ecran(piv[0], piv[1], cadre, 1, W, H)
    tete = ecran(piv[0] + sommet[0], piv[1] + sommet[1], cadre, 1, W, H)
    check(tete[1] < pied[1] - 12, "cime au-dessus du pied")
    draw.polygon([
        (pied[0] - 16, pied[1]),
        (tete[0] - 22, tete[1]),
        (tete[0] + 22, tete[1]),
        (pied[0] + 16, pied[1]),
    ], fill=(40, 120, 55, 255))
    draw_marker(img, pied[0], pied[1], (255, 255, 255, 255), 3)

    # Animation : deux images d'une feuille. On dessine l'image en cours, puis on la relit à l'écran.
    anim = np.zeros((32, 64, 4), dtype=np.uint8)
    anim[:, 0:32] = (200, 40, 40, 255)
    anim[:, 32:64] = (40, 180, 70, 255)
    gx = int((cadre["x"] + cadre["w"] * 0.5) // 32)
    gy = int((cadre["y"] + cadre["h"] * 0.72) // 32)
    coins = [(gx * 32, gy * 32), ((gx + 1) * 32, gy * 32), ((gx + 1) * 32, (gy + 1) * 32), (gx * 32, (gy + 1) * 32)]
    pts = quad_screen(coins, cadre, 1, W, H)
    cx = int(sum(p[0] for p in pts) / 4)
    cy = int(sum(p[1] for p in pts) / 4)
    check(0 <= cx < W and 0 <= cy < H, "l'animation reste dans le cadre")
    for frame, attendu in ((0, (200, 40, 40)), (1, (40, 180, 70))):
        def sample_anim(uu, vv, _frame=frame):
            x = np.clip((_frame * 32 + uu * 31).astype(np.int32), 0, 63)
            y = np.clip((vv * 31).astype(np.int32), 0, 31)
            return anim[y, x]
        toile = np.zeros_like(scene)
        paint_quad(toile, pts, sample_anim)
        if 0 <= cy < H and 0 <= cx < W:
            vu = tuple(int(v) for v in toile[cy, cx][:3])
        else:
            vu = (0, 0, 0)
        check(vu == attendu, "image %d dessinée en place %s" % (frame, vu))

    draw.text((16, 12), "sol, creatures, arbre — livre ouvert", fill=(240, 230, 200, 255))
    plein_path = os.path.join(OUT, "horizon_plein.png")
    img.save(plein_path)

    # La vraie carte, autour du joueur.
    reel, n_reel = render(cells, sheet, cadre, 1, "carte")
    sky_r = np.all(reel[:, :, :3] == (7, 11, 22), axis=2)
    cover_r = 1.0 - sky_r.mean()
    Image.fromarray(reel, "RGBA").save(os.path.join(OUT, "horizon_carte.png"))
    check(n_reel > 200, "la carte pose le calque de tuiles (%d)" % n_reel)
    check(cover_r > 0.80, "la carte cadrée sur le sol peint (%.1f %%)" % (cover_r * 100))
    print("couverture formule %.1f%%  carte %.1f%%  tuiles carte %d" % (cover * 100, cover_r * 100, n_reel))
    print("images", plein_path)
    if fails:
        print("%d echec(s)" % len(fails))
        return 1
    print("tout passe")
    return 0


if __name__ == "__main__":
    sys.exit(main())
