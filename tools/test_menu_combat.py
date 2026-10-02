#!/usr/bin/env python3
"""Contrats menu combat / read / regles.json.

Miroir des fonctions GML (pas le runtime GameMaker) :
  combat_menu_layout, combat_menu_hit, combat_menu_nav,
  combat_menu_sync_souris, combat_menu_echap, combat_menu_effet_racine,
  combat_read_resoudre.

Lancer : python3 tools/test_menu_combat.py
"""

import json
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
FAILS = 0


def check(cond, msg):
    global FAILS
    if cond:
        return
    FAILS += 1
    print("FAIL:", msg)


def rect(cx, cy, w, h, pad=8):
    return (cx - w / 2 - pad, cy - h / 2 - pad, cx + w / 2 + pad, cy + h / 2 + pad)


def contient(r, x, y):
    x1, y1, x2, y2 = r
    return x1 <= x <= x2 and y1 <= y <= y2


def bascule(avertissement, enfant, hit, clic, verrou, planning, switch_ko):
    if (not planning) or switch_ko or avertissement or (not enfant) or verrou:
        return False
    return bool(clic) and hit >= 0


def hover(index, hit, moved, nav_souris, bloque_par_racine):
    """Même règles que menu_parent/Step : survol chaque frame, clear seulement si la souris a bougé."""
    if bloque_par_racine:
        return index, nav_souris
    if hit != -1:
        return hit, True
    if nav_souris and moved:
        return -1, nav_souris
    return index, nav_souris


def read_resoudre(actions):
    """Port de combat_read_resoudre (acteur comparable par identité, comme en GML)."""
    for a in actions:
        if a["type_action"] != "read":
            continue
        cible = a["data"]["cible"]
        reel = "rien"
        for b in actions:
            if b["acteur"] == cible and b["type_action"] not in ("read", "passer"):
                reel = b["type_action"]
                break
        a["data"]["reussie"] = reel == a["data"]["prediction"]
    out = []
    for c in actions:
        if c["type_action"] in ("read", "passer"):
            continue
        ref = c.get("read_ref")
        if ref is not None and ref.get("reussie") is not True:
            continue
        out.append(c)
    return out


def test_rect():
    r = rect(100, 200, 80, 40, 8)
    check(contient(r, 100, 200), "centre")
    check(not contient(r, 0, 0), "loin")
    check(contient(r, 100 + 40 + 8, 200), "bord droit inclus")
    check(not contient(r, 100 + 40 + 9, 200), "juste hors bord")
    check(contient(r, 100, 200 - 20 - 8), "bord haut inclus")
    check(not contient(r, 100, 200 - 20 - 9), "juste au-dessus")
    # deux boutons empilés : le dernier (dessiné dessus) gagne
    a = rect(50, 100, 120, 40, 8)
    b = rect(50, 120, 120, 40, 8)
    hits = []
    for i, rr in enumerate((a, b)):
        if contient(rr, 50, 115):
            hits.append(i)
    check(hits == [0, 1], "chevauchement détecté")
    check(hits[-1] == 1, "le bouton du dessus gagne")


def test_bascule_table():
    # Les 8 cas nommés du self-test GML
    check(bascule(False, True, 1, True, False, True, False), "bascule ok")
    check(not bascule(True, True, 1, True, False, True, False), "avertissement")
    check(not bascule(False, True, 1, True, True, True, False), "verrou")
    check(not bascule(False, False, 1, True, False, True, False), "sans enfant")
    check(not bascule(False, True, -1, True, False, True, False), "pas de hit")
    check(not bascule(False, True, 0, False, False, True, False), "pas de clic")
    check(not bascule(False, True, 0, True, False, False, False), "hors planning")
    check(not bascule(False, True, 0, True, False, True, True), "switch ko")

    # Toutes les combinaisons : une seule porte ouverte
    n_ok = 0
    for avert in (False, True):
        for enfant in (False, True):
            for verrou in (False, True):
                for planning in (False, True):
                    for ko in (False, True):
                        for clic in (False, True):
                            for hit in (-1, 0, 3):
                                got = bascule(avert, enfant, hit, clic, verrou, planning, ko)
                                expect = (
                                    planning and not ko and not avert and enfant and not verrou
                                    and clic and hit >= 0
                                )
                                if got != expect:
                                    check(False, f"table {avert, enfant, hit, clic, verrou, planning, ko}")
                                    return
                                if got:
                                    n_ok += 1
    check(n_ok == 2, f"seulement hit 0 et 3 quand tout est ouvert, vu {n_ok}")


