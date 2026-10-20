#!/usr/bin/env python3
"""Contrats menu combat / read / regles.json.

Miroir des fonctions GML (pas le runtime GameMaker) :
  combat_menu_layout, combat_menu_hit, combat_menu_nav,
  combat_menu_sync_souris, combat_menu_echap, combat_menu_effet_racine,
  combat_read_resoudre.

Lancer : python3 tools/test_menu_combat.py
"""

import json
import math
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


def points_a_stacker(data):
    if not data or data.get("reussie") is not True:
        return 0
    n = data.get("potentiel_restant", 0)
    if not isinstance(n, (int, float)) or n <= 0:
        return 0
    return int(n)


def read_resoudre(actions):
    """Port de combat_read_resoudre (acteur comparable par identité, comme en GML)."""
    for a in actions:
        if a["type_action"] != "read":
            continue
        cible = a["data"]["cible"]
        reel = "rien"
        for b in actions:
            if b["acteur"] == cible and b["type_action"] != "read":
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

    # Prédire un déplacement alors que la cible passe : raté. Prédire le skip : réussi.
    data3 = {"cible": foe, "prediction": "deplacement", "reussie": None}
    out3 = read_resoudre([
        {"acteur": ally, "type_action": "read", "data": data3},
        {"acteur": foe, "type_action": "passer", "data": {}},
    ])
    check(data3["reussie"] is False and out3 == [], "un skip n'est pas un déplacement")

    data_skip = {"cible": foe, "prediction": "passer", "reussie": None, "potentiel_restant": 2}
    read_resoudre([
        {"acteur": ally, "type_action": "read", "data": data_skip},
        {"acteur": foe, "type_action": "passer", "data": {}},
    ])
    check(data_skip["reussie"] is True, "on peut lire un skip")
    check(points_a_stacker(data_skip) == 2, "terminer empile le reste si la read est juste")
    data_skip["reussie"] = False
    check(points_a_stacker(data_skip) == 0, "une read ratée n'empile rien")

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
    return page in ("avertissement", "switch_ko", "capacites")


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

    root, page = layout("actions", 8, 10, 1280, 720)
    check(separent(root, page), "8+10 sans chevauchement")
    cx = (root[0][0] + root[0][2]) / 2
    cy = (root[0][1] + root[0][3]) / 2
    check(hit(root, cx, cy) == 0 and hit(page, cx, cy) == -1, "clic racine pendant une page")
    px = (page[0][0] + page[0][2]) / 2
    py = (page[0][1] + page[0][3]) / 2
    check(hit(page, px, py) == 0 and hit(root, px, py) == -1, "clic page")

    cap_r, cap_p = layout("capacites", 8, 5, 1280, 720)
    check(cap_r == [] and len(cap_p) == 5, "capacites sans colonne d'avant")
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
    root_a, page_a = layout("actions", 4, 3, 1280, 720, jx, jy, jpx)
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
    check(r["formule"]["diviseur"] == 3, "diviseur formule")
    check(abs(r["formule"]["stab"] - 1.2) < 0.001, "stab formule")
    check(r["formule"]["multi_decay"] == 0.5, "decay multi-attaques")
    expr = r["formule"]["expr"]
    check("lanceur.attaque" in expr["PHYSIQUE"] and "receveur.defense" in expr["PHYSIQUE"], "expr physique")
    check("lanceur.attaque_spe" in expr["SPECIAL"] and "receveur.defense_spe" in expr["SPECIAL"], "expr special")
    res = open(os.path.join(ROOT, "scripts", "scr_combat_resolution", "scr_combat_resolution.gml"), encoding="utf-8").read()
    dbg = open(os.path.join(ROOT, "scripts", "scr_combat_debug", "scr_combat_debug.gml"), encoding="utf-8").read()
    check("function formule_eval" in res and "formule_expr_pour(" in res, "le combat evalue l'expression")
    check("formule_eval" in dbg, "le debug evalue la meme expression")
    prog = r["progression"]
    check(prog["pt_max"] == 15 and prog["pe_max"] == 15, "plafonds PT et PE")
    check(prog["niveau_defaut"] == 1 and prog["niveau_max"] == 100, "niveau")
    check(prog["xp_courbes"]["moyenne"] == 1, "courbe moyenne")
    check(prog["xp_base_defaut"] == 64, "xp de base")
    check(prog["xp_gain"]["diviseur"] == 7 and prog["xp_gain"]["bonus_dresseur"] == 1.5, "gain xp")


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
    check("1.12" in cam, "dézoom de déplacement encore décrit")
    tour = cam[cam.find("function combat_cam_appliquer_tour"):cam.find("function combat_cam_update")]
    check("combat_cam_vue_large(_ctrl, 1)" in tour and "1.72" not in tour, "décision en plan global")
    menu = open(os.path.join(ROOT, "scripts", "scr_combat_menu", "scr_combat_menu.gml"), encoding="utf-8").read()
    check("function combat_menu_ancrer" in menu, "menu ancré sur la créature")
    check("function combat_cam_vue_monde" in cam, "le zoom de la room suit la camera")
    trans = cam[cam.find("function combat_cam_transform_pos"):cam.find("function combat_cam_vue_monde")]
    check("aventure_combat_sur_place" not in trans, "aucun test ne coupe le zoom")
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


def quitte_scope(arm, inside):
    if inside:
        return True, False
    if arm:
        return False, True
    return False, False


def souris_avancer(reste, court, device, bouge, dt):
    if device:
        if bouge:
            return 2000, True
        return 30000, False
    if reste <= 0:
        return 0, False
    if bouge and not court:
        return 2000, True
    r = reste - dt
    if r <= 0:
        return 0, False
    return r, court


def analyse_largeur(gw):
    large = int(gw * 0.44)
    if large < 360:
        large = min(gw - 32, 360)
    return large


def analyse_panneau(gw, gh, camp):
    marge = 16
    large = analyse_largeur(gw)
    if camp == "ennemi":
        return gw - marge - large, 20, gw - marge, gh - 16
    return marge, 20, marge + large, gh - 16


