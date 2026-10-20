# Combat d'aventure en 3D : orbite de 20° autour de Y, même matrices que le jeu.
# Le sol reste dans le plan z = 0. Les sprites se penchent vers la caméra.
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

# 20° au-dessus de l'horizon. 90° = vue de dessus, le temps que le livre s'ouvre.
PITCH = 20.0
FOV = 50.0
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(os.path.dirname(__file__), "out")
W, H = 960, 540


def mul(a, b):
    out = [0.0] * 16
    for col in range(4):
        for row in range(4):
            s = 0.0
            for k in range(4):
                s += a[k * 4 + row] * b[col * 4 + k]
            out[col * 4 + row] = s
    return out


def lookat(eye, at, up, cross_forward_up=True):
    f = np.array(at, dtype=np.float64) - np.array(eye, dtype=np.float64)
    f /= np.linalg.norm(f)
    u = np.array(up, dtype=np.float64)
    u /= np.linalg.norm(u)
    if cross_forward_up:
        r = np.cross(f, u)
    else:
        r = np.cross(u, f)
    r /= np.linalg.norm(r)
    u = np.cross(r, f)
    eye = np.array(eye, dtype=np.float64)
    m = [0.0] * 16
    m[0], m[4], m[8], m[12] = r[0], r[1], r[2], -float(np.dot(r, eye))
    m[1], m[5], m[9], m[13] = u[0], u[1], u[2], -float(np.dot(u, eye))
    m[2], m[6], m[10], m[14] = -f[0], -f[1], -f[2], float(np.dot(f, eye))
    m[15] = 1.0
    return m


def perspective(fov, aspect, near, far):
    f = 1.0 / math.tan(math.radians(fov) * 0.5)
    m = [0.0] * 16
    m[0] = f / aspect
    m[5] = f
    m[10] = (far + near) / (near - far)
    m[11] = -1.0
    m[14] = (2.0 * far * near) / (near - far)
    return m


def camera(cadre, elev, up_mode="sky"):
    # elev : degrés au-dessus de l'horizontale. 90 regarde le sol, 20 laisse voir l'horizon.
    cx = cadre["x"] + cadre["w"] * 0.5
    cy = cadre["y"] + cadre["h"] * 0.5
    dist = (cadre["h"] * 0.5) / math.tan(math.radians(FOV) * 0.5)
    sp = math.sin(math.radians(elev))
    cp = math.cos(math.radians(elev))
    eye = (cx, cy + cp * dist, -sp * dist)
    if up_mode == "sky":
        up = (0.0, -sp, -cp)
    elif up_mode == "ground":
        up = (0.0, sp, cp)
    else:
        up = (0.0, 1.0, 0.0)
    vue = lookat(eye, (cx, cy, 0.0), up, False)
    proj = perspective(FOV, cadre["w"] / cadre["h"], 1.0, 32000.0)
    return mul(proj, vue), dist


def project(m, x, y, z):
    cx = x * m[0] + y * m[4] + z * m[8] + m[12]
    cy = x * m[1] + y * m[5] + z * m[9] + m[13]
    cw = x * m[3] + y * m[7] + z * m[11] + m[15]
    if abs(cw) < 1e-8:
        cw = 1e-8
    return cx / cw * 0.5 + 0.5, 0.5 - cy / cw * 0.5


def relever(ax, ay, locaux, tilt):
    # tilt 0 : à plat. 90 : debout, la tête vers la caméra (z négatif).
    sa = math.sin(math.radians(tilt))
    ca = math.cos(math.radians(tilt))
    out = []
    for lx, ly in locaux:
        out.append((ax + lx, ay + ca * ly, sa * ly))
    return out


def normale(yaw, tilt):
    sa = math.sin(math.radians(tilt))
    ca = math.cos(math.radians(tilt))
    cs = math.cos(math.radians(yaw))
    hz = cs * sa
    hy = ca
    return (0.0, hz, -hy)


def soleil(elev, yaw):
    ang = 90.0 if elev > 0 else 270.0
    sx = math.cos(math.radians(ang))
    sy = math.sin(math.radians(ang))
    lz = -0.2 - 0.8 * max(0.0, elev)
    jour = max(0.0, min(1.0, (elev + 0.08) / 1.08))
    cs = math.cos(math.radians(yaw))
    sn = math.sin(math.radians(yaw))
    rx = sx * cs + lz * sn
    ry = sy
    rz = -sx * sn + lz * cs
    mag = math.sqrt(rx * rx + ry * ry + rz * rz) or 1.0
    return (rx / mag, ry / mag, rz / mag, jour)