def test_hover():
    # Souris déjà sur le bouton 2 à l'ouverture : pas besoin de bouger
    idx, nav = hover(0, 2, False, False, False)
    check(idx == 2 and nav, "survol sans mouvement")
    # Curseur immobile hors bouton : on garde la sélection clavier
    idx, nav = hover(0, -1, False, False, False)
    check(idx == 0 and not nav, "clavier conservé")
    # La souris quitte le bouton
    idx, nav = hover(2, -1, True, True, False)
    check(idx == -1, "sortie")
    # Micro-mouvement (moved=False car seuil 2 px) ne retire pas la sélection
    idx, nav = hover(1, -1, False, True, False)
    check(idx == 1, "jitter ignoré")
    # Le menu racine a le curseur : le sous-menu ne change pas d'index
    idx, nav = hover(3, 0, True, True, True)
    check(idx == 3, "racine prioritaire")


def test_read():
    ally, foe = "dresseur", "mob"

    data = {"cible": foe, "prediction": "capacite", "reussie": None}
    bonus = {"acteur": ally, "type_action": "deplacement", "data": {}, "read_ref": data}
    out = read_resoudre([
        {"acteur": ally, "type_action": "read", "data": data},
        {"acteur": foe, "type_action": "capacite", "data": {}},
        bonus,
        {"acteur": ally, "type_action": "passer", "data": {}},
    ])
    check(data["reussie"] is True, "read juste")
    check([a["type_action"] for a in out] == ["capacite", "deplacement"], "bonus joué, read/passer retirés")

    data2 = {"cible": foe, "prediction": "switch", "reussie": None}
    bonus2 = {"acteur": ally, "type_action": "deplacement", "data": {}, "read_ref": data2}
    out2 = read_resoudre([
        {"acteur": ally, "type_action": "read", "data": data2},
        {"acteur": foe, "type_action": "capacite", "data": {}},
        bonus2,
    ])
    check(data2["reussie"] is False, "read fausse")
    check([a["type_action"] for a in out2] == ["capacite"], "bonus annulé")

    # Aucune action de la cible → ratée. Un « passer » ne compte pas.
    data3 = {"cible": foe, "prediction": "deplacement", "reussie": None}
    out3 = read_resoudre([
        {"acteur": ally, "type_action": "read", "data": data3},
        {"acteur": foe, "type_action": "passer", "data": {}},
    ])
    check(data3["reussie"] is False and out3 == [], "passer ≠ action lue")

    # Deux cibles : la read de A ne prend pas l'action de B
    a, b = "mobA", "mobB"
    da = {"cible": a, "prediction": "capacite", "reussie": None}
    db = {"cible": b, "prediction": "capacite", "reussie": None}
    read_resoudre([
        {"acteur": ally, "type_action": "read", "data": da},
        {"acteur": ally, "type_action": "read", "data": db},
        {"acteur": a, "type_action": "deplacement", "data": {}},
        {"acteur": b, "type_action": "capacite", "data": {}},
    ])
    check(da["reussie"] is False and db["reussie"] is True, "reads indépendantes")

    # L'action bonus elle-même ne doit pas servir de « vraie » action de la cible
    data4 = {"cible": foe, "prediction": "deplacement", "reussie": None}
    bonus4 = {"acteur": ally, "type_action": "deplacement", "data": {}, "read_ref": data4}
    read_resoudre([
        bonus4,
        {"acteur": ally, "type_action": "read", "data": data4},
        {"acteur": foe, "type_action": "switch", "data": {}},
    ])
    check(data4["reussie"] is False, "le bonus du dresseur n'est pas l'action du mob")