def analyse_ecran(camp):
    part = 0.13
    if camp == "ennemi":
        return 0.5 - part
    return 0.5 + part


def test_analyse():
    x1, y1, x2, y2 = analyse_panneau(1280, 720, "joueur")
    check(x2 < 640 and x1 < 40, "panneau joueur à gauche")
    ex1, _, ex2, _ = analyse_panneau(1280, 720, "ennemi")
    check(ex1 > 640 and ex2 > 1200, "panneau ennemi à droite")
    check(analyse_ecran("joueur") > x2 / 1280, "le zoom joueur laisse le panneau libre")
    check(analyse_ecran("ennemi") < ex1 / 1280, "le zoom ennemi laisse le panneau libre")
    gml = open(os.path.join(ROOT, "scripts", "scr_combat_analyse", "scr_combat_analyse.gml"), encoding="utf-8").read()
    check("function combat_analyse_step" in gml, "step analyse")
    check("function combat_analyse_draw" in gml, "dessin analyse")
    check("function combat_analyse_noter_coup" in gml, "mémoire du coup")
    check("function combat_move_nom" in gml and "function combat_action_stats_texte" in gml, "nom du coup et stats du bandeau")
    check("function combat_savoir_noter_coup" in gml and "function combat_analyse_souris_au_menu" in gml, "decouverte et clic de visee")
    check("Pas encore utilisée." in gml and "Pas encore découverte." in gml, "coups et stats masques")
    check("function combat_stat_brute" in gml, "stats lues sur l'instance ou le JSON")
    check("function combat_analyse_zoom_zone" in gml and "analyse_detail" in gml, "fiche avant les spécifications")
    check("function combat_analyse_deplacer" in gml and "combat_analyse_camp_autre" in gml, "au bout du camp, l'autre camp")
    check("function combat_analyse_hover_seuil" in gml and "return _s * 2" in gml, "survol de deux secondes")
    create = open(os.path.join(ROOT, "objects", "obj_combat", "Create_0.gml"), encoding="utf-8").read()
    check("cases_joueur = [1, 1, 1]" in create, "camp joueur aligné au milieu")
    check("cases_ennemi = [4, 4, 4]" in create, "camp ennemi aligné au milieu")
    check('return _camp == "ennemi"' in gml, "capacités seulement chez l'ennemi")
    res = open(os.path.join(ROOT, "scripts", "scr_combat_resolution", "scr_combat_resolution.gml"), encoding="utf-8").read()
    check("combat_analyse_noter_coup" in res, "le coup est noté à la résolution")
    cam = open(os.path.join(ROOT, "scripts", "scr_combat_camera", "scr_combat_camera.gml"), encoding="utf-8").read()
    check("combat_analyse_cadrer" in cam, "la caméra cadre l'analyse")
    doc = open(os.path.join(ROOT, "docs", "17-analyse.md"), encoding="utf-8").read()
    check("gp_shoulderlb" in doc and "analyse_coups" in doc, "doc des touches et de la fiche")
    check("stats_ligne" in doc and "current_stats" in doc, "doc des stats du coup")
    check("savoir" in doc and "visée" in doc, "doc decouverte et clic de visee")
    step = open(os.path.join(ROOT, "objects", "obj_turnBasedController", "Step_0.gml"), encoding="utf-8").read()
    check("current_stats" in step and "combat_action_stats_texte" in step, "bandeau des stats")
    check("combat_savoir_noter_coup" in step, "decouverte a l'action")
    check("combat_savoir_charger" in create, "savoir relu au combat")
    check(step.find("combat_analyse_step") < step.find("combat_cam_update"), "l'analyse passe avant la caméra")
    check("scr_combat_analyse" in open(os.path.join(ROOT, "test.yyp"), encoding="utf-8").read(), "script dans le projet")


HW = 14
HH = 18


def av_boite(x, y):
    return (x - HW, y - HH, x + HW, y)


def av_chevauche(a, b):
    return a[0] < b[2] and a[2] > b[0] and a[1] < b[3] and a[3] > b[1]


def av_qui(boite, murs, acteurs):
    for m in murs:
        if av_chevauche(boite, m):
            return "mur"
    for act in acteurs:
        if av_chevauche(boite, act[:4]):
            return act[4]
    return ""


def av_axe(x, y, delta, axis, murs, acteurs):
    pos = x if axis == "x" else y
    qui = ""
    if delta == 0:
        return pos, qui
    sign = 1 if delta > 0 else -1
    rest = abs(delta)
    cx, cy = x, y
    while rest > 0.0001:
        step = min(1, rest)
        nx, ny = cx, cy
        if axis == "x":
            nx += sign * step
        else:
            ny += sign * step
        q = av_qui(av_boite(nx, ny), murs, acteurs)
        if q:
            qui = q
            break
        cx, cy = nx, ny
        rest -= step
    return (cx if axis == "x" else cy), qui


def av_avancer(x, y, dx, dy, murs, acteurs=None):
    if acteurs is None:
        acteurs = []
    px, qx = av_axe(x, y, dx, "x", murs, acteurs)
    py, qy = av_axe(px, y, dy, "y", murs, acteurs)
    return px, py, qx or qy