def teinte(n, elev, yaw):
    L = soleil(elev, yaw)
    nd = max(0.0, n[0] * L[0] + n[1] * L[1] + n[2] * L[2])
    jour = L[3]
    amb = 0.16 + (0.38 - 0.16) * jour
    dif = (0.08 + (0.85 - 0.08) * jour) * nd
    k = max(0.0, min(1.0, amb + dif))
    if jour > 0.45:
        t = (jour - 0.45) / 0.55
        sr, sg, sb = 255, 170 + (236 - 170) * t, 110 + (210 - 110) * t
    else:
        t = jour / 0.45
        sr, sg, sb = 90 + (255 - 90) * t, 110 + (170 - 110) * t, 160 + (110 - 160) * t
    return (int(sr * k), int(sg * k), int(sb * k), 255)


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


def paint_quad(draw, pts, color):
    if len(pts) != 4:
        return 0
    if not all(math.isfinite(p[0]) and math.isfinite(p[1]) for p in pts):
        return 0
    # Hors écran : on ignore, le polygone ne couvre rien de visible.
    if max(p[0] for p in pts) < 0 or min(p[0] for p in pts) > W:
        return 0
    if max(p[1] for p in pts) < 0 or min(p[1] for p in pts) > H:
        return 0
    draw.polygon(pts, fill=color)
    return 1


def screen_quad(m, coins, w, h):
    pts = []
    for x, y, z in coins:
        fx, fy = project(m, x, y, z)
        pts.append((fx * w, fy * h))
    return pts