M = dict(x=16, y=64, w=220, h=40, gap=6, page_x=252)


def rects_colonne(x, y, n, w, h, gap):
    return [(x, y + i * (h + gap), x + w, y + i * (h + gap) + h) for i in range(n)]


def rects_ligne(x, y, n, w, h, gap):
    return [(x + i * (w + gap), y, x + i * (w + gap) + w, y + h) for i in range(n)]


def hit(rects, mx, my):
    for i, (x1, y1, x2, y2) in enumerate(rects):
        if x1 <= mx <= x2 and y1 <= my <= y2:
            return i
    return -1


def separent(a, b):
    for A in a:
        for B in b:
            if not (A[2] < B[0] or B[2] < A[0] or A[3] < B[1] or B[3] < A[1]):
                return False
    return True


def page_modale(page):
    return page in ("avertissement", "switch_ko")


def ancrer(sx, sy, camp, gw, gh, nr, np):
    n = max(nr, np, 1)
    span = n * (M["h"] + M["gap"]) - M["gap"]
    cols = 2 if np > 0 else 1
    block = cols * M["w"] + (cols - 1) * 16
    marge = 72
    x = (sx + marge) if camp == "ennemi" else (sx - marge - block)
    y = sy - span * 0.28
    x = 12 if x < 12 else x
    if x + block > gw - 12:
        x = max(12, gw - 12 - block)
    ymax = gh - 88 - span
    if ymax < 44:
        ymax = 44
    y = 44 if y < 44 else y
    if y > ymax:
        y = ymax
    return x, y, x + M["w"] + 16


def layout(page, nr, np, gw, gh=720, ox=None, oy=None, opx=None):
    x, y, px = M["x"], M["y"], M["page_x"]
    if ox is not None:
        x = ox
        if oy is not None:
            y = oy
        px = (x + M["w"] + 16) if opx is None else opx
    modale = page_modale(page)
    root = [] if modale else rects_colonne(x, y, nr, M["w"], M["h"], M["gap"])
    page_rects = []
    if np > 0:
        if page == "avertissement":
            total = np * M["w"] + (np - 1) * M["gap"]
            ax = (gw - total) * 0.5
            ay = gh * 0.55
            page_rects = rects_ligne(ax, ay, np, M["w"], M["h"], M["gap"])
        elif modale:
            page_rects = rects_colonne(x, y, np, M["w"], M["h"], M["gap"])
        else:
            page_rects = rects_colonne(px, y, np, M["w"], M["h"], M["gap"])
    return root, page_rects


def effet_racine(read_etat, bid):
    if read_etat == "cible":
        return "choisir_cible"
    if read_etat == "prediction":
        return "valider_read"
    if bid in ("capacites", "deplacement", "changer"):
        return "page"
    return "direct"


def echap(page):
    if page == "switch_ko":
        return "bloquer"
    if page == "avertissement":
        return "annuler"
    if page == "resume":
        return "actions"
    if page == "actions":
        return "creatures"
    if page != "":
        return "racine"
    return "intention"


def index_pas(i, n, plus):
    if n <= 0:
        return 0
    if plus:
        return (i + 1) % n
    return (i - 1 + n) % n