def test_aventure_collisions():
    vide = []
    x, y, _q = av_avancer(100, 100, 10, 0, vide)
    check(x == 110 and y == 100, "libre")
    mur_d = [(120, 0, 160, 200)]
    x, y, _q = av_avancer(100, 100, 30, 0, mur_d)
    check(x == 106 and y == 100, "contact droite")
    x, y, _q = av_avancer(106, 100, 5, 0, mur_d)
    check(x == 106, "deja au contact")
    x, y, _q = av_avancer(160, 100, -40, 0, [(80, 0, 140, 200)])
    check(x == 154, "contact gauche")
    x, y, _q = av_avancer(100, 120, 0, 40, [(0, 150, 400, 180)])
    check(y == 150, "contact bas")
    x, y, _q = av_avancer(100, 100, 30, 20, [(120, 0, 200, 400)])
    check(x == 106 and y == 120, "glisse")
    x, y, _q = av_avancer(100, 100, 30, 30, [(120, 120, 200, 200)])
    check(x == 130 and y == 120, "coin")
    mince = [(100, 0, 104, 400)]
    x, y, _q = av_avancer(80, 100, 50, 0, mince)
    check(x == 86, "pas de traversee")
    x, y, _q = av_avancer(50, 80, 0, 0, vide)
    check(x == 50 and y == 80, "delta nul")
    x, y, _q = av_avancer(86, 100, -10, 0, mince)
    check(x == 76, "repart")
    x, y, _q = av_avancer(100, 100, 15, 0, [(0, 0, 400, 70), (0, 130, 400, 200)])
    check(x == 115 and y == 100, "couloir")
    x, y, _q = av_avancer(100, 100, 30.5, 0, mur_d)
    check(x == 106, "pas fractionnaire")
    act = [(*av_boite(150, 100), "enc_1")]
    x, y, qui = av_avancer(100, 100, 80, 0, vide, act)
    check(x == 122 and qui == "enc_1", "contact creature")
    x, y, _q = av_avancer(110, 100, 50, 0, [(100, 0, 140, 200)])
    check(x == 110, "deja dedans")

    data = json.load(open(os.path.join(ROOT, "datafiles", "data", "aventure.json"), encoding="utf-8"))
    murs = []
    for m in data["carte"]["murs"]:
        murs.append((m["x"], m["y"], m["x"] + m["w"], m["y"] + m["h"]))
    jx, jy = data["joueur"]["x"], data["joueur"]["y"]
    check(av_qui(av_boite(jx, jy), murs, []) == "", "depart joueur libre")
    px, py = data["pnj"]["x"], data["pnj"]["y"]
    check(av_qui(av_boite(px, py), murs, []) == "", "depart guide libre")
    creatures = json.load(open(os.path.join(ROOT, "datafiles", "data", "creatures.json"), encoding="utf-8"))
    for cid in data["registre"]:
        check(cid in creatures, "registre " + cid)
    dialogues = json.load(open(os.path.join(ROOT, "datafiles", "data", "dialogues.json"), encoding="utf-8"))
    check(data["dialogue"] in dialogues, "dialogue du guide")
    check(data["carte"]["largeur"] > 1366 and data["carte"]["hauteur"] > 768, "carte plus grande que la vue")


def _ldir_x(length, direction):
    return math.cos(math.radians(direction)) * length


def _ldir_y(length, direction):
    return -math.sin(math.radians(direction)) * length


def suite_libre(x, y, murs, pris, ecart=56, marge=12):
    boite = (x - HW - marge, y - HH - marge, x + HW + marge, y)
    if av_qui(boite, murs, []) == "mur":
        return False
    for px, py in pris:
        if math.hypot(x - px, y - py) < ecart:
            return False
    return True


def suite_aise(x, y, murs):
    ok = 0
    for dx, dy in ((48, 0), (-48, 0), (0, 48), (0, -48)):
        if av_qui(av_boite(x + dx, y + dy), murs, []) == "":
            ok += 1
    return ok >= 2


def suite_chercher(ix, iy, murs, pris):
    if suite_libre(ix, iy, murs, pris) and suite_aise(ix, iy, murs):
        return (ix, iy)
    fallback = None
    fall_d = 1e9
    rayon = 0
    while rayon <= 240:
        n = 1 if rayon == 0 else 8
        best = None
        best_d = 1e9
        for k in range(n):
            x = ix + _ldir_x(rayon, k * 45)
            y = iy + _ldir_y(rayon, k * 45)
            if not suite_libre(x, y, murs, pris):
                continue
            d = math.hypot(x - ix, y - iy)
            if suite_aise(x, y, murs):
                if d < best_d:
                    best_d = d
                    best = (x, y)
            elif d < fall_d:
                fall_d = d
                fallback = (x, y)
        if best is not None:
            return best
        rayon += 16
    return fallback if fallback else (ix, iy)


def suite_ideaux(px, py, dx, dy, n):
    length = math.hypot(dx, dy)
    if length < 0.01:
        dx, dy, length = 0, 1, 1
    bx, by = -dx / length, -dy / length
    sx, sy = -by, bx
    out = []
    for i in range(n):
        col = (0, -1, 1)[i % 3]
        row = i // 3
        back = 72 + row * 64
        lat = col * 64
        out.append((px + bx * back + sx * lat, py + by * back + sy * lat))
    return out


def suite_placer(px, py, dx, dy, n, murs):
    pris = [(px, py)]
    pts = []
    for ideal in suite_ideaux(px, py, dx, dy, n):
        p = suite_chercher(ideal[0], ideal[1], murs, pris)
        pts.append(p)
        pris.append(p)
    return pts


def test_aventure_suite():
    vide = []
    pts = suite_placer(400, 500, 0, 1, 3, vide)
    check(len(pts) == 3, "trois places")
    check(abs(pts[0][0] - 400) < 0.01 and abs(pts[0][1] - 428) < 0.01, "centre derriere")
    check(abs(pts[1][0] - 336) < 0.01 and abs(pts[1][1] - 428) < 0.01, "gauche")
    check(abs(pts[2][0] - 464) < 0.01 and abs(pts[2][1] - 428) < 0.01, "droite")
    for i, p in enumerate(pts):
        check(math.hypot(p[0] - 400, p[1] - 500) >= 56, "loin du joueur")
        check(suite_aise(p[0], p[1], vide), "place pour marcher")
        for q in pts[i + 1:]:
            check(math.hypot(p[0] - q[0], p[1] - q[1]) >= 56, "espace entre eux")
    six = suite_placer(400, 500, 0, 1, 6, vide)
    check(len(six) == 6, "six places")
    for i, p in enumerate(six):
        check(math.hypot(p[0] - 400, p[1] - 500) >= 56, "six loin du joueur")
        for q in six[i + 1:]:
            check(math.hypot(p[0] - q[0], p[1] - q[1]) >= 56, "six espaces")
    mur = [(0, 390, 800, 450)]
    coin = suite_placer(400, 500, 0, 1, 1, mur)
    check(suite_libre(coin[0][0], coin[0][1], mur, [(400, 500)]), "evite le mur")
    check(math.hypot(coin[0][0] - 400, coin[0][1] - 500) >= 56, "mur loin du joueur")
    dos = suite_ideaux(400, 500, 0, -1, 1)
    check(dos[0][1] > 500, "derriere quand on regarde en haut")