def main():
    os.makedirs(OUT, exist_ok=True)
    fails = []

    def check(cond, msg):
        if not cond:
            fails.append(msg)
            print("ECHEC", msg)
        else:
            print("ok", msg)

    cadre = {"x": -416.0, "y": -510.0, "w": 1366.0, "h": 768.0}
    cx = cadre["x"] + cadre["w"] * 0.5
    cy = cadre["y"] + cadre["h"] * 0.5
    m0, dist = camera(cadre, 90.0, "ground")
    for wx, wy, ex, ey in (
        (cadre["x"], cadre["y"], 0.0, 0.0),
        (cadre["x"] + cadre["w"], cadre["y"] + cadre["h"], 1.0, 1.0),
        (cadre["x"] + cadre["w"], cadre["y"], 1.0, 0.0),
    ):
        fx, fy = project(m0, wx, wy, 0.0)
        check(abs(fx - ex) < 0.02 and abs(fy - ey) < 0.02, "vue de dessus, coin (%.3f, %.3f)" % (fx, fy))

    droite = project(m0, cx + 100, cy, 0)
    gauche = project(m0, cx - 100, cy, 0)
    bas = project(m0, cx, cy + 100, 0)
    haut = project(m0, cx, cy - 100, 0)
    check(droite[0] > gauche[0], "+X à droite")
    check(bas[1] > haut[1], "+Y en bas")

    m, _ = camera(cadre, PITCH, "ground")
    def largeur_y(y0):
        a = project(m, cx, y0, 0)
        b = project(m, cx + 32, y0, 0)
        return abs(b[0] - a[0]) * W

    loin = largeur_y(cadre["y"] + 32)
    pres = largeur_y(cadre["y"] + cadre["h"] - 64)
    check(pres > loin * 1.4, "le premier plan est plus grand que le fond (%.1f / %.1f px)" % (pres, loin))
    # L'horizon est le point très loin, à hauteur de caméra, vers le haut de la carte.
    sp = math.sin(math.radians(PITCH))
    cp = math.cos(math.radians(PITCH))
    eye_y = cy + cp * dist
    eye_z = -sp * dist
    hx, hy = project(m, cx, eye_y - 100000.0, eye_z)
    check(0.0 < hy < 0.22, "l'horizon est dans le haut de l'écran (%.3f)" % hy)

    # Sol : damier dans une marge, teinté par le soleil de midi.
    img = Image.new("RGBA", (W, H), (18, 24, 36, 255))
    draw = ImageDraw.Draw(img)
    sol = teinte((0, 0, -1), 1.0, 0.0)
    tw = th = 32
    l = cadre["x"] - cadre["w"] * 1.3
    t = cadre["y"] - cadre["h"] * 2.6
    r = cadre["x"] + cadre["w"] * 2.3
    b = cy + dist * cp - 30
    n = 0
    for ty in range(int(math.floor(t / th)) - 1, int(math.ceil(b / th)) + 1):
        for tx in range(int(math.floor(l / tw)) - 1, int(math.ceil(r / tw)) + 1):
            x = tx * tw
            y = ty * th
            coins = [(x, y, 0), (x + tw, y, 0), (x + tw, y + th, 0), (x, y + th, 0)]
            col = sol if (tx + ty) % 2 == 0 else (
                min(255, sol[0] + 18), min(255, sol[1] + 12), min(255, sol[2] + 6), 255
            )
            n += paint_quad(draw, screen_quad(m, coins, W, H), col)
    check(n > 400, "le sol pose des tuiles (%d)" % n)
    buf = np.asarray(img)
    sky = np.all(buf[:, :, :3] == (18, 24, 36), axis=2)
    cover = 1.0 - float(sky.mean())
    bas_sol = 1.0 - float(sky[int(H * 0.35):].mean())
    check(bas_sol > 0.9, "le sol couvre le bas de l'écran (%.1f%%)" % (bas_sol * 100))
    fracs = [(0.21, 0.25), (0.21, 0.50), (0.21, 0.75), (0.79, 0.25), (0.79, 0.50), (0.79, 0.75)]
    couleurs = [(220, 80, 70, 255), (230, 160, 60, 255), (80, 170, 220, 255), (160, 90, 200, 255), (90, 190, 120, 255), (230, 210, 90, 255)]
    for (fx, fy), col in zip(fracs, couleurs):
        wx = cadre["x"] + fx * cadre["w"]
        wy = cadre["y"] + fy * cadre["h"]
        # Origine au centre, 36×64, penché de 20° pour faire face à la caméra.
        locaux = [(-18, -32), (18, -32), (18, 32), (-18, 32)]
        coins = relever(wx, wy, locaux, 90.0 - PITCH)
        pts = screen_quad(m, coins, W, H)
        draw.polygon(pts, fill=col)
        pied = project(m, wx, wy, 0)
        tete = project(m, coins[0][0], (coins[0][1] + coins[1][1]) * 0.5, (coins[0][2] + coins[1][2]) * 0.5)
        sx, sy = pied[0] * W, pied[1] * H
        draw.ellipse((sx - 4, sy - 3, sx + 4, sy + 3), fill=(255, 255, 255, 255))
        check(0 < sx < W and 0 < sy < H, "créature dans l'écran (%.0f, %.0f)" % (sx, sy))
        check(tete[1] < pied[1] - 0.01, "la tête est au-dessus du pied")

    # Arbre à 32°, pied au pivot.
    pivx = cadre["x"] + cadre["w"] * 0.50
    pivy = cadre["y"] + cadre["h"] * 0.62
    arbre = relever(pivx, pivy, [(-20, -100), (20, -100), (20, 0), (-20, 0)], 32)
    draw.polygon(screen_quad(m, arbre, W, H), fill=(40, 130, 60, 255))
    pied_a = project(m, pivx, pivy, 0)
    # Le bas du quad (local y = 0) reste le pivot.
    bas_g = arbre[3]
    check(abs(bas_g[0] - (pivx - 20)) < 0.01 and abs(bas_g[1] - pivy) < 0.01 and abs(bas_g[2]) < 0.01, "le pied de l'arbre reste au sol")
    tete_a = project(m, arbre[0][0], arbre[0][1], arbre[0][2])
    check(tete_a[1] < pied_a[1] - 0.02, "la cime reste au-dessus")

    midi = teinte((0, 0, -1), 1.0, 0.0)
    nuit = teinte((0, 0, -1), -1.0, 0.0)
    check(sum(midi[:3]) > sum(nuit[:3]) * 2, "midi plus clair que la nuit %s / %s" % (midi[:3], nuit[:3]))

    # Le haut de l'image est le ciel, le bas reste le sol.
    buf2 = np.asarray(img)
    sky2 = np.all(buf2[:, :, :3] == (18, 24, 36), axis=2)
    bande = float(sky2[: int(H * 0.08)].mean())
    check(bande > 0.55, "une bande de ciel au-dessus de l'horizon (%.0f%%)" % (bande * 100))

    draw.text((16, 12), "horizon a 20 deg — sol, creatures, arbre", fill=(240, 230, 200, 255))
    path = os.path.join(OUT, "horizon_3d.png")
    img.save(path)
    print("couverture %.1f%%  bas %.1f%%  dist %.0f  image %s" % (cover * 100, bas_sol * 100, dist, path))
    if fails:
        print("%d echec(s)" % len(fails))
        return 1
    print("tout passe")
    return 0


if __name__ == "__main__":
    sys.exit(main())