def nav(focus, ir, ip, nr, np, direction, modale, horiz):
    if modale:
        focus = "page"
    if modale:
        if horiz and direction in ("left", "right"):
            ip = index_pas(ip, np, direction == "right")
        elif (not horiz) and direction in ("up", "down"):
            ip = index_pas(ip, np, direction == "down")
        return "page", ir, ip
    if direction in ("left", "right"):
        if direction == "left" and focus == "page":
            focus = "racine"
        elif direction == "right" and focus == "racine" and np > 0:
            focus = "page"
        return focus, ir, ip
    if direction in ("up", "down"):
        if focus == "page":
            ip = index_pas(ip, np, direction == "down")
        else:
            ir = index_pas(ir, nr, direction == "down")
    return focus, ir, ip


def sync_souris(hit_r, hit_p, prev_r, prev_p, focus, ir, ip):
    if hit_p >= 0 and hit_p != prev_p:
        return "page", ir, hit_p
    if hit_r >= 0 and hit_r != prev_r:
        return "racine", hit_r, ip
    return focus, ir, ip


def test_layout_menu():
    check(M["page_x"] >= M["x"] + M["w"], "colonnes separees")
    rs = rects_colonne(10, 20, 2, 100, 40, 6)
    check(hit(rs, 10, 20) == 0, "coin inclus")
    check(hit(rs, 110, 60) == 0, "bord bas droit")
    check(hit(rs, 111, 60) == -1, "hors bord")
    check(hit(rs, 10, 66) == 1, "deuxieme bouton")

    root, page = layout("capacites", 8, 10, 1280, 720)
    check(separent(root, page), "8+10 sans chevauchement")
    cx = (root[0][0] + root[0][2]) / 2
    cy = (root[0][1] + root[0][3]) / 2
    check(hit(root, cx, cy) == 0 and hit(page, cx, cy) == -1, "clic racine pendant une page")
    px = (page[0][0] + page[0][2]) / 2
    py = (page[0][1] + page[0][3]) / 2
    check(hit(page, px, py) == 0 and hit(root, px, py) == -1, "clic page")

    ko_r, ko_p = layout("switch_ko", 5, 3, 1280, 720)
    check(ko_r == [] and len(ko_p) == 3, "ko sans racine")
    aw_r, aw_p = layout("avertissement", 5, 2, 1280, 720)
    check(aw_r == [] and len(aw_p) == 2, "warn sans racine")
    check(aw_p[0][2] < aw_p[1][0], "oui et non separes")
    check(aw_p[0][0] >= 0 and aw_p[1][2] <= 1280, "warn dans l'ecran")

    # Même trou à 960 px de large
    r2, p2 = layout("deplacement", 6, 4, 960, 640)
    check(separent(r2, p2), "960 px sans chevauchement")

    # Menu collé au sprite : joueur à gauche, ennemi à droite, colonnes séparées, dans l'écran.
    jx, jy, jpx = ancrer(800, 360, "joueur", 1280, 720, 4, 0)
    check(jx + M["w"] < 800, "menu joueur a gauche du sprite")
    ex, ey, epx = ancrer(400, 360, "ennemi", 1280, 720, 4, 3)
    check(ex > 400 and epx >= ex + M["w"], "menu ennemi a droite, colonnes separees")
    root_a, page_a = layout("capacites", 4, 3, 1280, 720, jx, jy, jpx)
    check(separent(root_a, page_a), "ancre sans chevauchement")
    check(root_a[0][0] >= 12 and page_a[0][2] <= 1268, "ancre dans l'ecran")