VUE_W = 1366
VUE_H = 768
# Mêmes fractions que combat_terrain_frac_x / combat_terrain_frac_y.
FRAC_X = (0.08, 0.21, 0.34, 0.66, 0.79, 0.92)
FRAC_Y = (0.25, 0.50, 0.75)


def cases_camp(haut, bas, dresseur, cote):
    if cote == "joueur":
        return [1, 1, 1]
    return [4, 4, 4]


def colonne_x(col, gw):
    return gw * FRAC_X[col]


def ligne_y(slot, gh):
    return gh * FRAC_Y[slot]


def grille_cellule(cx, cy, dx, dy, col, slot):
    along = colonne_x(col, VUE_W) - VUE_W * 0.5
    lat = ligne_y(slot, VUE_H) - VUE_H * 0.5
    return (cx + along, cy + lat)


def grille_cellules(cx, cy, dx, dy):
    cell = []
    for col in range(6):
        for slot in range(3):
            cell.append(grille_cellule(cx, cy, dx, dy, col, slot))
    return cell


def grille_score(cell, occ, murs):
    pris = []
    score = 0
    for col, slot in occ:
        p = cell[col * 3 + slot]
        libre = suite_libre(p[0], p[1], murs, pris) and suite_aise(p[0], p[1], murs)
        vers = col + 1 if col <= 2 else col - 1
        avant = True
        if 0 <= vers <= 5:
            np = cell[vers * 3 + slot]
            if av_qui(av_boite(np[0], np[1]), murs, []) != "":
                avant = False
        if libre and avant:
            score += 1
        pris.append(p)
    return score


def grille_chercher(px, py, ex, ey, occ, murs):
    dx, dy = ex - px, ey - py
    cx0, cy0 = (px + ex) * 0.5, (py + ey) * 0.5
    besoin = len(occ)
    best = None
    best_s = -1
    rayon = 0
    while rayon <= 240:
        n = 1 if rayon == 0 else 8
        for k in range(n):
            cx = cx0 + _ldir_x(rayon, k * 45)
            cy = cy0 + _ldir_y(rayon, k * 45)
            cell = grille_cellules(cx, cy, dx, dy)
            score = grille_score(cell, occ, murs)
            if score > best_s:
                best_s = score
                best = {"cell": cell, "cx": cx, "cy": cy, "score": score}
            if score >= besoin:
                return best
        rayon += 16
    return best


def cadre_1v1(cx, cy):
    return {
        "x": cx - VUE_W * 0.5,
        "y": cy - VUE_H * 0.5,
        "w": VUE_W,
        "h": VUE_H,
        "cx": cx,
        "cy": cy,
    }


def ecran_hud(gx, gy, cam_x, cam_y, zoom, gw, gh):
    if zoom <= 1.01:
        return gx, gy
    return (gx - cam_x) * zoom + gw * 0.5, (gy - cam_y) * zoom + gh * 0.5


def ecran_monde(wx, wy, base, cam_x, cam_y, zoom, gw, gh):
    vx, vy, vw, vh = vue_monde(base, cam_x, cam_y, zoom, gw, gh, zoom > 1.01)
    return (wx - vx) / vw * gw, (wy - vy) / vh * gh


def test_aventure_mise():
    check(cases_camp(True, True, True, "joueur") == [1, 1, 1], "joueur au milieu")
    check(cases_camp(True, False, True, "joueur") == [1, 1, 1], "toujours la colonne du milieu")
    check(cases_camp(True, False, False, "ennemi") == [4, 4, 4], "sauvage au milieu")
    occ = [(1, 0), (1, 2), (1, 1), (4, 0)]
    g = grille_chercher(800, 1000, 1200, 1000, occ, [])
    check(g["score"] == 4, "terrain ouvert")
    mur = [(560, 760, 810, 1260)]
    g2 = grille_chercher(800, 1000, 1200, 1000, occ, mur)
    check(g2["score"] == 4, "mur encore jouable")
    check(abs(g2["cx"] - 1000) > 1 or abs(g2["cy"] - 1000) > 1, "la grille quitte le mur")
    vertical = grille_cellules(800, 1000, 0, 400)
    check(vertical[1 * 3 + 1][0] < vertical[4 * 3 + 1][0], "approche verticale : joueur a gauche")
    check(vertical[1 * 3][1] < vertical[1 * 3 + 2][1], "le haut de la colonne reste au-dessus")


def vue_monde(base, cam_x, cam_y, zoom, gw, gh, active):
    if (not active) or zoom <= 1.01:
        return base["x"], base["y"], base["w"], base["h"]
    if zoom < 0.05:
        zoom = 0.05
    vw = base["w"] / zoom
    vh = base["h"] / zoom
    vx = base["x"] + (cam_x - gw / (2 * zoom)) * base["w"] / gw
    vy = base["y"] + (cam_y - gh / (2 * zoom)) * base["h"] / gh
    return vx, vy, vw, vh