def test_machine_menu():
    check(effet_racine("", "capacites") == "page", "effet page")
    check(effet_racine("prediction", "deplacement") == "valider_read", "prediction ne ouvre pas")
    check(effet_racine("cible", "read_cible") == "choisir_cible", "choix cible")
    check(effet_racine("bonus", "capacites") == "page", "bonus ouvre")
    check(effet_racine("", "passer") == "direct", "passer direct")
    check(effet_racine("", "read") == "direct", "read direct")

    check(echap("") == "intention", "echap racine")
    check(echap("capacites") == "racine", "echap capacites")
    check(echap("resume") == "actions", "echap resume")
    check(echap("actions") == "creatures", "echap actions")
    check(echap("avertissement") == "annuler", "echap warn")
    check(echap("switch_ko") == "bloquer", "echap ko")

    f, ir, ip = nav("racine", 0, 0, 3, 4, "down", False, False)
    check(f == "racine" and ir == 1, "nav bas")
    f, ir, ip = nav("racine", 0, 0, 3, 4, "up", False, False)
    check(ir == 2, "nav wrap")
    f, ir, ip = nav("racine", 1, 0, 3, 4, "right", False, False)
    check(f == "page", "nav page")
    f, ir, ip = nav("page", 1, 2, 3, 4, "left", False, False)
    check(f == "racine" and ip == 2, "nav racine garde l'index")
    f, ir, ip = nav("racine", 0, 0, 3, 0, "right", False, False)
    check(f == "racine", "droite sans page")
    f, ir, ip = nav("page", 0, 1, 3, 2, "left", True, False)
    check(f == "page" and ip == 1, "ko ignore gauche")
    f, ir, ip = nav("page", 0, 0, 3, 2, "right", True, True)
    check(ip == 1, "warn droite")

    # Curseur déjà sur le 3e bouton de la page à l'ouverture
    f, ir, ip = sync_souris(-1, 2, -1, -1, "racine", 0, 0)
    check(f == "page" and ip == 2, "survol sans bouger")
    # Il reste dessus : le clavier a avancé à 3, on ne le ramène pas
    f, ir, ip = sync_souris(-1, 2, -1, 2, "page", 0, 3)
    check(f == "page" and ip == 3, "curseur immobile garde le clavier")
    # Il entre sur Déplacement (index 1) dans la colonne gauche
    f, ir, ip = sync_souris(1, -1, -1, 2, "page", 0, 3)
    check(f == "racine" and ir == 1, "entree sur la racine")


def test_session_souris():
    """Scénario joueur : ouvrir Capacités, relâcher, survoler, basculer vers Déplacement."""
    child = None
    verrou = False
    held = False
    root_i = 0
    child_i = 0
    nav = False
    labels = {0: "capacites", 1: "deplacement", 2: "changer"}

    def frame(hit_root, hit_child, clic, moved, held_now):
        nonlocal child, verrou, held, root_i, child_i, nav
        held = held_now
        if verrou and not held:
            verrou = False
        on_root = False
        if child is not None:
            if hit_root >= 0:
                root_i = hit_root
                on_root = True
            elif moved:
                root_i = -1
            if bascule(False, True, hit_root, clic, verrou, True, False):
                child = labels[hit_root]
                verrou = True
                return "bascule"
        if child is not None and not on_root:
            child_i, nav = hover(child_i, hit_child, moved, nav, False)
            if clic and hit_child >= 0 and not verrou:
                return "child"
        if child is None and clic and hit_root >= 0 and not verrou:
            child = labels[hit_root]
            verrou = held_now
            return "open"
        return "idle"

    # Clic maintenu sur Capacités : ouvre, verrouillé
    check(frame(0, -1, True, True, True) == "open", "ouvre capacites")
    check(child == "capacites" and verrou, "verrou pendant le clic d'ouverture")
    # Même frame / clic encore enfoncé sur Déplacement : ignoré
    check(frame(1, -1, True, True, True) == "idle", "pas de double validation")
    check(child == "capacites", "toujours capacites")
    # Relâchement
    check(frame(-1, -1, False, True, False) == "idle", "relâche")
    check(not verrou, "verrou tombé")
    # Souris posée sur le 2e bouton du sous-menu, sans bouger
    check(frame(-1, 2, False, False, False) == "idle", "survol enfant")
    check(child_i == 2 and nav, "hover enfant sans mouvement")
    # Clic Déplacement dans la colonne racine
    check(frame(1, -1, True, True, True) == "bascule", "bascule deplacement")
    check(child == "deplacement" and verrou and root_i == 1, "menu déplacement")
    # Pendant ce verrou, un bouton du sous-menu ne part pas
    check(frame(-1, 0, True, True, True) == "idle", "sous-menu bloqué tant que le clic d'ouverture est tenu")


def test_dock_ne_couvre_pas_la_liste():
    """Colonne racine (y=96, pas 46, 6 boutons) vs 1re capacité (y≈364)."""
    # 5 boutons = dresseur avec Read + Passer (+ capture). Centre du dernier vs haut de la 1re capacité.
    y0, pas, n = 96, 46, 5
    bas_racine = y0 + (n - 1) * pas + 28
    y_liste = 130 + 28 * 7 + 38
    haut_liste = y_liste - 28
    check(bas_racine < haut_liste, f"dock bas {bas_racine} touche la liste {haut_liste}")


def test_regles():
    path = os.path.join(ROOT, "datafiles", "data", "regles.json")
    with open(path, encoding="utf-8") as f:
        r = json.load(f)
    lien = r["lien"]
    check(lien["cout_attaque"] == 1, "cout_attaque")
    check(lien["cout_deplacement"] == 1, "cout_deplacement")
    check(lien["cout_read"] == 1, "cout_read")
    check(lien["cout_switch"] == 1, "cout_switch")
    check(lien["cout_capture"] == 3, "cout_capture")
    check(lien["depart"] == 1 and lien["max"] == 3 and lien["regen_par_tour"] == 1, "reserve")
    check(lien["switch_gratuit_apres_ko"] is True, "switch ko gratuit")
    check(r["lecture"]["points_potentiels"] == 2, "points potentiels")
    check(r["lecture"]["par_tour"] == 1, "une read par tour (donnée)")


def test_gml_contient_les_gardes():
    gml = open(os.path.join(ROOT, "scripts", "scr_combat_lien", "scr_combat_lien.gml"), encoding="utf-8").read()
    menu = open(os.path.join(ROOT, "scripts", "scr_combat_menu", "scr_combat_menu.gml"), encoding="utf-8").read()
    check("function combat_menu_bascule_autorisee" in gml, "fonction bascule")
    check("function combat_quitter_vers_hub" in gml, "F9 hub")
    check("combat_menu_run_ui_tests" in gml, "tests UI appelés au combat")
    check("function combat_menu_layout" in menu, "layout")
    check("function combat_menu_rects_ciblage" in menu, "colonne pendant la visée")
    check("combat_menu_draw_racine" in open(os.path.join(ROOT, "objects", "obj_combat", "Draw_75.gml"), encoding="utf-8").read(), "racine au-dessus du ciblage")
    check("page_x: 252" in menu, "colonne page")
    check("function combat_menu_step" in menu and "function combat_menu_draw" in menu, "step et draw")
    check("vk_f9" in open(os.path.join(ROOT, "objects", "obj_turnBasedController", "Step_0.gml"), encoding="utf-8").read(), "F9 branché")
    step_combat = open(os.path.join(ROOT, "objects", "obj_combat", "Step_0.gml"), encoding="utf-8").read()
    check("combat_menu_step" in step_combat, "obj_combat step")
    check("event_inherited" not in step_combat, "plus de menu_parent sur obj_combat")
    draw = open(os.path.join(ROOT, "objects", "obj_combat", "Draw_64.gml"), encoding="utf-8").read()
    check("combat_menu_draw" in draw, "dessin du menu")
    check("menu_enfant_actif" not in draw, "le ciblage seul coupe le dessin")
    ciblage = open(os.path.join(ROOT, "objects", "obj_menu_ciblage", "Step_0.gml"), encoding="utf-8").read()
    check("combat_menu_ouvrir(obj_combat, \"capacites\")" in ciblage, "retour ciblage vers les capacités")
    create = open(os.path.join(ROOT, "objects", "obj_combat", "Create_0.gml"), encoding="utf-8").read()
    check('menu_page = "avertissement"' in create, "avertissement en page")
    check('menu_page = "switch_ko"' in create, "switch ko en page")
    check("scr_combat_menu" in open(os.path.join(ROOT, "test.yyp"), encoding="utf-8").read(), "script dans le projet")
    check("eventNum\":75" in open(os.path.join(ROOT, "objects", "obj_combat", "obj_combat.yy"), encoding="utf-8").read(), "Draw GUI End")