def test_placements_1v1():
    dirs = [(120, 0), (0, 140), (-40, 90)]
    sizes = [(1366, 768), (1920, 1080), (1280, 720)]
    zooms = [1, 1.12, 1.16, 1.32, 1.38, 1.55, 1.88, 2.15]
    cx, cy = 1000.0, 2000.0
    mismatches = []
    for dx, dy in dirs:
        cell = grille_cellules(cx, cy, dx, dy)
        if not (cell[1 * 3 + 1][0] < cell[4 * 3 + 1][0]):
            mismatches.append(("gauche", dx, dy))
        base = cadre_1v1(cx, cy)
        for gw, gh in sizes:
            for col in range(6):
                for slot in range(3):
                    wx, wy = cell[col * 3 + slot]
                    gx, gy = colonne_x(col, gw), ligne_y(slot, gh)
                    sx = (wx - base["x"]) / base["w"] * gw
                    sy = (wy - base["y"]) / base["h"] * gh
                    if abs(sx - gx) > 0.05 or abs(sy - gy) > 0.05:
                        mismatches.append(("place", col, slot, gw, gh))
                    for zoom in zooms:
                        cam_x, cam_y = gx, gy - 8
                        biais = gw * 0.10 / max(zoom, 1)
                        cam_x += -biais if col <= 2 else biais
                        hx, hy = ecran_hud(gx, gy, cam_x, cam_y, zoom, gw, gh)
                        mx, my = ecran_monde(wx, wy, base, cam_x, cam_y, zoom, gw, gh)
                        if abs(hx - mx) > 0.05 or abs(hy - my) > 0.05:
                            mismatches.append(("zoom", col, slot, zoom, gw))
                    hx, hy = ecran_hud(gx, gy, gw * 0.5, gh * 0.5, 1, gw, gh)
                    mx, my = ecran_monde(wx, wy, base, gw * 0.5, gh * 0.5, 1, gw, gh)
                    if abs(hx - gx) > 0.05 or abs(mx - gx) > 0.05 or abs(hy - gy) > 0.05 or abs(my - gy) > 0.05:
                        mismatches.append(("decision", col, slot, gw))
            for u in (0.0, 0.35, 0.5, 1.0):
                cam_x = (0.12 + 0.76 * u) * gw
                cam_y = 0.48 * gh + math.sin(u * math.pi * 2) * (0.06 * gh)
                for col, slot in ((0, 0), (1, 1), (2, 2), (3, 0), (4, 1), (5, 2)):
                    wx, wy = cell[col * 3 + slot]
                    gx, gy = colonne_x(col, gw), ligne_y(slot, gh)
                    hx, hy = ecran_hud(gx, gy, cam_x, cam_y, 1.55, gw, gh)
                    mx, my = ecran_monde(wx, wy, base, cam_x, cam_y, 1.55, gw, gh)
                    if abs(hx - mx) > 0.05 or abs(hy - my) > 0.05:
                        mismatches.append(("defile", col, slot, u, gw))
            for camp, milieu, ecran, col in (("joueur", 0.21, 0.72, 1), ("ennemi", 0.79, 0.28, 4)):
                zoom = 1.32
                cam_x = (milieu - (ecran - 0.5) / zoom) * gw
                cam_y = 0.50 * gh
                zx, zy = milieu * gw, 0.50 * gh
                hx, hy = ecran_hud(zx, zy, cam_x, cam_y, zoom, gw, gh)
                if abs(hx - ecran * gw) > 0.05 or abs(hy - zy) > 0.05:
                    mismatches.append(("analyse-zone", camp, gw))
                wx, wy = cell[col * 3 + 1]
                gx, gy = colonne_x(col, gw), ligne_y(1, gh)
                hx, hy = ecran_hud(gx, gy, cam_x, cam_y, zoom, gw, gh)
                mx, my = ecran_monde(wx, wy, base, cam_x, cam_y, zoom, gw, gh)
                if abs(hx - mx) > 0.05 or abs(hy - my) > 0.05:
                    mismatches.append(("analyse-monde", camp, gw))
                zoom = 2.15
                decal = gw * 0.13 / zoom
                cam_x = gx - decal if camp == "joueur" else gx + decal
                cam_y = gy - 12
                hx, hy = ecran_hud(gx, gy, cam_x, cam_y, zoom, gw, gh)
                mx, my = ecran_monde(wx, wy, base, cam_x, cam_y, zoom, gw, gh)
                want = (0.5 + 0.13) if camp == "joueur" else (0.5 - 0.13)
                if abs(hx - mx) > 0.05 or abs(hy - my) > 0.05 or abs(hx / gw - want) > 0.01:
                    mismatches.append(("analyse-detail", camp, gw, hx / gw))
    check(len(mismatches) == 0, "placements et zooms identiques au 1vs1")
    if mismatches:
        print("  exemple:", mismatches[:8])


def test_zoom_monde():
    base = {"x": 100.0, "y": 200.0, "w": 1422.0, "h": 800.0}
    gw, gh = 1366.0, 768.0
    vx, vy, vw, vh = vue_monde(base, gw * 0.5, gh * 0.5, 1, gw, gh, False)
    check(abs(vx - 100) < 0.01 and abs(vy - 200) < 0.01, "zoom 1 laisse le cadre")
    check(abs(vw - 1422) < 0.01 and abs(vh - 800) < 0.01, "zoom 1 garde la taille")
    fx, fy = 400.0, 300.0
    wx = base["x"] + fx / gw * base["w"]
    wy = base["y"] + fy / gh * base["h"]
    vx, vy, vw, vh = vue_monde(base, fx, fy, 2, gw, gh, True)
    check(abs((vx + vw * 0.5) - wx) < 0.05, "le zoom centre le point en x")
    check(abs((vy + vh * 0.5) - wy) < 0.05, "le zoom centre le point en y")
    check(abs(vw - base["w"] / 2) < 0.01 and abs(vh - base["h"] / 2) < 0.01, "le zoom divise la vue")