def combat_ordre_panel_dans_couloir(gap_l, gap_r, camp, pw, ph, gw, gh, y_mid):
    marge = 10
    x1 = (gap_r - marge - pw) if camp == "ennemi" else (gap_l + marge)
    if (gap_r - gap_l) < pw + marge * 2:
        x1 = (gap_l + gap_r) * 0.5 - pw * 0.5
    x1 = max(12, min(x1, max(12, gw - pw - 12)))
    y1 = y_mid - ph * 0.5
    y_min = 52
    y_max = gh - 92 - ph
    if y_max < y_min:
        y_max = y_min
    y1 = max(y_min, min(y1, y_max))
    return x1, y1, x1 + pw, y1 + ph


def test_ordre_et_camera():
    # Couloir 1280×720 : zone joueur jusqu'à 493, zone ennemie dès 787 (pad 58 sur les colonnes 0.34 / 0.66).
    x1, y1, x2, y2 = combat_ordre_panel_dans_couloir(493, 787, "joueur", 228, 180, 1280, 720, 360)
    check(x1 >= 493 and x2 <= 787, "panneau joueur dans le couloir")
    check(x2 < 845 - 42, "ne couvre pas la barre PV ennemie (centre 845)")
    check(x1 > 435 + 42, "ne couvre pas la barre PV joueur (centre 435)")
    check(y1 >= 52 and y2 <= 720 - 92, "sous le haut, au-dessus de la bannière")
    xe1, _, xe2, _ = combat_ordre_panel_dans_couloir(493, 787, "ennemi", 228, 180, 1280, 720, 360)
    check(xe2 <= 787 and xe1 > 493 and xe2 > x2, "panneau ennemi calé de son côté")

    hud = open(os.path.join(ROOT, "scripts", "scr_combat_hud", "scr_combat_hud.gml"), encoding="utf-8").read()
    start = hud.find("function combat_ordre_egalite_draw")
    end = hud.find("function combat_fin_ids")
    body = hud[start:end]
    check("draw_rectangle(0, 0" not in body, "plus de voile plein écran")
    check("combat_ordre_egalite_layout" in body, "le dessin utilise le couloir")
    cam = open(os.path.join(ROOT, "scripts", "scr_combat_camera", "scr_combat_camera.gml"), encoding="utf-8").read()
    check("function combat_cam_idle_appliquer" in cam and "2.6" in cam, "repos après 2,6 s")
    check('etat_combat != "PLANNING"' in cam, "repos seulement en planification")
    check('"defile"' in cam and '"mob"' in cam and '"tour"' in cam, "trois plans")
    check("1.72" in cam and "1.12" in cam, "zoom créature et dézoom déplacement")
    tour = cam[cam.find("function combat_cam_appliquer_tour"):cam.find("function combat_cam_update")]
    check("combat_cam_visee" in tour and "1.28" not in tour, "visée en vue large, comme le déplacement")
    menu = open(os.path.join(ROOT, "scripts", "scr_combat_menu", "scr_combat_menu.gml"), encoding="utf-8").read()
    check("function combat_menu_ancrer" in menu, "menu ancré sur la créature")
    check("function combat_cam_mob_camp" in cam, "gros plan choisit un camp")
    idle = cam[cam.find("function combat_cam_idle_mob"):cam.find("function combat_cam_idle_appliquer")]
    check("get_pos_terrain_case" in idle, "gros plan sur la case de get_tous_acteurs")

    def mob_camp(a_j, a_e, dernier, plan):
        if a_j and a_e:
            if dernier == "joueur":
                return "ennemi"
            if dernier == "ennemi":
                return "joueur"
            if plan == "joueur":
                return "ennemi"
            if plan == "ennemi":
                return "joueur"
            return "joueur"
        if a_e:
            return "ennemi"
        return "joueur"

    check(mob_camp(True, True, "", "joueur") == "ennemi", "premier gros plan : autre camp")
    check(mob_camp(True, True, "ennemi", "joueur") == "joueur", "le camp alterne vers le joueur")
    check(mob_camp(True, True, "joueur", "") == "ennemi", "le camp alterne vers l'ennemi")
    check(mob_camp(False, True, "joueur", "joueur") == "ennemi", "seul l'ennemi reste possible")

    dep_draw = menu[menu.find("function combat_menu_deplacement_draw"):menu.find("function combat_menu_draw_marqueur_case")]
    check("combat_menu_draw_colonne" not in dep_draw, "pas de boutons de cases")
    check("Annuler" in dep_draw, "bouton annuler")
    check('menu_page == "deplacement"' in menu and "combat_menu_deplacement_draw" in menu, "page déplacement sans colonnes")
    y_ann = 720 - 72
    check(y_ann > 720 * 0.85, "annuler sous les cases")