def test_aventure_sources():
    gml = open(os.path.join(ROOT, "scripts", "scr_aventure", "scr_aventure.gml"), encoding="utf-8").read()
    check("function aventure_avancer" in gml, "avancer")
    check("function aventure_collision_tests" in gml, "tests gml")
    check("AVENTURE_BOX_HW 14" in gml and "AVENTURE_BOX_H 18" in gml, "taille de boite")
    check("aventure_collision_tests()" in gml, "tests lances")
    check("creature_ow_appliquer" in gml, "sprites ow")
    check("spr_brys_iddle" in gml and "spr_brys_run_left" in gml and "function aventure_hero_animer" in gml, "sprites aventurier")
    check("function aventure_camera_step" in gml and "AVENTURE_CAM_AHEAD 56" in gml, "camera")
    check("function aventure_camera_poser" in gml and "view_camera[0]" in gml, "camera branchee sur la vue")
    check("function aventure_draw_fond" in gml and "spr_proto_room_floor" in gml, "fond tuile")
    check('av_kind == "equipe"' in gml, "equipe sans collision")
    check("function aventure_suite_placer" in gml and "AVENTURE_SUITE_ECART 56" in gml, "placement de la suite")
    check("aventure_lancer_rencontre(_ctrl)" in gml, "combat quand la place est prise")
    check("function aventure_mise_preparer" in gml and "AVENTURE_MISE_VIT" in gml, "marche visible")
    check("function aventure_combat_sur_place" in gml and "obj_turnBasedController" in gml, "tour par tour sur la carte")
    check("function aventure_combat_draw_monde" in gml and "camera_set_view_size" in gml, "sprites dans la room et vue adaptee")
    check("combat_cam_vue_monde" in gml and "function aventure_cadre_coin" in gml, "la room suit le zoom de combat")
    check("cam_vw" in gml and "view_xview[0]" in gml, "le defilement ne recalcule pas la taille")
    check("room_goto(rm_test_tbRPG)" not in gml, "pas de room noire")
    hud = open(os.path.join(ROOT, "scripts", "scr_combat_hud", "scr_combat_hud.gml"), encoding="utf-8").read()
    utils = open(os.path.join(ROOT, "scripts", "scr_combat_utils", "scr_combat_utils.gml"), encoding="utf-8").read()
    check("aventure_combat_sur_place()" in hud, "le fond fixe ne couvre pas la carte")
    check("function combat_colonne_x" in utils and "function combat_terrain_frac_x" in utils, "fractions du 1vs1")
    check("function aventure_grille_gui" in gml and "combat_colonne_x(_col, _gw)" in gml, "l'aventure reprend ces fractions")
    check("function aventure_placements_comme_1v1" in gml and "AVENTURE_GRILLE_PAS" not in gml, "plus de grille serre")
    check("intro = 48" not in gml and "fondu" not in gml, "pas de fondu")
    data = json.load(open(os.path.join(ROOT, "datafiles", "data", "aventure.json"), encoding="utf-8"))
    check(data["carte"].get("fond") == "spr_proto_room_floor", "fond dans le json")
    check("function aventure_vitesse_sprite" in gml and "15 / _spd" in gml, "quinze images par seconde")
    check("game_get_speed" not in gml, "plus de division par le fps du jeu")
    check("image_speed = 0.18" not in gml, "plus de vitesse inventee")
    check("savoir: {}" in gml and "function aventure_savoir_connu" in gml, "savoir en sauvegarde")
    check('menu = "racine"' in gml and "function aventure_menu_ouvrir_dresseur" in gml, "echap ouvre le menu")
    check("function aventure_dresseur_id" in gml and "global.ow_dresseur = _dr_id" in gml, "le dresseur du combat vient du menu")
    check("function aventure_suite_terrain" in gml and "aventure_suite_terrain(_ctrl)" in gml, "deux creatures suivent")
    check("AVENTURE_VUE_H * 0.25 * (2 + _bi)" not in gml, "le banc ne se place pas derriere")
    check('dresseur: aventure_dresseur_defaut()' in gml, "emplacement avec dresseur")
    check(data.get("dresseur") == "dresseur_test", "dresseur par defaut")
    yy = open(os.path.join(ROOT, "objects", "obj_aventure", "obj_aventure.yy"), encoding="utf-8").read()
    check('"eventNum":2' in yy and '"eventType":3' in yy, "fin de step")
    check("function aventure_ajouter_pris" in gml and 'regle_get("equipe.max"' in gml, "equipe et capture")
    check('type: "sauvage"' in gml, "combat sauvage")
    check("dialogue_lancer" in gml, "dialogue")
    hub = open(os.path.join(ROOT, "objects", "obj_menu_Home", "Create_0.gml"), encoding="utf-8").read()
    check('"Test aventure"' in hub, "entree du hub")
    step = open(os.path.join(ROOT, "objects", "obj_menu_Home", "Step_0.gml"), encoding="utf-8").read()
    check('screen == "aventure"' in step and "case 8:" in step, "ecran du hub")
    data = open(os.path.join(ROOT, "scripts", "scr_creatures_data", "scr_creatures_data.gml"), encoding="utf-8").read()
    check('data_load_json("data/aventure.json")' in data, "data_init")
    yyp = open(os.path.join(ROOT, "test.yyp"), encoding="utf-8").read()
    check("obj_aventure" in yyp and "rm_aventure" in yyp and "scr_aventure" in yyp, "projet")
    nav = open(os.path.join(ROOT, "tools", "lonk_engine", "core.js"), encoding="utf-8").read()
    check('id: "registre"' in nav and "aventure.json" in nav, "page engine")
    check("18-aventure.md" in open(os.path.join(ROOT, "docs", "README.md"), encoding="utf-8").read(), "index doc")


def test_souris_cooldown():
    r, c = souris_avancer(0, False, True, False, 16)
    check(r == 30000 and not c, "touche sans bouger : 30s")
    r, c = souris_avancer(30000, False, False, True, 16)
    check(r == 2000 and c, "la souris qui bouge passe a 2s")
    r, c = souris_avancer(2000, True, False, True, 500)
    check(r == 1500 and c, "bouger encore ne relance pas")
    r, c = souris_avancer(1500, True, True, False, 16)
    check(r == 30000 and not c, "nouvelle touche : 30s")
    r, c = souris_avancer(100, True, False, False, 100)
    check(r == 0 and not c, "fin du cooldown")
    arm, out = quitte_scope(False, False)
    check(not arm and not out, "dehors sans etre entre")
    arm, out = quitte_scope(False, True)
    check(arm and not out, "entrer arme le scope")
    arm, out = quitte_scope(True, False)
    check(out and not arm, "sortir du scope quitte")


def prog_stat(base, niveau, pt, pe, nature, est_pv, niveau_min=1, niveau_max=100, pt_max=15, pe_max=15):
    niv = min(niveau_max, max(niveau_min, int(niveau)))
    ptv = min(pt_max, max(0, int(pt)))
    pev = min(pe_max, max(0, int(pe)))
    inner = (2 * base + ptv + pev // 4) * niv / 100
    if est_pv:
        return int(inner) + niv + 10
    nat = nature if nature > 0 else 1
    return int((int(inner) + 5) * nat)


def xp_total(niveau, coeff):
    n = int(niveau)
    if n <= 1:
        return 0
    if isinstance(coeff, str):
        n3 = n * n * n
        if coeff == "rapide":
            return (4 * n3) // 5
        if coeff == "lente":
            return (5 * n3) // 4
        if coeff == "moyenne_lente":
            return max(0, int((6 * n3) / 5 - 15 * n * n + 100 * n - 140))
        if coeff == "erratique":
            if n < 50:
                return int(n3 * (100 - n) / 50)
            if n < 68:
                return int(n3 * (150 - n) / 100)
            if n < 98:
                return int(n3 * ((1911 - 10 * n) // 3) / 500)
            return int(n3 * (160 - n) / 100)
        if coeff == "fluctuante":
            if n < 15:
                return int(n3 * (((n + 1) // 3) + 24) / 50)
            if n < 36:
                return int(n3 * (n + 14) / 50)
            return int(n3 * ((n // 2) + 32) / 50)
        return n3
    return int(coeff * n * n * n)


def xp_montant(base, niveau_cible, niveau_vainqueur, bonus):
    t = 1.5 if bonus else 1
    brut = (base * niveau_cible * t) / 7
    a = ((2 * niveau_cible + 10) / (niveau_cible + niveau_vainqueur + 10)) ** 2.5
    return int(brut * a)


def test_progression():
    check(prog_stat(50, 50, 0, 0, 1, False) == 55, "stat niveau 50")
    check(prog_stat(50, 50, 0, 0, 1, True) == 110, "pv niveau 50")
    check(prog_stat(50, 100, 15, 15, 1.1, False) == 135, "stat PT PE nature")
    check(xp_total(2, 1) - xp_total(1, 1) == 8, "xp 1 → 2")
    check(xp_total(51, 1) - xp_total(50, 1) == 7651, "xp 50 → 51")
    check(xp_total(100, "rapide") == 800000, "courbe rapide")
    check(xp_total(100, "moyenne_rapide") == 1000000, "courbe moyenne rapide")
    check(xp_total(100, "moyenne_lente") == 1059860, "courbe moyenne lente")
    check(xp_total(100, "lente") == 1250000, "courbe lente")
    check(xp_total(100, "erratique") == 600000, "courbe erratique")
    check(xp_total(100, "fluctuante") == 1640000, "courbe fluctuante")
    check(xp_montant(64, 5, 5, False) == 45, "xp sans ecart")
    gml = open(os.path.join(ROOT, "scripts", "scr_progression", "scr_progression.gml"), encoding="utf-8").read()
    check("function prog_stat" in gml and "(2 * _base + _ptv + floor(_pev / 4))" in gml, "formule gml")
    check("function progression_generer" in gml and "progression_pt_stable" not in gml, "tirage par creature")
    check("function progression_xp_montant" in gml and "function progression_xp_moyenne" in gml and "function progression_arrimer" in gml, "xp moyenne du dresseur")
    check("pe: progression_jauge_copier" in gml and "pe: progression_jauge_tirer" not in gml, "pe a zero")
    check("function progression_apprendre_objet" in gml and "function progression_apprendre_franchir" in gml, "coups par niveau ou objet")
    check("function progression_evo_dessiner" in gml and "function progression_doit_evoluer" in gml, "animation et seuil")
    av = open(os.path.join(ROOT, "scripts", "scr_aventure", "scr_aventure.gml"), encoding="utf-8").read()
    check("function aventure_fiche_menu" in av and "function aventure_poser_generation" in av, "fiche equipe")
    check("function aventure_individu_creer" in av and 'return "deja"' not in av, "plusieurs exemplaires")
    check("function aventure_dresseur_panneau" in av and "admin_niveau" in av and "Équipe" in av, "xp du dresseur et admin")
    an = open(os.path.join(ROOT, "scripts", "scr_combat_analyse", "scr_combat_analyse.gml"), encoding="utf-8").read()
    check("XP dresseur" not in an and 'object_index == obj_dresseur' in an and "fiche_xp" in an, "xp sur le dresseur")
    check("progression_file" in gml and "prog_uid" in gml, "file des individus")
    evo = open(os.path.join(ROOT, "tools", "lonk_engine", "evolution-studio.js"), encoding="utf-8").read()
    check("Tirer un exemple" in evo and "Relancer les PT" not in evo, "exemple sans ecrire l espece")
    check("erratique" in evo and "fluctuante" in evo and "xp_base" in evo, "six courbes et xp de base")
    check("Capacités apprises" in evo and "Ajouter un coup" in evo and "const pe =" in evo and "sac(this.peMax())" not in evo, "apprentissage et pe a zero")
    ciblage = open(os.path.join(ROOT, "objects", "obj_menu_ciblage", "Step_0.gml"), encoding="utf-8").read()
    check("combat_clic_vise" in ciblage and "combat_clic_vise" in an and "analyse_clic_vise" in an, "clic de visee sans analyse")
    menu = open(os.path.join(ROOT, "scripts", "scr_combat_menu", "scr_combat_menu.gml"), encoding="utf-8").read()
    check('combat_menu_ajouter(_items, "passer"' in menu and 'combat_read_terminer_bonus(_combat, true)' in menu, "passer pendant la read")
    check("function resume_plein_ecran_dessiner" in menu and "function combat_menu_resume_pack" in menu and "function resume_jauge_lire" in menu, "resume plein ecran")
    check('menu == "resume"' in av and "function aventure_resume_pack" in av and "function aventure_resume_step" in av, "resume aventure")
    lien = open(os.path.join(ROOT, "scripts", "scr_combat_lien", "scr_combat_lien.gml"), encoding="utf-8").read()
    check("function combat_read_points_a_stacker" in lien, "empile les points")
    nav = open(os.path.join(ROOT, "tools", "lonk_engine", "core.js"), encoding="utf-8").read()
    check('id: "evolution"' in nav and "EvolutionStudio.render" in nav, "page evolution")
    check("scr_progression" in open(os.path.join(ROOT, "test.yyp"), encoding="utf-8").read(), "script dans le projet")
    talents = open(os.path.join(ROOT, "datafiles", "data", "talents.json"), encoding="utf-8").read()
    reg = open(os.path.join(ROOT, "datafiles", "data", "effects_registry.json"), encoding="utf-8").read()
    fx = open(os.path.join(ROOT, "scripts", "scr_effects", "scr_effects.gml"), encoding="utf-8").read()
    macros = open(os.path.join(ROOT, "scripts", "macros", "macros.gml"), encoding="utf-8").read()
    tglm = open(os.path.join(ROOT, "scripts", "scr_talents", "scr_talents.gml"), encoding="utf-8").read()
    res = open(os.path.join(ROOT, "scripts", "scr_combat_resolution", "scr_combat_resolution.gml"), encoding="utf-8").read()
    check('"beni_des_dieux"' in talents and '"ON_BOOST"' in talents and '"multiplier_boost"' in talents, "talent beni des dieux")
    check('"ON_BOOST"' in reg and '"multiplier_boost"' in reg and '"stat_toute"' in reg, "registre du palier")
    check('case "multiplier_boost"' in fx, "action multiplier boost")
    check("ON_BOOST" in macros and 'case "ON_BOOST"' in tglm and "COMBAT_HOOK.ON_BOOST" in res, "hook on boost")
    eb = open(os.path.join(ROOT, "tools", "lonk_engine", "effect-builder.js"), encoding="utf-8").read()
    check('case "stat_toute"' in eb, "choix toutes les stats")
    check("entry-modes" in nav and "listMode" in nav and "groupEntries" in nav, "listes classees")
    creatures = open(os.path.join(ROOT, "datafiles", "data", "creatures.json"), encoding="utf-8").read()
    moves = open(os.path.join(ROOT, "datafiles", "data", "moves.json"), encoding="utf-8").read()
    status = open(os.path.join(ROOT, "datafiles", "data", "status.json"), encoding="utf-8").read()
    terrain = open(os.path.join(ROOT, "datafiles", "data", "terrain.json"), encoding="utf-8").read()
    check('"gourmandise"' in creatures and '"ange"' in creatures and '"kraken"' in creatures and '"vampire_sylvain"' in creatures and '"poupee_vaudou"' in creatures, "cinq creatures de la fiche")
    check('"beni_des_dieux"' in creatures and '"double_attaque"' in talents and '"hemophage"' in talents and '"vaudou"' in talents, "talents de la fiche")
    check('"larcin"' in moves and '"festin_clos"' in moves and '"malefice"' in moves and '"benediction"' in moves and '"sceau_celeste"' in moves, "coups gourmandise et ange")
    check('"etau"' in moves and '"purge"' in moves and '"seve"' in moves and '"riposte"' in moves and '"invocation_lunaire"' in moves and '"aiguille"' in moves, "coups kraken vampire poupee")
    check('"ON_MOVE"' in reg and '"soin_sur_degats"' in reg and '"voler_boost"' in reg and '"annuler_coup"' in reg and '"coup_precedent"' in reg and '"en_face"' in reg and '"meme_deplacement"' in reg, "registre de la fiche")
    check('case "soin_sur_degats"' in fx and 'case "voler_boost"' in fx and 'case "annuler_coup"' in fx and 'case "meme_deplacement"' in fx and "function effects_voler_palier" in fx, "actions de la fiche")
    check("ON_MOVE" in macros and 'case "ON_MOVE"' in tglm and "COMBAT_HOOK.ON_MOVE" in res and "function combat_appliquer_contre" in open(os.path.join(ROOT, "scripts", "scr_combat_status", "scr_combat_status.gml"), encoding="utf-8").read(), "hook deplacement et contre")
    check('"intouchable"' in status and '"annule_degats"' in status and '"contre_pct"' in status and '"benediction"' in status, "statuts intouchable contre benediction")
    check('"Belialuin"' in moves and "annule_immunites" in terrain and "poser_si_type" in terrain and "immunite_types" in terrain, "terrains de la fiche")
    check('"belialuine"' not in terrain and '"belialuine"' not in moves, "plus de zone vide belialuine")
    zone = open(os.path.join(ROOT, "scripts", "scr_combat_terrain", "scr_combat_terrain.gml"), encoding="utf-8").read()
    check("function combat_terrain_affinite" in zone and "function combat_terrain_poser_entrees" in zone and "function combat_terrain_soins" in zone, "regles de terrain")
    check("terrain_regles" in open(os.path.join(ROOT, "tools", "lonk_engine", "inspector.js"), encoding="utf-8").read(), "formulaire terrain")
    check('case "stat_vol"' in eb, "choix du palier vole")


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
    test_analyse()
    test_souris_cooldown()
    test_aventure_collisions()
    test_aventure_suite()
    test_aventure_mise()
    test_zoom_monde()
    test_placements_1v1()
    test_aventure_sources()
    test_progression()
    if FAILS:
        print(f"{FAILS} test(s) failed")
        sys.exit(1)
    print("All menu tests passed.")