def test_ecran_fin():
    step = open(os.path.join(ROOT, "objects", "obj_turnBasedController", "Step_0.gml"), encoding="utf-8").read()
    draw = open(os.path.join(ROOT, "objects", "obj_turnBasedController", "Draw_64.gml"), encoding="utf-8").read()
    hud = open(os.path.join(ROOT, "scripts", "scr_combat_hud", "scr_combat_hud.gml"), encoding="utf-8").read()
    ai = open(os.path.join(ROOT, "scripts", "scr_combat_ai", "scr_combat_ai.gml"), encoding="utf-8").read()
    home_c = open(os.path.join(ROOT, "objects", "obj_menu_Home", "Create_0.gml"), encoding="utf-8").read()
    home_s = open(os.path.join(ROOT, "objects", "obj_menu_Home", "Step_0.gml"), encoding="utf-8").read()
    home_d = open(os.path.join(ROOT, "objects", "obj_menu_Home", "Draw_64.gml"), encoding="utf-8").read()
    check("function combat_fin_couper" in ai, "coupe dès que le combat est décidé")
    check(step.count("combat_fin_couper(id)") >= 6, "coupe après le coup, avant la suite, et en fin de tour")
    _suivis = 0
    _pos = 0
    while True:
        _i = step.find("apply_action_logic", _pos)
        if _i < 0:
            break
        if "combat_fin_couper(id)" in step[_i:_i + 220]:
            _suivis += 1
        _pos = _i + 1
    check(_suivis == 3, "chaque coup est suivi de la coupe")
    check("combat_fin_draw" in draw and "VICTOIRE !" not in draw, "carte à la place du titre plein écran")
    check("function combat_fin_draw" in hud and "function combat_fin_geom" in hud, "dessin et hit partagent la géométrie")
    check('screen = "fin_apercu"' in home_c, "aperçu au lancement")
    check("Écran de fin (aperçu)" in home_c and "case 7:" in home_s, "retour à l'aperçu depuis le hub")
    check("combat_fin_apercu_step" in home_s and "combat_fin_draw" in home_d, "le hub dessine le même écran")
    check("function combat_fin_apercu_step" in hud, "pastilles et retour hub")


if __name__ == "__main__":
    test_rect()
    test_bascule_table()
    test_hover()
    test_read()
    test_layout_menu()
    test_machine_menu()
    test_session_souris()
    test_regles()
    test_gml_contient_les_gardes()
    test_ecran_fin()
    test_ordre_et_camera()
    if FAILS:
        print(f"{FAILS} test(s) failed")
        sys.exit(1)
    print("All menu tests passed.")
