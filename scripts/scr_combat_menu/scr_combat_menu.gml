// ================================================
// scr_combat_menu — menu de planification (une seule UI)
// voir docs/15-points-action-read.md — la fiche d'un coup montre la description et les effets (statut, terrain), docs/03-combat.md
//
// Deux colonnes qui ne se recouvrent pas, collées à la créature du tour
// (joueur : à gauche du sprite, ennemi : à droite) :
//   racine = actions (toujours cliquables, sauf fenêtre modale)
//   page   = équipe, résumé…
// Page Capacités : seule la liste des coups + Retour (la colonne d'avant est masquée).
// Page Déplacement : pas de boutons sur les cases. Cercles sur la grille, Annuler en bas.
// Page Résumé : plein écran (talent, capacités, et leurs descriptions).
// Le survol est recalculé chaque frame. Entrée valide la sélection clavier.
// Un clic valide le bouton sous le curseur. Échap recule d'une page.
// Le ciblage (obj_menu_ciblage) reste à part : visée sur la grille.
// Souris en jeu : après une touche ou la manette, elle se tait 30 s
// si elle ne bouge pas, 2 s dès qu'elle bouge (jeu_souris_avancer).
// ================================================

/// @description Touche ou bouton / stick de manette, pas la souris.
function jeu_souris_device_presse() {
    if (keyboard_check_pressed(vk_anykey)) return true;
    if (!variable_global_exists("jeu_souris_stick")) global.jeu_souris_stick = false;
    var _btn = false;
    var _stick = false;
    var _pads = gamepad_get_device_count();
    for (var i = 0; i < _pads; i++) {
        if (!gamepad_is_connected(i)) continue;
        var _btns = [
            gp_face1, gp_face2, gp_face3, gp_face4,
            gp_shoulderl, gp_shoulderr, gp_shoulderlb, gp_shoulderrb,
            gp_start, gp_select, gp_padu, gp_padd, gp_padl, gp_padr,
            gp_stickl, gp_stickr
        ];
        for (var b = 0; b < array_length(_btns); b++) {
            if (gamepad_button_check_pressed(i, _btns[b])) _btn = true;
        }
        if (abs(gamepad_axis_value(i, gp_axislh)) > 0.45
        || abs(gamepad_axis_value(i, gp_axislv)) > 0.45
        || abs(gamepad_axis_value(i, gp_axisrh)) > 0.45
        || abs(gamepad_axis_value(i, gp_axisrv)) > 0.45) _stick = true;
    }
    var _edge = _stick && !global.jeu_souris_stick;
    global.jeu_souris_stick = _stick;
    return _btn || _edge;
}

/// @description Cooldown souris. _device = touche ou manette. _bouge = la souris a bougé. _dt en ms.
function jeu_souris_avancer(_reste, _court, _device, _bouge, _dt) {
    if (_device) {
        if (_bouge) return { reste: 2000, court: true };
        return { reste: 30000, court: false };
    }
    if (_reste <= 0) return { reste: 0, court: false };
    if (_bouge && !_court) return { reste: 2000, court: true };
    var _r = _reste - _dt;
    if (_r <= 0) return { reste: 0, court: false };
    return { reste: _r, court: _court };
}

function jeu_souris_tick() {
    if (variable_global_exists("jeu_souris_ms") && global.jeu_souris_ms == current_time) return;
    global.jeu_souris_ms = current_time;
    if (!variable_global_exists("jeu_souris_reste")) global.jeu_souris_reste = 0;
    if (!variable_global_exists("jeu_souris_court")) global.jeu_souris_court = false;
    var _mx = device_mouse_x_to_gui(0);
    var _my = device_mouse_y_to_gui(0);
    if (!variable_global_exists("jeu_souris_x") || !variable_global_exists("jeu_souris_y")) {
        global.jeu_souris_x = _mx;
        global.jeu_souris_y = _my;
    }
    var _bouge = point_distance(_mx, _my, global.jeu_souris_x, global.jeu_souris_y) > 4;
    global.jeu_souris_x = _mx;
    global.jeu_souris_y = _my;
    var _dt = delta_time / 1000;
    if (_dt < 0) _dt = 0;
    if (_dt > 100) _dt = 100;
    var _e = jeu_souris_avancer(global.jeu_souris_reste, global.jeu_souris_court, jeu_souris_device_presse(), _bouge, _dt);
    global.jeu_souris_reste = _e.reste;
    global.jeu_souris_court = _e.court;
}

function jeu_souris_prete() {
    if (!variable_global_exists("jeu_souris_reste")) return true;
    return global.jeu_souris_reste <= 0;
}

function jeu_souris_relacher() {
    global.jeu_souris_reste = 0;
    global.jeu_souris_court = false;
}

/// @description Le hub et le combat sur mesure gardent la souris. Le combat et l'overworld suivent le cooldown.
function jeu_souris_menu_ok() {
    if (instance_exists(obj_menu_Home) || instance_exists(obj_menu_tb_libre)) return true;
    return jeu_souris_prete();
}

function combat_menu_modele() {
    // Tailles fixes. La position réelle est combat_menu_ancrer (à côté de la créature du tour).
    // page_x = x + w + 16 : les deux colonnes ne se touchent pas.
    return { x: 16, y: 64, w: 220, h: 40, gap: 6, page_x: 252 };
}

/// @description Colle les colonnes au sprite. Joueur : menu à gauche. Ennemi : menu à droite.
function combat_menu_ancrer(_sx, _sy, _camp, _gw, _gh, _nr, _np) {
    var _m = combat_menu_modele();
    var _n = max(max(_nr, _np), 1);
    var _span = _n * (_m.h + _m.gap) - _m.gap;
    var _cols = (_np > 0) ? 2 : 1;
    var _block = _cols * _m.w + (_cols - 1) * 16;
    var _marge = 72;
    var _x = (_camp == "ennemi") ? (_sx + _marge) : (_sx - _marge - _block);
    var _y = _sy - _span * 0.28;
    if (_x < 12) _x = 12;
    if (_x + _block > _gw - 12) _x = max(12, _gw - 12 - _block);
    var _ymax = _gh - 88 - _span;
    if (_ymax < 44) _ymax = 44;
    if (_y < 44) _y = 44;
    if (_y > _ymax) _y = _ymax;
    return { x: _x, y: _y, page_x: _x + _m.w + 16, w: _m.w, h: _m.h, gap: _m.gap };
}

/// @description Position écran de la créature qui choisit (après la caméra).
function combat_menu_acteur_ecran(_combat) {
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _a = noone;
    if (instance_exists(_combat)) _a = _combat.combat_get_acteur_planification();
    if (!instance_exists(_a)) return { x: _gw * 0.62, y: _gh * 0.5, camp: "joueur" };
    var _p = combat_cam_acteur_pos(_a);
    var _t = combat_cam_transform_pos(_p.x, _p.y);
    var _camp = get_actor_team(_a);
    if (_camp != "ennemi") _camp = "joueur";
    return { x: _t.x, y: _t.y, camp: _camp };
}

function combat_menu_page_modale(_page) {
    return _page == "avertissement" || _page == "switch_ko" || _page == "capacites";
}

function combat_menu_rects_colonne(_x, _y, _n, _w, _h, _gap) {
    var _a = [];
    for (var i = 0; i < _n; i++) {
        var _y1 = _y + i * (_h + _gap);
        array_push(_a, { x1: _x, y1: _y1, x2: _x + _w, y2: _y1 + _h });
    }
    return _a;
}

function combat_menu_rects_ligne(_x, _y, _n, _w, _h, _gap) {
    var _a = [];
    for (var i = 0; i < _n; i++) {
        var _x1 = _x + i * (_w + _gap);
        array_push(_a, { x1: _x1, y1: _y, x2: _x1 + _w, y2: _y + _h });
    }
    return _a;
}

/// @description Premier rectangle qui contient le point. -1 si aucun. Bords inclus.
function combat_menu_hit(_rects, _mx, _my) {
    for (var i = 0; i < array_length(_rects); i++) {
        var _r = _rects[i];
        if (_mx >= _r.x1 && _mx <= _r.x2 && _my >= _r.y1 && _my <= _r.y2) return i;
    }
    return -1;
}

function combat_menu_rects_separent(_a, _b) {
    for (var i = 0; i < array_length(_a); i++) {
        for (var j = 0; j < array_length(_b); j++) {
            var _A = _a[i];
            var _B = _b[j];
            var _sep = (_A.x2 < _B.x1 || _B.x2 < _A.x1 || _A.y2 < _B.y1 || _B.y2 < _A.y1);
            if (!_sep) return false;
        }
    }
    return true;
}

/// @description Rectangles réels du menu. Même fonction pour le clic et le dessin.
///              Sans ancre, position historique (tests). Avec ancre, à côté de la créature.
function combat_menu_layout(_page, _nr, _np, _gw, _gh = 720, _ox = undefined, _oy = undefined, _opx = undefined) {
    var _m = combat_menu_modele();
    var _x = _m.x;
    var _y = _m.y;
    var _px = _m.page_x;
    if (!is_undefined(_ox)) {
        _x = _ox;
        if (!is_undefined(_oy)) _y = _oy;
        _px = is_undefined(_opx) ? (_x + _m.w + 16) : _opx;
    }
    var _modale = combat_menu_page_modale(_page);
    var _root = [];
    if (!_modale) _root = combat_menu_rects_colonne(_x, _y, _nr, _m.w, _m.h, _m.gap);
    var _page_rects = [];
    if (_np > 0) {
        if (_page == "avertissement") {
            var _total = _np * _m.w + (_np - 1) * _m.gap;
            var _ax = (_gw - _total) * 0.5;
            var _ay = _gh * 0.55;
            _page_rects = combat_menu_rects_ligne(_ax, _ay, _np, _m.w, _m.h, _m.gap);
        } else if (_modale) {
            _page_rects = combat_menu_rects_colonne(_x, _y, _np, _m.w, _m.h, _m.gap);
        } else {
            _page_rects = combat_menu_rects_colonne(_px, _y, _np, _m.w, _m.h, _m.gap);
        }
    }
    return { root: _root, page: _page_rects, x: _x, y: _y, page_x: _px };
}

/// @description "page" ouvre une colonne. "direct" confirme. "valider_read" fige la prédiction.
function combat_menu_effet_racine(_read_etat, _id) {
    if (_read_etat == "cible") return "choisir_cible";
    if (_read_etat == "prediction") return "valider_read";
    if (_id == "capacites" || _id == "deplacement" || _id == "changer") return "page";
    return "direct";
}

/// @description Où Échap emmène. "intention" = annuler la dernière action planifiée.
function combat_menu_echap(_page) {
    if (_page == "switch_ko") return "bloquer";
    if (_page == "avertissement") return "annuler";
    if (_page == "resume") return "actions";
    if (_page == "actions") return "creatures";
    if (_page != "") return "racine";
    return "intention";
}

function combat_menu_index_pas(_i, _n, _plus) {
    if (_n <= 0) return 0;
    if (_plus) return (_i + 1) mod _n;
    return (_i - 1 + _n) mod _n;
}

/// @description Flèches. _horiz = Oui/Non côte à côte. Une modale ne laisse pas quitter la liste.
function combat_menu_nav(_focus, _ir, _ip, _nr, _np, _dir, _modale, _horiz) {
    var focus = _modale ? "page" : _focus;
    var ir = _ir;
    var ip = _ip;
    var _vertical = (_dir == "up" || _dir == "down");
    var _horizontal = (_dir == "left" || _dir == "right");
    if (_modale) {
        if (_horiz && _horizontal) ip = combat_menu_index_pas(ip, _np, _dir == "right");
        else if (!_horiz && _vertical) ip = combat_menu_index_pas(ip, _np, _dir == "down");
        return { focus: "page", i_racine: ir, i_page: ip };
    }
    if (_horizontal) {
        if (_dir == "left" && focus == "page") focus = "racine";
        else if (_dir == "right" && focus == "racine" && _np > 0) focus = "page";
        return { focus: focus, i_racine: ir, i_page: ip };
    }
    if (_vertical) {
        if (focus == "page") ip = combat_menu_index_pas(ip, _np, _dir == "down");
        else ir = combat_menu_index_pas(ir, _nr, _dir == "down");
    }
    return { focus: focus, i_racine: ir, i_page: ip };
}

/// @description La souris ne vole la sélection que lorsqu'elle ENTRE sur un bouton.
/// Un curseur immobile laisse le clavier bouger. Le survol visuel, lui, est chaque frame.
function combat_menu_sync_souris(_hit_r, _hit_p, _prev_r, _prev_p, _focus, _ir, _ip) {
    var focus = _focus;
    var ir = _ir;
    var ip = _ip;
    if (_hit_p >= 0 && _hit_p != _prev_p) {
        focus = "page";
        ip = _hit_p;
    } else if (_hit_r >= 0 && _hit_r != _prev_r) {
        focus = "racine";
        ir = _hit_r;
    }
    return { focus: focus, i_racine: ir, i_page: ip };
}

function combat_menu_clamp_index(_i, _n) {
    if (_n <= 0) return 0;
    if (_i < 0) return 0;
    if (_i >= _n) return _n - 1;
    return _i;
}

function combat_menu_texte(_s) {
    if (is_string(_s)) return _s;
    if (is_real(_s)) return string(_s);
    if (!is_struct(_s)) return "";
    var _l = "fr";
    if (variable_global_exists("langue") && is_string(global.langue) && global.langue != "") _l = global.langue;
    if (variable_struct_exists(_s, _l)) {
        var _t = _s[$ _l];
        if (is_string(_t) && _t != "") return _t;
    }
    var _cles = ["fr", "eng", "jap"];
    for (var i = 0; i < array_length(_cles); i++) {
        if (!variable_struct_exists(_s, _cles[i])) continue;
        var _u = _s[$ _cles[i]];
        if (is_string(_u) && _u != "") return _u;
    }
    return "";
}

function combat_menu_item(_id, _texte, _enabled = true, _extra = undefined, _teinte = -1) {
    if (_teinte < 0) _teinte = c_white;
    return { id: _id, texte: _texte, enabled: _enabled, extra: _extra, teinte: _teinte };
}

function combat_menu_champ(_obj, _key, _def) {
    if (is_struct(_obj)) {
        if (variable_struct_exists(_obj, _key)) return _obj[$ _key];
        return _def;
    }
    if (instance_exists(_obj) && variable_instance_exists(_obj, _key)) return variable_instance_get(_obj, _key);
    return _def;
}

function combat_menu_label_case(_case) {
    var _labels = ["G Soi", "C Soi", "D Soi", "G Ennemi", "C Ennemi", "D Ennemi"];
    if (_case < 0 || _case >= array_length(_labels)) return "?";
    return _labels[_case];
}

function combat_menu_libelle_cout(_texte, _cout, _montrer) {
    var _s = combat_menu_texte(_texte);
    if (_montrer && _cout > 0) _s += "  · " + string(_cout);
    return _s;
}

function combat_menu_camp(_combat) {
    var _a = _combat.combat_get_acteur_planification();
    if (instance_exists(_a)) {
        var _c = get_actor_team(_a);
        if (_c != "") return _c;
    }
    return _combat.tour_actuel;
}

/// @description Slot terrain de l'acteur qui planifie (marche en file globale et en séquence).
function combat_menu_slot_courant(_combat) {
    var _a = _combat.combat_get_acteur_planification();
    var _camp = combat_menu_camp(_combat);
    for (var i = 0; i < _combat.nb_actives; i++) {
        if (combat_get_creature(_camp, i) == _a) return i;
    }
    return 0;
}

function combat_menu_est_prevu(_combat, _camp, _idx) {
    var _arr = (_camp == "joueur") ? _combat.actions_joueur : _combat.actions_ennemi;
    for (var j = 0; j < array_length(_arr); j++) {
        var _a = _arr[j];
        if (_a.type_action == "switch" && is_struct(_a.data) && _a.data.in_index == _idx) return true;
    }
    return false;
}

function combat_menu_ouvrir(_combat, _page) {
    _combat.menu_page = _page;
    _combat.menu_focus = "page";
    _combat.menu_i_page = 0;
    _combat.menu_hit_page = -1;
    _combat.actif = true;
}

/// @description Les anciens objets menu (liste de bouton_parent) ne reçoivent plus la souris.
function combat_menu_geler_anciens(_combat) {
    if (!variable_instance_exists(_combat, "menu_capacites")) return;
    var _ms = [
        _combat.menu_capacites, _combat.menu_deplacement, _combat.menu_creatures,
        _combat.menu_resume, _combat.menu_avertissement
    ];
    for (var i = 0; i < array_length(_ms); i++) {
        if (!instance_exists(_ms[i])) continue;
        _ms[i].actif = false;
        _ms[i].depth = 0;
    }
    if (instance_exists(_combat.menu_creatures) && variable_instance_exists(_combat.menu_creatures, "menu_actions")) {
        var _ma = _combat.menu_creatures.menu_actions;
        if (instance_exists(_ma)) {
            _ma.actif = false;
            _ma.depth = 0;
            if (variable_instance_exists(_ma, "menu_resume") && instance_exists(_ma.menu_resume)) {
                _ma.menu_resume.actif = false;
                _ma.menu_resume.depth = 0;
            }
        }
    }
}

/// @description Ajoute un bouton racine. Le coût s'affiche si _montrer_cout et _type != "".
function combat_menu_ajouter(_items, _id, _texte, _acteur, _type, _montrer_cout) {
    var _cout = 0;
    if (_montrer_cout && _type != "" && instance_exists(_acteur)) _cout = combat_pa_cout(_acteur, _type, {});
    array_push(_items, combat_menu_item(_id, combat_menu_libelle_cout(_texte, _cout, _montrer_cout), true, undefined));
}

function combat_menu_items_racine(_combat) {
    var _acteur = _combat.combat_get_acteur_planification();
    var _dr = combat_acteur_est_dresseur(_acteur);
    var _etat = _combat.read_etat;
    var _cout_ok = (_etat == "" || _etat == "bonus");
    var _items = [];

    if (_etat == "cible") {
        var _cs = instance_exists(_acteur) ? combat_read_cibles_possibles(_acteur) : [];
        for (var i = 0; i < array_length(_cs); i++) {
            var _nm = combat_menu_champ(_cs[i], "name", "?");
            array_push(_items, combat_menu_item("read_cible", {
                fr: "Read : " + combat_menu_texte(_nm),
                eng: "Read: " + combat_menu_texte(_nm),
                jap: "よみ : " + combat_menu_texte(_nm)
            }, true, _cs[i]));
        }
        return _items;
    }
    if (_etat == "prediction") {
        combat_menu_ajouter(_items, "capacites",   { fr: "Capacités",   eng: "Abilities", jap: "わざ" }, _acteur, "", _cout_ok);
        combat_menu_ajouter(_items, "deplacement", { fr: "Déplacement", eng: "Move",      jap: "いどう" }, _acteur, "", _cout_ok);
        combat_menu_ajouter(_items, "changer",     { fr: "Changer",     eng: "Switch",    jap: "こうたい" }, _acteur, "", _cout_ok);
        combat_menu_ajouter(_items, "passer",      { fr: "Passer",      eng: "Pass",      jap: "パス" }, _acteur, "", false);
        return _items;
    }
    if (_etat == "bonus") {
        combat_menu_ajouter(_items, "capacites",   { fr: "Capacités",   eng: "Abilities", jap: "わざ" }, _acteur, "capacite", _cout_ok);
        combat_menu_ajouter(_items, "deplacement", { fr: "Déplacement", eng: "Move",      jap: "いどう" }, _acteur, "deplacement", _cout_ok);
        combat_menu_ajouter(_items, "passer",      { fr: "Passer",      eng: "Pass",      jap: "パス" }, _acteur, "passer", false);
        combat_menu_ajouter(_items, "terminer",    { fr: "Terminer",    eng: "Done",      jap: "おわり" }, _acteur, "", _cout_ok);
        return _items;
    }

    combat_menu_ajouter(_items, "capacites",   { fr: "Capacités",   eng: "Abilities", jap: "わざ" }, _acteur, "capacite", _cout_ok);
    combat_menu_ajouter(_items, "deplacement", { fr: "Déplacement", eng: "Move",      jap: "いどう" }, _acteur, "deplacement", _cout_ok);
    if (!_dr) combat_menu_ajouter(_items, "changer", { fr: "Changer", eng: "Switch", jap: "こうたい" }, _acteur, "switch", _cout_ok);
    if (_combat.type_combat == "sauvage") {
        combat_menu_ajouter(_items, "capturer", { fr: "Capturer", eng: "Catch", jap: "つかまえる" }, _acteur, "capture", _cout_ok);
    }
    if (_dr && combat_read_actif() && instance_exists(_acteur) && array_length(combat_read_cibles_possibles(_acteur)) > 0) {
        combat_menu_ajouter(_items, "read", { fr: "Read", eng: "Read", jap: "よみ" }, _acteur, "read", _cout_ok);
    }
    if (combat_pa_actif()) combat_menu_ajouter(_items, "passer", { fr: "Passer", eng: "Pass", jap: "パス" }, _acteur, "passer", _cout_ok);
    return _items;
}

function combat_menu_items_page(_combat) {
    var _page = _combat.menu_page;
    var _items = [];
    var _retour = { fr: "< Retour", eng: "< Back", jap: "もどる" };
    _combat.menu_note = "";

    if (_page == "capacites") {
        var _act = _combat.combat_get_acteur_planification();
        if (instance_exists(_act) && variable_instance_exists(_act, "move_pool_act")) {
            for (var i = 0; i < array_length(_act.move_pool_act); i++) {
                var _mv = _act.move_pool_act[i];
                array_push(_items, combat_menu_item("move", combat_menu_texte(combat_menu_champ(_mv, "nom", "?")), true, i));
            }
        }
        array_push(_items, combat_menu_item("retour", _retour, true, undefined));
        return _items;
    }

    if (_page == "deplacement") {
        var _info = get_acteur_actuel(_combat);
        var _poss = get_cases_deplacements_possibles(_info.case_);
        for (var d = 0; d < array_length(_poss); d++) {
            array_push(_items, combat_menu_item("case", combat_menu_label_case(_poss[d]), true, _poss[d]));
        }
        array_push(_items, combat_menu_item("retour", { fr: "Annuler", eng: "Cancel", jap: "キャンセル" }, true, undefined));
        return _items;
    }

    if (_page == "creatures" || _page == "switch_ko") {
        var _camp = combat_menu_camp(_combat);
        var _eq = (_camp == "joueur") ? _combat.equipe_joueur : _combat.equipe_ennemi;
        if (_eq == noone || !variable_instance_exists(_eq, "creatures")) {
            if (_page == "switch_ko") array_push(_items, combat_menu_item("passer_ko", { fr: "Passer", eng: "Pass", jap: "パス" }, true, undefined));
            else array_push(_items, combat_menu_item("retour", _retour, true, undefined));
            return _items;
        }
        var _nb = array_length(_eq.creatures);
        var _from = (_page == "switch_ko") ? _combat.nb_actives : 0;
        for (var c = _from; c < _nb; c++) {
            var _cr = _eq.creatures[c];
            if (_page == "switch_ko" && !combat_acteur_est_vivant(_cr)) continue;
            var _nom = combat_menu_texte(combat_menu_champ(_cr, "name", "?"));
            var _teinte = c_white;
            if (_page == "creatures") {
                if (c < _combat.nb_actives) {
                    _nom += "  · terrain";
                    _teinte = c_ltgray;
                } else if (!combat_acteur_est_vivant(_cr)) {
                    _nom += "  · KO";
                    _teinte = c_gray;
                } else if (combat_menu_est_prevu(_combat, _camp, c)) {
                    _nom += "  · prévu";
                    _teinte = c_red;
                } else {
                    _nom += "  · banc";
                }
            }
            var _cid = (_page == "switch_ko") ? "ko" : "crea";
            array_push(_items, combat_menu_item(_cid, _nom, true, c, _teinte));
        }
        if (_page == "switch_ko" && array_length(_items) == 0) {
            array_push(_items, combat_menu_item("passer_ko", { fr: "Passer", eng: "Pass", jap: "パス" }, true, undefined));
        }
        if (_page == "creatures") array_push(_items, combat_menu_item("retour", _retour, true, undefined));
        return _items;
    }

    if (_page == "actions") {
        var _camp_a = combat_menu_camp(_combat);
        var _eq_a = (_camp_a == "joueur") ? _combat.equipe_joueur : _combat.equipe_ennemi;
        var _idx = _combat.menu_creature_index;
        var _crea = noone;
        if (_eq_a != noone && _idx >= 0 && _idx < array_length(_eq_a.creatures)) _crea = _eq_a.creatures[_idx];
        var _act_now = _combat.combat_get_acteur_planification();
        var _sur_terrain = (_idx < _combat.nb_actives);
        var _prevu = combat_menu_est_prevu(_combat, _camp_a, _idx);
        var _peut = !combat_acteur_est_dresseur(_act_now) && !_sur_terrain && !_prevu;
        if (_peut) array_push(_items, combat_menu_item("switch", { fr: "Switch", eng: "Switch", jap: "交代" }, true, _idx));
        array_push(_items, combat_menu_item("resume", { fr: "Résumé", eng: "Summary", jap: "まとめ" }, true, _idx));
        array_push(_items, combat_menu_item("retour", _retour, true, undefined));
        if (_sur_terrain) _combat.menu_note = "Sur le terrain — résumé seulement";
        else if (_prevu) _combat.menu_note = "Déjà prévu ce tour";
        else if (!combat_acteur_est_vivant(_crea)) _combat.menu_note = "KO";
        else if (_peut) _combat.menu_note = "Remplace la créature qui joue";
        return _items;
    }

    if (_page == "resume") {
        array_push(_items, combat_menu_item("retour", _retour, true, undefined));
        return _items;
    }

    if (_page == "avertissement") {
        array_push(_items, combat_menu_item("non", { fr: "Non", eng: "No",  jap: "いいえ" }, true, undefined, make_color_rgb(255, 180, 180)));
        array_push(_items, combat_menu_item("oui", { fr: "Oui", eng: "Yes", jap: "はい" }, true, undefined, make_color_rgb(255, 220, 140)));
        return _items;
    }

    return _items;
}

function combat_menu_reconstruire(_combat) {
    _combat.menu_items_racine = combat_menu_items_racine(_combat);
    _combat.menu_items_page = combat_menu_items_page(_combat);
}

function combat_menu_titre_racine(_combat) {
    if (_combat.read_etat == "cible") return combat_menu_texte({ fr: "Qui lire ?", eng: "Read whom?", jap: "だれをよむ？" });
    if (_combat.read_etat == "prediction") return combat_menu_texte({ fr: "Prédiction", eng: "Prediction", jap: "よそう" });
    if (_combat.read_etat == "bonus") {
        return combat_menu_texte({ fr: "Bonus", eng: "Bonus", jap: "ボーナス" })
            + "  " + string(_combat.read_potentiel_restant);
    }
    var _act = _combat.combat_get_acteur_planification();
    var _nom = instance_exists(_act) ? combat_menu_texte(combat_menu_champ(_act, "name", "?")) : "";
    if (combat_pa_actif() && instance_exists(_act)) {
        _nom += "   " + string(combat_pa_get(_act)) + "/" + string(combat_pa_max());
    }
    return _nom;
}

function combat_menu_titre_page(_combat) {
    var _p = _combat.menu_page;
    if (_p == "capacites") return combat_menu_texte({ fr: "Capacités", eng: "Moves", jap: "わざ" });
    if (_p == "deplacement") {
        var _info = get_acteur_actuel(_combat);
        return combat_menu_texte({ fr: "Déplacement", eng: "Movement", jap: "いどう" })
            + " · " + combat_menu_label_case(_info.case_);
    }
    if (_p == "creatures") return combat_menu_texte({ fr: "Équipe", eng: "Party", jap: "パーティ" });
    if (_p == "actions") return combat_menu_texte({ fr: "Action", eng: "Action", jap: "こうどう" });
    if (_p == "resume") return combat_menu_texte({ fr: "Résumé", eng: "Summary", jap: "まとめ" });
    if (_p == "switch_ko") return combat_menu_texte({ fr: "Remplaçant", eng: "Replacement", jap: "交代" });
    if (_p == "avertissement") return combat_menu_texte({ fr: "Confirmer", eng: "Confirm", jap: "かくにん" });
    return "";
}

function combat_menu_racine_ouverte(_page, _id) {
    if (_page == "capacites") return _id == "capacites";
    if (_page == "deplacement") return _id == "deplacement";
    if (_page == "creatures" || _page == "actions" || _page == "resume") return _id == "changer";
    return false;
}

/// @description Clic ou Entrée sur un bouton de la colonne gauche.
function combat_menu_activer_id(_combat, _id, _extra = undefined) {
    var _acteur = _combat.combat_get_acteur_planification();
    var _effet = combat_menu_effet_racine(_combat.read_etat, _id);

    if (_effet == "choisir_cible") {
        if (!instance_exists(_extra)) return;
        _combat.read_cible = _extra;
        _combat.read_etat = "prediction";
        _combat.activer();
        return;
    }
    if (_effet == "valider_read") {
        combat_read_valider(_combat, _acteur, combat_menu_type_action(_id));
        return;
    }
    if (_id == "terminer") { combat_read_terminer_bonus(_combat, false); return; }
    if (_id == "passer" && _combat.read_etat == "bonus") { combat_read_terminer_bonus(_combat, true); return; }
    if (_id == "passer") { _combat.confirmer_action("passer", {}); return; }

    var _type = combat_menu_type_action(_id);
    if (_combat.read_etat == "bonus" && _acteur == _combat.read_dresseur) {
        if (combat_pa_cout(_acteur, _type, {}) > _combat.read_potentiel_restant) {
            combat_pa_popup_insuffisant(_acteur, _type, {}, _combat.read_potentiel_restant);
            return;
        }
    } else if (!combat_pa_peut_payer(_acteur, _type, {})) {
        combat_pa_popup_insuffisant(_acteur, _type, {});
        return;
    }

    if (_effet == "page") {
        combat_menu_ouvrir(_combat, (_id == "changer") ? "creatures" : _id);
        return;
    }
    if (_id == "capturer") { _combat.confirmer_action("capture", {}); return; }
    if (_id == "read") {
        _combat.read_etat = "cible";
        _combat.read_dresseur = _acteur;
        _combat.activer();
        return;
    }
}

function combat_menu_activer_page(_combat, _index) {
    var _items = _combat.menu_items_page;
    if (_index < 0 || _index >= array_length(_items)) return;
    var _it = _items[_index];
    if (!_it.enabled) return;
    var _id = _it.id;

    if (_id == "retour") {
        combat_menu_appliquer_echap(_combat, combat_menu_echap(_combat.menu_page));
        return;
    }
    if (_id == "non") { combat_menu_appliquer_echap(_combat, "annuler"); return; }
    if (_id == "oui") {
        var _t = _combat.menu_warn_type;
        var _d = _combat.menu_warn_data;
        _combat.menu_page = "";
        _combat.confirmer_action(_t, _d, true);
        return;
    }
    if (_id == "ko") {
        _combat.combat_switch_ko_immediat(_combat.slot_switch_ko, _it.extra);
        return;
    }
    if (_id == "passer_ko") {
        _combat.mode_switch_ko = false;
        _combat.combat_passer_tour_acteur();
        return;
    }
    if (_id == "move") {
        var _act = _combat.combat_get_acteur_planification();
        if (!instance_exists(_act) || !variable_instance_exists(_act, "move_pool_act")) return;
        if (_it.extra < 0 || _it.extra >= array_length(_act.move_pool_act)) return;
        _combat.menu_ciblage.ouvrir(_act.move_pool_act[_it.extra]);
        return;
    }
    if (_id == "case") {
        _combat.confirmer_action("deplacement", _it.extra, false, noone);
        return;
    }
    if (_id == "crea") {
        _combat.menu_creature_index = _it.extra;
        combat_menu_ouvrir(_combat, "actions");
        return;
    }
    if (_id == "switch") {
        var _slot = combat_menu_slot_courant(_combat);
        _combat.confirmer_action("switch", { out_index: _slot, in_index: _combat.menu_creature_index }, false, noone);
        return;
    }
    if (_id == "resume") {
        var _camp = combat_menu_camp(_combat);
        var _eq = (_camp == "joueur") ? _combat.equipe_joueur : _combat.equipe_ennemi;
        _combat.menu_resume_ref = noone;
        if (_eq != noone && _combat.menu_creature_index >= 0 && _combat.menu_creature_index < array_length(_eq.creatures)) {
            _combat.menu_resume_ref = _eq.creatures[_combat.menu_creature_index];
        }
        _combat.menu_resume_scroll = 0;
        combat_menu_ouvrir(_combat, "resume");
        return;
    }
}

function combat_menu_appliquer_echap(_combat, _dest) {
    if (_dest == "bloquer") return;
    if (_dest == "annuler") {
        _combat.menu_page = _combat.menu_warn_retour;
        _combat.menu_focus = (_combat.menu_page == "") ? "racine" : "page";
        _combat.menu_i_page = 0;
        _combat.menu_hit_page = -1;
        return;
    }
    if (_dest == "actions") { combat_menu_ouvrir(_combat, "actions"); return; }
    if (_dest == "creatures") { combat_menu_ouvrir(_combat, "creatures"); return; }
    if (_dest == "racine") {
        _combat.menu_page = "";
        _combat.menu_focus = "racine";
        _combat.menu_i_page = 0;
        _combat.menu_hit_page = -1;
        return;
    }
    if (_dest == "intention") _combat.on_retour_racine();
}

function combat_menu_ui_etat(_combat) {
    combat_menu_reconstruire(_combat);
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _nr = array_length(_combat.menu_items_racine);
    var _np = array_length(_combat.menu_items_page);
    var _ec = combat_menu_acteur_ecran(_combat);
    var _an = combat_menu_ancrer(_ec.x, _ec.y, _ec.camp, _gw, _gh, _nr, _np);
    var _lay = combat_menu_layout(_combat.menu_page, _nr, _np, _gw, _gh, _an.x, _an.y, _an.page_x);
    var _mx = device_mouse_x_to_gui(0);
    var _my = device_mouse_y_to_gui(0);
    jeu_souris_tick();
    var _souris = jeu_souris_prete();
    return {
        rects_r: _lay.root,
        rects_p: _lay.page,
        hit_r: _souris ? combat_menu_hit(_lay.root, _mx, _my) : -1,
        hit_p: _souris ? combat_menu_hit(_lay.page, _mx, _my) : -1,
        modale: combat_menu_page_modale(_combat.menu_page),
        horiz: (_combat.menu_page == "avertissement")
    };
}

/// @description Entrée souris + clavier du menu de planification.
function combat_menu_step(_combat) {
    if (!instance_exists(_combat)) return;
    if (!variable_instance_exists(_combat, "menu_page")) return;
    if (_combat.equipe_joueur == noone || _combat.equipe_ennemi == noone) return;
    combat_menu_geler_anciens(_combat);
    if (!_combat.actif) return;
    if (combat_placement_terrain_en_attente()) return;
    var _ctrl = instance_find(obj_turnBasedController, 0);
    if (!instance_exists(_ctrl) || _ctrl.etat_combat != "PLANNING") return;
    if (combat_analyse_ouverte() || combat_analyse_a_mange()) return;

    var _ui = combat_menu_ui_etat(_combat);

    if (_combat.menu_page == "deplacement") {
        combat_menu_deplacement_step(_combat);
        return;
    }
    if (_combat.menu_page == "resume") {
        combat_menu_resume_step(_combat);
        return;
    }

    // Visée d'une capacité : la grille garde le clavier, la colonne racine reste cliquable.

    if (instance_exists(_combat.menu_ciblage) && _combat.menu_ciblage.actif && _combat.menu_ciblage.mode_ciblage == "planning") {
        var _nr_c = array_length(_combat.menu_items_racine);
        var _rects_c = combat_menu_rects_ciblage(_nr_c, display_get_gui_width(), display_get_gui_height());
        var _hit_c = -1;
        if (jeu_souris_prete()) {
            _hit_c = combat_menu_hit(_rects_c, device_mouse_x_to_gui(0), device_mouse_y_to_gui(0));
        }
        var _sync_c = combat_menu_sync_souris(
            _hit_c, -1, _combat.menu_hit_racine, -1,
            "racine", _combat.menu_i_racine, _combat.menu_i_page
        );
        _combat.menu_focus = "racine";
        _combat.menu_i_racine = combat_menu_clamp_index(_sync_c.i_racine, _nr_c);
        _combat.menu_hit_racine = _hit_c;
        if (mouse_check_button_pressed(mb_left) && _hit_c >= 0) {
            _combat.menu_ciblage.actif = false;
            _combat.menu_ciblage.visible = false;
            _combat.menu_ciblage.depth = 0;
            var _brc = _combat.menu_items_racine[_hit_c];
            combat_menu_activer_id(_combat, _brc.id, _brc.extra);
        }
        return;
    }

    var _nr = array_length(_combat.menu_items_racine);
    var _np = array_length(_combat.menu_items_page);
    _combat.menu_i_racine = combat_menu_clamp_index(_combat.menu_i_racine, _nr);
    _combat.menu_i_page = combat_menu_clamp_index(_combat.menu_i_page, _np);
    if (_ui.modale) _combat.menu_focus = "page";
    else if (_np == 0) _combat.menu_focus = "racine";

    var _sync = combat_menu_sync_souris(
        _ui.hit_r, _ui.hit_p, _combat.menu_hit_racine, _combat.menu_hit_page,
        _combat.menu_focus, _combat.menu_i_racine, _combat.menu_i_page
    );
    _combat.menu_focus = _sync.focus;
    _combat.menu_i_racine = _sync.i_racine;
    _combat.menu_i_page = _sync.i_page;
    _combat.menu_hit_racine = _ui.hit_r;
    _combat.menu_hit_page = _ui.hit_p;

    var _dir = "";
    if (InputPressed(INPUT_VERB.UP)) _dir = "up";
    else if (InputPressed(INPUT_VERB.DOWN)) _dir = "down";
    else if (InputPressed(INPUT_VERB.LEFT)) _dir = "left";
    else if (InputPressed(INPUT_VERB.RIGHT)) _dir = "right";
    if (_dir != "") {
        var _nav = combat_menu_nav(
            _combat.menu_focus, _combat.menu_i_racine, _combat.menu_i_page,
            _nr, _np, _dir, _ui.modale, _ui.horiz
        );
        _combat.menu_focus = _nav.focus;
        _combat.menu_i_racine = _nav.i_racine;
        _combat.menu_i_page = _nav.i_page;
    }

    if (InputPressed(INPUT_VERB.PAUSE)) {
        combat_menu_appliquer_echap(_combat, combat_menu_echap(_combat.menu_page));
        return;
    }

    if (mouse_check_button_pressed(mb_left)) {
        if (_ui.hit_p >= 0) { combat_menu_activer_page(_combat, _ui.hit_p); return; }
        if (_ui.hit_r >= 0) {
            var _br = _combat.menu_items_racine[_ui.hit_r];
            combat_menu_activer_id(_combat, _br.id, _br.extra);
            return;
        }
    }

    if (InputPressed(INPUT_VERB.ACCEPT)) {
        if (_combat.menu_focus == "page") combat_menu_activer_page(_combat, _combat.menu_i_page);
        else if (_nr > 0) {
            var _bi = _combat.menu_items_racine[_combat.menu_i_racine];
            combat_menu_activer_id(_combat, _bi.id, _bi.extra);
        }
    }
}

function combat_menu_draw_bouton(_rect, _texte, _hot, _focus, _teinte, _ouvert) {
    var _x1 = _rect.x1;
    var _y1 = _rect.y1;
    var _w = _rect.x2 - _rect.x1;
    var _h = _rect.y2 - _rect.y1;
    if (_hot) {
        var _p = 2 + sin(current_time / 160) * 1.5;
        _x1 -= _p;
        _y1 -= _p;
        _w += _p * 2;
        _h += _p * 2;
    }
    var _spr = spr_rpg_proto_menu;
    if ((_hot || _focus) && sprite_exists(spr_rpg_proto_menu_hover)) _spr = spr_rpg_proto_menu_hover;
    if (sprite_exists(_spr)) draw_sprite_stretched(_spr, 0, _x1, _y1, _w, _h);
    else {
        draw_set_color(make_color_rgb(30, 36, 58));
        draw_rectangle(_x1, _y1, _x1 + _w, _y1 + _h, false);
    }
    if (_focus) {
        draw_set_color(make_color_rgb(255, 210, 90));
        draw_rectangle(_x1, _y1, _x1 + 4, _y1 + _h, false);
    }
    if (_ouvert) {
        draw_set_color(make_color_rgb(120, 180, 255));
        draw_rectangle(_x1 + _w - 5, _y1, _x1 + _w, _y1 + _h, false);
    }
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_color(_teinte);
    var _label = combat_menu_texte(_texte);
    var _sw = string_width(_label);
    var _sc = 1;
    if (_sw > _w - 18) _sc = (_w - 18) / max(1, _sw);
    draw_text_transformed(_x1 + _w * 0.5, _y1 + _h * 0.5, _label, _sc, _sc, 0);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(c_white);
}

function combat_menu_draw_colonne(_rects, _items, _hot, _focus_i, _focus_on, _page) {
    if (array_length(_rects) == 0) return;
    var _x1 = _rects[0].x1 - 8;
    var _y1 = _rects[0].y1 - 8;
    var _x2 = _rects[0].x2 + 8;
    var _y2 = _rects[array_length(_rects) - 1].y2 + 8;
    combat_hud_panel(_x1, _y1, _x2, _y2);
    var _n = min(array_length(_rects), array_length(_items));
    for (var i = 0; i < _n; i++) {
        var _it = _items[i];
        var _ouvert = (_page != "" && combat_menu_racine_ouverte(_page, _it.id));
        combat_menu_draw_bouton(_rects[i], _it.texte, _hot == i, _focus_on && _focus_i == i, _it.teinte, _ouvert);
    }
}

function combat_menu_ligne(_x, _y, _label, _val) {
    draw_set_color(make_color_rgb(140, 155, 200));
    draw_text(_x, _y, _label);
    draw_set_color(c_white);
    draw_text(_x + 130, _y, string(_val));
    return _y + 22;
}

/// @description Lignes d'effet lisibles (statuts, terrain, abri) pour la fiche du coup.
function combat_menu_effets_texte(_move) {
    var _lignes = [];
    var _listes = [
        ["effets_self_statuts", "Sur soi : "],
        ["effets_statuts", "Cible : "]
    ];
    for (var _L = 0; _L < array_length(_listes); _L++) {
        var _arr = combat_menu_champ(_move, _listes[_L][0], []);
        if (!is_array(_arr)) continue;
        for (var _i = 0; _i < array_length(_arr); _i++) {
            var _ef = _arr[_i];
            if (!is_struct(_ef) || !variable_struct_exists(_ef, "statut")) continue;
            var _sid = string(_ef.statut);
            if (_sid == "") continue;
            var _tours = variable_struct_exists(_ef, "tours") ? _ef.tours : 0;
            array_push(_lignes, _listes[_L][1] + combat_statut_nom(_sid) + " (" + string(_tours) + " tour(s))");
        }
    }
    var _tid = combat_menu_champ(_move, "terrain_id", "");
    if (is_string(_tid) && _tid != "") {
        var _tw = combat_menu_champ(_move, "terrain_w", 1);
        var _th = combat_menu_champ(_move, "terrain_h", 1);
        var _tt = combat_menu_champ(_move, "terrain_tours", 3);
        array_push(_lignes, "Terrain : " + _tid + " " + string(_tw) + "×" + string(_th) + ", " + string(_tt) + " tours");
    }
    var _effets = combat_menu_champ(_move, "effets", []);
    if (is_array(_effets)) {
        for (var _e = 0; _e < array_length(_effets); _e++) {
            var _bloc = _effets[_e];
            if (!is_struct(_bloc) || !variable_struct_exists(_bloc, "actions") || !is_array(_bloc.actions)) continue;
            var _qui = "Effet : ";
            if ((_bloc[$ "cibles"] ?? "") == "owner") _qui = "Sur soi : ";
            else if (variable_struct_exists(_bloc, "cibles")) _qui = "Cible : ";
            for (var _a = 0; _a < array_length(_bloc.actions); _a++) {
                var _ac = _bloc.actions[_a];
                if (!is_struct(_ac)) continue;
                var _ty = string(_ac[$ "type"] ?? "");
                if (_ty == "appliquer_statut") {
                    var _s2 = string(_ac[$ "statut"] ?? "");
                    if (_s2 == "") continue;
                    array_push(_lignes, _qui + combat_statut_nom(_s2) + " (" + string(_ac[$ "tours"] ?? 0) + " tour(s))");
                } else if (_ty == "poser_terrain") {
                    array_push(_lignes, "Terrain : " + string(_ac[$ "terrain"] ?? ""));
                } else if (_ty == "annuler_coup") {
                    array_push(_lignes, "Échoue si le coup précédent est le même");
                }
            }
        }
    }
    return _lignes;
}

function combat_menu_draw_move(_combat, _move, _act, _x, _y, _x2, _y2) {
    combat_hud_panel(_x, _y, _x2, _y2, make_color_rgb(100, 120, 180));
    var _tx = _x + 16;
    var _ty = _y + 12;
    draw_set_color(make_color_rgb(255, 230, 140));
    draw_text(_tx, _ty, combat_menu_texte(combat_menu_champ(_move, "nom", "?")));
    draw_set_color(make_color_rgb(190, 195, 215));
    var _desc = combat_menu_texte(combat_menu_champ(_move, "description", ""));
    var _eff_lignes = combat_menu_effets_texte(_move);
    if (_desc == "" && array_length(_eff_lignes) > 0) {
        _desc = _eff_lignes[0];
        for (var _di = 1; _di < array_length(_eff_lignes); _di++) _desc += " " + _eff_lignes[_di];
    }
    draw_text_ext(_tx, _ty + 28, _desc, -1, max(40, _x2 - _tx - 16));
    var _yy = _ty + 96;
    combat_hud_titre_section(_tx, _yy, "Propriétés");
    _yy += 22;
    _yy = combat_menu_ligne(_tx, _yy, "Type", combat_analyse_type_nom(combat_menu_champ(_move, "type", -1)));
    _yy = combat_menu_ligne(_tx, _yy, "Catégorie", combat_analyse_categorie_nom(combat_menu_champ(_move, "categorie", -1)));
    _yy = combat_menu_ligne(_tx, _yy, "Attaque", combat_menu_champ(_move, "attaque", 0));
    var _acc = combat_menu_champ(_move, "accuracy", 0);
    _yy = combat_menu_ligne(_tx, _yy, "Précision", string(_acc * 100) + "%");
    var _pp = combat_menu_champ(_move, "pp", combat_menu_champ(_move, "pp_max", 0));
    var _pp_max = combat_menu_champ(_move, "pp_max", _pp);
    _yy = combat_menu_ligne(_tx, _yy, "PP", string(_pp) + " / " + string(_pp_max));
    _yy = combat_menu_ligne(_tx, _yy, "Priorité", combat_menu_champ(_move, "priorite", 0));
    var _crit = combat_menu_champ(_move, "chance_critique", 0);
    _yy = combat_menu_ligne(_tx, _yy, "Critique", string(_crit * 100) + "%");

    if (combat_planning_global_active(_combat) && instance_exists(_act)) {
        _yy += 6;
        combat_hud_titre_section(_tx, _yy, "Ce tour");
        _yy += 22;
        var _prio = combat_action_priority_from_type_data(_act, "capacite", { move: _move });
        draw_set_color(make_color_rgb(200, 220, 255));
        draw_text(_tx, _yy, "Exécution : priorité " + combat_planning_ui_format_prio(_prio));
        _yy += 22;
        if (combat_priorite_report_vitesse_active()) {
            var _nm = combat_planning_ui_next_turn_mult(_prio);
            draw_text(_tx, _yy, "Prochain cycle : vit × " + string_format(_nm, 1, 2));
            _yy += 22;
        }
    }

    _yy += 6;
    combat_hud_titre_section(_tx, _yy, "Effets");
    _yy += 22;
    draw_set_color(c_white);
    var _any = false;
    var _lucks = [
        ["luck_burn", "Brûlure"],
        ["luck_toxic", "Poison"],
        ["luck_paralyser", "Paralysie"],
        ["soins", "Soins"]
    ];
    for (var li = 0; li < array_length(_lucks); li++) {
        var _v = combat_menu_champ(_move, _lucks[li][0], 0);
        if (_v > 0) {
            draw_text(_tx, _yy, _lucks[li][1] + " : " + string(_v * 100) + "%");
            _yy += 22;
            _any = true;
        }
    }
    for (var _el = 0; _el < array_length(_eff_lignes); _el++) {
        draw_text(_tx, _yy, _eff_lignes[_el]);
        _yy += 22;
        _any = true;
    }
    if (!_any) draw_text(_tx, _yy, "—");
    draw_set_color(c_white);
}

/// @description Cadre de la page Résumé. Le corps défile entre l'en-tête et Retour.
function resume_plein_zones() {
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _x1 = 18;
    var _y1 = 14;
    var _x2 = _gw - 18;
    var _y2 = _gh - 14;
    var _body_y1 = _y1 + 78;
    var _foot_y1 = _y2 - 58;
    var _inner_x = _x1 + 22;
    var _inner_r = _x2 - 22;
    var _gap = 28;
    var _dispo = max(200, _inner_r - _inner_x - _gap);
    var _lw = floor(_dispo * 0.36);
    if (_lw < 240) _lw = min(280, floor(_dispo * 0.42));
    var _rx = _inner_x + _lw + _gap;
    var _bw = 168;
    return {
        x1: _x1, y1: _y1, x2: _x2, y2: _y2,
        body_y1: _body_y1, body_y2: _foot_y1 - 8,
        gauche: { x: _inner_x, w: _lw },
        droite: { x: _rx, w: max(120, _inner_r - _rx) },
        retour: { x1: _x2 - 22 - _bw, y1: _foot_y1 + 8, x2: _x2 - 22, y2: _foot_y1 + 48 }
    };
}

function resume_texte_h(_texte, _w) {
    var _t = string(_texte);
    if (_t == "") return 0;
    return string_height_ext(_t, 18, max(40, _w));
}

function resume_poser_titre(_x, _y, _texte, _draw) {
    if (_draw) {
        draw_set_color(make_color_rgb(212, 168, 72));
        draw_text(_x, _y, _texte);
    }
    return _y + 26;
}

function resume_poser_paragraphe(_x, _y, _w, _texte, _draw) {
    var _t = string(_texte);
    if (_t == "") return _y;
    var _h = resume_texte_h(_t, _w);
    if (_draw) {
        draw_set_color(make_color_rgb(214, 220, 232));
        draw_text_ext(_x, _y, _t, 18, max(40, _w));
    }
    return _y + _h;
}

function resume_poser_stats(_x, _y, _w, _stats, _draw) {
    var _n = array_length(_stats);
    for (var i = 0; i < _n; i++) {
        if (_draw) {
            if (i mod 2 == 0) {
                draw_set_color(make_color_rgb(24, 32, 46));
                draw_rectangle(_x - 6, _y - 2, _x + _w, _y + 18, false);
            }
            draw_set_color(make_color_rgb(160, 176, 198));
            draw_text(_x, _y, _stats[i].label);
            draw_set_color(c_white);
            draw_text(_x + 64, _y, _stats[i].val);
        }
        _y += 22;
    }
    return _y;
}

function resume_poser_coup(_x, _y, _w, _coup, _draw) {
    var _desc = string(_coup.desc);
    var _dh = resume_texte_h(_desc, _w - 20);
    var _h = 52 + _dh;
    if (_desc == "") _h = 44;
    if (_draw) {
        draw_set_color(make_color_rgb(24, 32, 46));
        draw_rectangle(_x, _y, _x + _w, _y + _h, false);
        draw_set_color(make_color_rgb(70, 88, 120));
        draw_rectangle(_x, _y, _x + _w, _y + _h, true);
        draw_set_color(make_color_rgb(255, 230, 140));
        draw_text(_x + 10, _y + 8, _coup.nom);
        draw_set_color(make_color_rgb(160, 176, 198));
        draw_text(_x + 10, _y + 28, _coup.meta);
        if (_desc != "") {
            draw_set_color(c_white);
            draw_text_ext(_x + 10, _y + 48, _desc, 18, max(40, _w - 20));
        }
    }
    return _y + _h + 8;
}

/// @description Colonne gauche : description, évolution, stats, talent et sa description.
function resume_colonne_gauche(_x, _y, _w, _pack, _draw) {
    _y = resume_poser_paragraphe(_x, _y, _w, _pack.desc, _draw);
    if (string(_pack.desc) != "") _y += 14;
    if (string(_pack.evo) != "") {
        _y = resume_poser_titre(_x, _y, "Évolution", _draw);
        if (_draw) {
            draw_set_color(c_white);
            draw_text(_x, _y, _pack.evo);
        }
        _y += 28;
    }
    _y = resume_poser_titre(_x, _y, "Stats", _draw);
    _y = resume_poser_stats(_x, _y, _w, _pack.stats, _draw);
    _y += 10;
    _y = resume_poser_titre(_x, _y, "Talent", _draw);
    if (_draw) {
        draw_set_color(c_white);
        draw_text(_x, _y, _pack.talent_nom);
    }
    _y += 24;
    _y = resume_poser_paragraphe(_x, _y, _w, _pack.talent_desc, _draw);
    return _y;
}

/// @description Colonne droite : chaque capacité avec sa description.
function resume_colonne_droite(_x, _y, _w, _pack, _draw) {
    _y = resume_poser_titre(_x, _y, "Capacités", _draw);
    var _n = array_length(_pack.coups);
    if (_n <= 0) {
        if (_draw) {
            draw_set_color(make_color_rgb(160, 176, 198));
            draw_text(_x, _y, "Aucune capacité.");
        }
        return _y + 24;
    }
    for (var i = 0; i < _n; i++) {
        _y = resume_poser_coup(_x, _y, _w, _pack.coups[i], _draw);
    }
    return _y;
}

/// @description Hauteur à défiler, et le rectangle du bouton Retour.
function resume_plein_ecran_mesurer(_pack) {
    draw_set_font(fnt_base);
    var _z = resume_plein_zones();
    var _bas_g = resume_colonne_gauche(_z.gauche.x, _z.body_y1, _z.gauche.w, _pack, false);
    var _bas_d = resume_colonne_droite(_z.droite.x, _z.body_y1, _z.droite.w, _pack, false);
    var _contenu = max(_bas_g, _bas_d) - _z.body_y1;
    var _vue = max(1, _z.body_y2 - _z.body_y1);
    return { max: max(0, _contenu - _vue), retour: _z.retour, zones: _z };
}

function resume_plein_ecran_regler(_scroll, _max) {
    var _s = _scroll;
    var _molette = mouse_wheel_up() - mouse_wheel_down();
    if (_molette != 0) _s -= _molette * 40;
    if (InputPressed(INPUT_VERB.UP)) _s -= 32;
    if (InputPressed(INPUT_VERB.DOWN)) _s += 32;
    return clamp(_s, 0, max(0, _max));
}

/// @description Page plein écran. Le talent et chaque capacité gardent leur description.
function resume_plein_ecran_dessiner(_pack, _scroll) {
    var _m = resume_plein_ecran_mesurer(_pack);
    var _z = _m.zones;
    var _s = clamp(_scroll, 0, _m.max);
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    draw_set_font(fnt_base);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_alpha(0.72);
    draw_set_color(c_black);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(14, 20, 28));
    draw_rectangle(_z.x1, _z.y1, _z.x2, _z.y2, false);
    draw_set_color(make_color_rgb(212, 168, 72));
    draw_rectangle(_z.x1, _z.y1, _z.x2, _z.y2, true);

    var _y0 = _z.body_y1 - _s;
    resume_colonne_gauche(_z.gauche.x, _y0, _z.gauche.w, _pack, true);
    resume_colonne_droite(_z.droite.x, _y0, _z.droite.w, _pack, true);

    draw_set_color(make_color_rgb(14, 20, 28));
    draw_rectangle(_z.x1 + 2, _z.y1 + 2, _z.x2 - 2, _z.body_y1, false);
    draw_rectangle(_z.x1 + 2, _z.body_y2, _z.x2 - 2, _z.y2 - 2, false);
    draw_set_color(make_color_rgb(48, 58, 78));
    draw_line(_z.x1 + 16, _z.body_y1, _z.x2 - 16, _z.body_y1);
    draw_line(_z.x1 + 16, _z.body_y2, _z.x2 - 16, _z.body_y2);

    draw_set_color(c_white);
    draw_text(_z.gauche.x, _z.y1 + 16, _pack.nom);
    draw_set_color(make_color_rgb(236, 208, 120));
    draw_text(_z.gauche.x, _z.y1 + 40, _pack.sous);
    draw_set_color(make_color_rgb(160, 176, 198));
    draw_text(_z.gauche.x, _z.retour.y1 + 14, "Molette ou ↑↓    Échap retour");

    var _mx = device_mouse_x_to_gui(0);
    var _my = device_mouse_y_to_gui(0);
    var _hot = jeu_souris_prete() && point_in_rectangle(_mx, _my, _z.retour.x1, _z.retour.y1, _z.retour.x2, _z.retour.y2);
    combat_menu_draw_bouton(_z.retour, { fr: "Retour", eng: "Back", jap: "もどる" }, _hot, false, c_white, false);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(c_white);
    return _m;
}

function resume_jauge_lire(_struct, _cle) {
    if (!is_struct(_struct) || !variable_struct_exists(_struct, _cle)) return undefined;
    return _struct[$ _cle];
}

function resume_stat_ligne(_label, _val, _pt, _pe) {
    var _s = string(_val);
    if (is_real(_pt)) _s += "     PT " + string(_pt);
    if (is_real(_pe)) _s += "     PE " + string(_pe);
    return { label: _label, val: _s };
}

function resume_coup_depuis_move(_move) {
    var _nom = combat_menu_texte(combat_menu_champ(_move, "nom", "?"));
    var _meta = string(combat_menu_champ(_move, "type", ""));
    var _cat = string(combat_menu_champ(_move, "categorie", ""));
    if (_cat != "") _meta += "    " + _cat;
    _meta += "    " + string(combat_menu_champ(_move, "attaque", 0));
    var _pp = combat_menu_champ(_move, "pp", combat_menu_champ(_move, "pp_max", 0));
    var _pp_max = combat_menu_champ(_move, "pp_max", _pp);
    _meta += "    PP " + string(_pp) + "/" + string(_pp_max);
    return {
        nom: _nom,
        meta: _meta,
        desc: combat_menu_texte(combat_menu_champ(_move, "description", ""))
    };
}

function combat_menu_resume_pack(_combat) {
    var _pack = {
        nom: "Résumé",
        sous: "",
        desc: "",
        evo: "",
        stats: [],
        talent_nom: "Aucun",
        talent_desc: "",
        coups: []
    };
    var _c = _combat.menu_resume_ref;
    if (!instance_exists(_c)) return _pack;
    _pack.nom = combat_menu_texte(combat_menu_champ(_c, "name", "?"));
    var _sous = "Nv." + string(combat_menu_champ(_c, "niveau", 1));
    if (variable_instance_exists(_c, "nature_id")) _sous += "    " + progression_nature_nom(string(_c.nature_id));
    if (variable_instance_exists(_c, "data_id") && variable_struct_exists(global.data_creatures, _c.data_id)) {
        var _types = data_creature_types_label(global.data_creatures[$ _c.data_id]);
        if (_types != "") _sous += "    " + _types;
        _pack.evo = progression_evolution_texte(global.data_creatures[$ _c.data_id]);
    }
    _pack.sous = _sous;
    _pack.desc = combat_menu_texte(combat_menu_champ(_c, "description", ""));
    var _pt = variable_instance_exists(_c, "pt") ? _c.pt : undefined;
    var _pe = variable_instance_exists(_c, "pe") ? _c.pe : undefined;
    array_push(_pack.stats, resume_stat_ligne("PV", string(combat_menu_champ(_c, "hp", 0)) + " / " + string(combat_menu_champ(_c, "hp_max", 0)), resume_jauge_lire(_pt, "hp"), resume_jauge_lire(_pe, "hp")));
    array_push(_pack.stats, resume_stat_ligne("ATQ", combat_menu_champ(_c, "attaque", 0), resume_jauge_lire(_pt, "attaque"), resume_jauge_lire(_pe, "attaque")));
    array_push(_pack.stats, resume_stat_ligne("DEF", combat_menu_champ(_c, "defense", 0), resume_jauge_lire(_pt, "defense"), resume_jauge_lire(_pe, "defense")));
    array_push(_pack.stats, resume_stat_ligne("ASP", combat_menu_champ(_c, "attaque_spe", 0), resume_jauge_lire(_pt, "attaque_spe"), resume_jauge_lire(_pe, "attaque_spe")));
    array_push(_pack.stats, resume_stat_ligne("DSP", combat_menu_champ(_c, "defense_spe", 0), resume_jauge_lire(_pt, "defense_spe"), resume_jauge_lire(_pe, "defense_spe")));
    array_push(_pack.stats, resume_stat_ligne("VIT", combat_menu_champ(_c, "vitesse", 0), resume_jauge_lire(_pt, "vitesse"), resume_jauge_lire(_pe, "vitesse")));
    var _tal = combat_menu_champ(_c, "talent", noone);
    if (instance_exists(_tal)) {
        _pack.talent_nom = combat_menu_texte(combat_menu_champ(_tal, "nom", "Talent"));
        _pack.talent_desc = combat_menu_texte(combat_menu_champ(_tal, "description", ""));
    }
    if (variable_instance_exists(_c, "move_pool_act") && is_array(_c.move_pool_act)) {
        for (var i = 0; i < array_length(_c.move_pool_act); i++) {
            var _mv = _c.move_pool_act[i];
            if (!instance_exists(_mv)) continue;
            array_push(_pack.coups, resume_coup_depuis_move(_mv));
        }
    }
    return _pack;
}

function combat_menu_resume_step(_combat) {
    if (!variable_instance_exists(_combat, "menu_resume_scroll")) _combat.menu_resume_scroll = 0;
    var _m = resume_plein_ecran_mesurer(combat_menu_resume_pack(_combat));
    _combat.menu_resume_scroll = resume_plein_ecran_regler(_combat.menu_resume_scroll, _m.max);
    if (InputPressed(INPUT_VERB.PAUSE)) {
        combat_menu_appliquer_echap(_combat, "actions");
        return;
    }
    jeu_souris_tick();
    var _mx = device_mouse_x_to_gui(0);
    var _my = device_mouse_y_to_gui(0);
    var _sur = jeu_souris_prete() && point_in_rectangle(_mx, _my, _m.retour.x1, _m.retour.y1, _m.retour.x2, _m.retour.y2);
    if ((mouse_check_button_pressed(mb_left) && _sur) || InputPressed(INPUT_VERB.ACCEPT)) {
        combat_menu_appliquer_echap(_combat, "actions");
    }
}

function combat_menu_draw_resume(_combat) {
    if (!variable_instance_exists(_combat, "menu_resume_scroll")) _combat.menu_resume_scroll = 0;
    resume_plein_ecran_dessiner(combat_menu_resume_pack(_combat), _combat.menu_resume_scroll);
}

/// @description Index de la case suivante. Annuler n'entre pas dans ↑↓.
function combat_menu_deplacement_pas(_items, _ip, _plus) {
    var _idx = [];
    for (var i = 0; i < array_length(_items); i++) {
        if (_items[i].id == "case") array_push(_idx, i);
    }
    var _n = array_length(_idx);
    if (_n <= 0) return -1;
    var _at = -1;
    for (var k = 0; k < _n; k++) {
        if (_idx[k] == _ip) _at = k;
    }
    if (_at < 0) return _idx[0];
    if (_plus) return _idx[(_at + 1) mod _n];
    return _idx[(_at - 1 + _n) mod _n];
}

/// @description Annuler, sous le terrain, pour ne pas couvrir les cases.
function combat_menu_deplacement_annuler_rect(_gw, _gh) {
    var _w = 180;
    var _h = 40;
    var _x = (_gw - _w) * 0.5;
    var _y = _gh - 72;
    return { x1: _x, y1: _y, x2: _x + _w, y2: _y + _h };
}

/// @description Cercles écran des cases accessibles.
function combat_menu_deplacement_zones(_combat) {
    var _items = _combat.menu_items_page;
    var _info = get_acteur_actuel(_combat);
    var _slot = 0;
    if (is_struct(_info) && variable_struct_exists(_info, "slot")) _slot = _info.slot;
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _zones = [];
    for (var i = 0; i < array_length(_items); i++) {
        if (_items[i].id != "case") continue;
        var _pos = get_pos_terrain_case(_items[i].extra, _slot, _gw, _gh);
        var _tf = combat_cam_transform_pos(_pos.x, _pos.y);
        var _echelle = 1;
        if (variable_struct_exists(_tf, "scale")) _echelle = _tf.scale;
        else if (variable_struct_exists(_pos, "scale")) _echelle = _pos.scale;
        if (_echelle < 0.35) _echelle = 0.35;
        array_push(_zones, {
            index: i,
            x: _tf.x,
            y: _tf.y + 18 * _echelle,
            scale: _echelle,
            label: combat_menu_label_case(_items[i].extra)
        });
    }
    return _zones;
}

/// @description Clic sur une case, ou Annuler. Les boutons de destination ne sont pas dessinés.
function combat_menu_deplacement_step(_combat) {
    var _items = _combat.menu_items_page;
    var _zones = combat_menu_deplacement_zones(_combat);
    var _mx = device_mouse_x_to_gui(0);
    var _my = device_mouse_y_to_gui(0);
    var _hit = -1;
    for (var z = 0; z < array_length(_zones); z++) {
        var _rayon = 40;
        if (variable_struct_exists(_zones[z], "scale")) _rayon = 40 * _zones[z].scale;
        if (point_distance(_mx, _my, _zones[z].x, _zones[z].y) <= _rayon) {
            _hit = _zones[z].index;
            break;
        }
    }
    jeu_souris_tick();
    if (!jeu_souris_prete()) _hit = -1;
    if (_hit >= 0 && _hit != _combat.menu_hit_page) {
        _combat.menu_focus = "page";
        _combat.menu_i_page = _hit;
    }
    _combat.menu_hit_page = _hit;
    _combat.menu_focus = "page";

    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _ann = combat_menu_deplacement_annuler_rect(_gw, _gh);
    var _sur_ann = jeu_souris_prete() && point_in_rectangle(_mx, _my, _ann.x1, _ann.y1, _ann.x2, _ann.y2);

    var _bas = InputPressed(INPUT_VERB.DOWN);
    var _haut = InputPressed(INPUT_VERB.UP);
    if (_bas || _haut) {
        var _ni = combat_menu_deplacement_pas(_items, _combat.menu_i_page, _bas);
        if (_ni >= 0) _combat.menu_i_page = _ni;
    }

    if (InputPressed(INPUT_VERB.PAUSE)) {
        combat_menu_appliquer_echap(_combat, combat_menu_echap("deplacement"));
        return;
    }

    if (mouse_check_button_pressed(mb_left)) {
        if (_sur_ann) {
            combat_menu_appliquer_echap(_combat, "racine");
            return;
        }
        if (_hit >= 0) {
            combat_menu_activer_page(_combat, _hit);
            return;
        }
    }

    if (InputPressed(INPUT_VERB.ACCEPT)) {
        var _ip = _combat.menu_i_page;
        if (_ip >= 0 && _ip < array_length(_items) && _items[_ip].id == "case") {
            combat_menu_activer_page(_combat, _ip);
        }
    }
}

/// @description Cases visibles, un seul bouton Annuler.
function combat_menu_deplacement_draw(_combat) {
    var _zones = combat_menu_deplacement_zones(_combat);
    var _sel = _combat.menu_i_page;
    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    for (var i = 0; i < array_length(_zones); i++) {
        var _z = _zones[i];
        var _on = (_z.index == _sel);
        var _sc = variable_struct_exists(_z, "scale") ? _z.scale : 1;
        draw_set_alpha(_on ? 0.95 : 0.45);
        draw_set_color(_on ? make_color_rgb(255, 196, 64) : make_color_rgb(255, 230, 170));
        draw_circle(_z.x, _z.y, (_on ? 28 : 22) * _sc, true);
        if (_on) draw_circle(_z.x, _z.y, 20 * _sc, true);
        draw_text(_z.x, _z.y + 34 * _sc, _z.label);
    }
    draw_set_alpha(1);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(c_white);

    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _ann = combat_menu_deplacement_annuler_rect(_gw, _gh);
    var _mx = device_mouse_x_to_gui(0);
    var _my = device_mouse_y_to_gui(0);
    var _hot = jeu_souris_prete() && point_in_rectangle(_mx, _my, _ann.x1, _ann.y1, _ann.x2, _ann.y2);
    var _txt = { fr: "Annuler", eng: "Cancel", jap: "キャンセル" };
    var _items = _combat.menu_items_page;
    for (var j = 0; j < array_length(_items); j++) {
        if (_items[j].id == "retour") {
            _txt = _items[j].texte;
            break;
        }
    }
    combat_menu_draw_bouton(_ann, _txt, _hot, false, c_white, false);

    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(make_color_rgb(170, 180, 210));
    draw_text(16, 8, combat_menu_texte({
        fr: "Clic sur une case    ↑↓    Entrée valider    Échap annuler",
        eng: "Click a tile    ↑↓    Enter confirm    Esc cancel",
        jap: "マスをクリック    ↑↓    決定    キャンセル"
    }));
    draw_set_color(c_white);
    combat_menu_draw_file(_combat, 16, 30);
}

function combat_menu_draw_marqueur_case(_combat) {
    if (_combat.menu_page != "deplacement") return;
    var _items = _combat.menu_items_page;
    var _idx = -1;
    if (_combat.menu_hit_page >= 0 && _combat.menu_hit_page < array_length(_items)
    && _items[_combat.menu_hit_page].id == "case") {
        _idx = _combat.menu_hit_page;
    } else if (_combat.menu_focus == "page" && _combat.menu_i_page < array_length(_items)
    && _items[_combat.menu_i_page].id == "case") {
        _idx = _combat.menu_i_page;
    }
    if (_idx < 0) return;
    var _info = get_acteur_actuel(_combat);
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _pos = get_pos_terrain_case(_items[_idx].extra, _info.slot, _gw, _gh);
    var _tf = combat_cam_transform_pos(_pos.x, _pos.y);
    draw_set_alpha(0.9);
    draw_set_color(make_color_rgb(255, 196, 64));
    draw_circle(_tf.x, _tf.y + 18, 26, true);
    draw_circle(_tf.x, _tf.y + 18, 22, true);
    draw_set_halign(fa_center);
    draw_text(_tf.x, _tf.y + 48, combat_menu_label_case(_items[_idx].extra));
    draw_set_halign(fa_left);
    draw_set_alpha(1);
    draw_set_color(c_white);
}

/// @description Pendant la visée, la colonne racine reste à côté de la créature (pas au centre fixe).
function combat_menu_rects_ciblage(_nr, _gw, _gh) {
    var _ec = combat_menu_acteur_ecran(instance_find(obj_combat, 0));
    var _an = combat_menu_ancrer(_ec.x, _ec.y, _ec.camp, _gw, _gh, _nr, 0);
    return combat_menu_rects_colonne(_an.x, _an.y, _nr, _an.w, _an.h, _an.gap);
}

/// @description Zone de la fiche (move / résumé), du côté libre à côté des colonnes.
function combat_menu_fiche_zone(_rects_root, _rects_page, _gw, _gh) {
    var _m = combat_menu_modele();
    if (array_length(_rects_page) > 0 && (_gw - _rects_page[0].x2) > 200) {
        return { x1: _rects_page[0].x2 + 16, y1: 48, x2: _gw - 12, y2: _gh - 36 };
    }
    if (array_length(_rects_root) > 0 && _rects_root[0].x1 > 220) {
        return { x1: 12, y1: 48, x2: _rects_root[0].x1 - 12, y2: _gh - 36 };
    }
    return { x1: _m.page_x + _m.w + 16, y1: 48, x2: _gw - 12, y2: _gh - 36 };
}

/// @description Colonne racine seule, par-dessus le ciblage (Draw GUI End).
function combat_menu_draw_racine(_combat) {
    if (combat_analyse_ouverte()) return;
    if (!instance_exists(_combat) || !_combat.actif) return;
    if (_combat.equipe_joueur == noone || _combat.equipe_ennemi == noone) return;
    combat_menu_reconstruire(_combat);
    var _n = array_length(_combat.menu_items_racine);
    if (_n == 0) return;
    var _rects = combat_menu_rects_ciblage(_n, display_get_gui_width(), display_get_gui_height());
    var _hit = -1;
    if (jeu_souris_prete()) _hit = combat_menu_hit(_rects, device_mouse_x_to_gui(0), device_mouse_y_to_gui(0));
    draw_set_font(fnt_base);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(200, 210, 235));
    draw_text(_rects[0].x1, _rects[0].y1 - 36, combat_menu_titre_racine(_combat));
    combat_menu_draw_file(_combat, _rects[0].x1, _rects[0].y1 - 58);
    combat_menu_draw_colonne(_rects, _combat.menu_items_racine, _hit, _combat.menu_i_racine, true, "");
    draw_set_color(c_white);
}

/// @description File des actions déjà choisies ce tour, et les points qui restent.
function combat_menu_draw_file(_combat, _x, _y) {
    if (!combat_pa_actif()) return;
    var _act = _combat.combat_get_acteur_planification();
    if (!instance_exists(_act)) return;
    var _liste = combat_actions_acteur(_combat, _act);
    var _reste = combat_pa_get(_act);
    var _n = array_length(_liste);
    var _ligne = "";
    if (_n <= 0) {
        if (_reste > 1) _ligne = string(_reste) + " points  ·  enchaîne les actions, ou Passer";
        else _ligne = string(_reste) + " point";
    } else {
        _ligne = "Ce tour";
        for (var i = 0; i < _n; i++) {
            _ligne += "    " + string(i + 1) + "  " + combat_action_libelle(_liste[i]);
        }
        _ligne += "     ·  " + string(_reste) + " restant";
        if (_reste > 1) _ligne += "s";
    }
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_font(fnt_base);
    draw_set_color(make_color_rgb(255, 214, 120));
    draw_text(_x, max(8, _y), _ligne);
    draw_set_color(c_white);
}

/// @description Dessine le menu. À appeler après le terrain, hors ciblage.
function combat_menu_draw(_combat) {
    aventure_gui_ortho();
    if (!instance_exists(_combat) || !_combat.actif) return;
    if (!variable_instance_exists(_combat, "menu_page")) return;
    if (_combat.equipe_joueur == noone || _combat.equipe_ennemi == noone) return;
    var _ctrl = instance_find(obj_turnBasedController, 0);
    if (!instance_exists(_ctrl) || _ctrl.etat_combat != "PLANNING") return;
    if (combat_analyse_ouverte()) return;
    if (instance_exists(_combat.menu_ciblage) && _combat.menu_ciblage.actif) return;
    if (_combat.menu_page == "deplacement") {
        combat_menu_reconstruire(_combat);
        combat_menu_deplacement_draw(_combat);
        return;
    }
    if (_combat.menu_page == "resume") {
        combat_menu_draw_resume(_combat);
        return;
    }

    var _ui = combat_menu_ui_etat(_combat);
    draw_set_font(fnt_base);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(c_white);

    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();

    var _fx = 16;
    var _fy = 36;
    if (array_length(_ui.rects_r) > 0) {
        _fx = _ui.rects_r[0].x1;
        _fy = _ui.rects_r[0].y1 - 58;
    } else if (array_length(_ui.rects_p) > 0) {
        _fx = _ui.rects_p[0].x1;
        _fy = _ui.rects_p[0].y1 - 58;
    }
    combat_menu_draw_file(_combat, _fx, _fy);

    if (!_ui.modale && array_length(_ui.rects_r) > 0) {
        draw_set_color(make_color_rgb(200, 210, 235));
        draw_text(_ui.rects_r[0].x1, _ui.rects_r[0].y1 - 36, combat_menu_titre_racine(_combat));
        combat_menu_draw_colonne(
            _ui.rects_r, _combat.menu_items_racine, _ui.hit_r,
            _combat.menu_i_racine, _combat.menu_focus == "racine", _combat.menu_page
        );
    }

    if (array_length(_ui.rects_p) > 0) {
        var _titre = combat_menu_titre_page(_combat);
        draw_set_color(make_color_rgb(200, 210, 235));
        if (_combat.menu_page == "avertissement") {
            var _panel_x1 = _gw * 0.5 - 260;
            var _panel_y1 = _ui.rects_p[0].y1 - 110;
            combat_hud_panel(_panel_x1, _panel_y1, _gw * 0.5 + 260, _ui.rects_p[0].y1 - 12);
            draw_set_halign(fa_center);
            draw_set_color(make_color_rgb(255, 220, 160));
            draw_text(_gw * 0.5, _panel_y1 + 10, _titre);
            draw_set_color(c_white);
            draw_text_ext(_gw * 0.5, _panel_y1 + 36, _combat.menu_warn_texte, -1, 480);
            draw_set_halign(fa_left);
        } else {
            draw_text(_ui.rects_p[0].x1, _ui.rects_p[0].y1 - 36, _titre);
            if (_combat.menu_note != "") {
                draw_set_color(make_color_rgb(255, 196, 120));
                draw_text(_ui.rects_p[0].x2 + 16, _ui.rects_p[0].y1, _combat.menu_note);
            }
        }
        combat_menu_draw_colonne(
            _ui.rects_p, _combat.menu_items_page, _ui.hit_p,
            _combat.menu_i_page, _combat.menu_focus == "page", ""
        );
    }

    if (_combat.menu_page == "capacites") {
        var _act = _combat.combat_get_acteur_planification();
        var _show = -1;
        var _its = _combat.menu_items_page;
        if (_ui.hit_p >= 0 && _ui.hit_p < array_length(_its) && _its[_ui.hit_p].id == "move") _show = _ui.hit_p;
        else if (_combat.menu_focus == "page" && _combat.menu_i_page < array_length(_its) && _its[_combat.menu_i_page].id == "move") {
            _show = _combat.menu_i_page;
        }
        if (_show >= 0 && instance_exists(_act) && variable_instance_exists(_act, "move_pool_act")) {
            var _mi = _its[_show].extra;
            if (_mi >= 0 && _mi < array_length(_act.move_pool_act)) {
                var _fz = combat_menu_fiche_zone(_ui.rects_r, _ui.rects_p, _gw, _gh);
                combat_menu_draw_move(_combat, _act.move_pool_act[_mi], _act, _fz.x1, _fz.y1, _fz.x2, _fz.y2);
            }
        }
    }

    combat_menu_draw_marqueur_case(_combat);

    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(make_color_rgb(170, 180, 210));
    draw_text(16, 8, combat_menu_texte({
        fr: "↑↓ choisir    ← → colonne    Entrée valider    Échap retour    F9 hub",
        eng: "↑↓ select    ← → column    Enter confirm    Esc back    F9 hub",
        jap: "↑↓ せんたく    ← →    決定    キャンセル    F9"
    }));
    draw_set_color(c_white);
}

/// @description Tests de la machine (géométrie, nav, survol, Échap). Appelés avec les tests Lien.
function combat_menu_run_ui_tests(_fail) {
    _fail = combat_menu_test_check(_fail, combat_menu_effet_racine("", "capacites") == "page", "effet page");
    _fail = combat_menu_test_check(_fail, combat_menu_effet_racine("", "deplacement") == "page", "effet depl");
    _fail = combat_menu_test_check(_fail, combat_menu_effet_racine("", "changer") == "page", "effet changer");
    _fail = combat_menu_test_check(_fail, combat_menu_effet_racine("", "passer") == "direct", "effet passer");
    _fail = combat_menu_test_check(_fail, combat_menu_effet_racine("", "read") == "direct", "effet read");
    _fail = combat_menu_test_check(_fail, combat_menu_effet_racine("", "capturer") == "direct", "effet capture");
    _fail = combat_menu_test_check(_fail, combat_menu_effet_racine("cible", "read_cible") == "choisir_cible", "effet cible");
    _fail = combat_menu_test_check(_fail, combat_menu_effet_racine("prediction", "deplacement") == "valider_read", "effet prediction");
    _fail = combat_menu_test_check(_fail, combat_menu_effet_racine("bonus", "capacites") == "page", "effet bonus");

    _fail = combat_menu_test_check(_fail, combat_menu_echap("") == "intention", "echap racine");
    _fail = combat_menu_test_check(_fail, combat_menu_echap("capacites") == "racine", "echap capacites");
    _fail = combat_menu_test_check(_fail, combat_menu_echap("deplacement") == "racine", "echap depl");
    _fail = combat_menu_test_check(_fail, combat_menu_echap("actions") == "creatures", "echap actions");
    _fail = combat_menu_test_check(_fail, combat_menu_echap("resume") == "actions", "echap resume");
    _fail = combat_menu_test_check(_fail, combat_menu_echap("avertissement") == "annuler", "echap warn");
    _fail = combat_menu_test_check(_fail, combat_menu_echap("switch_ko") == "bloquer", "echap ko");

    _fail = combat_menu_test_check(_fail, combat_menu_page_modale("switch_ko"), "modale ko");
    _fail = combat_menu_test_check(_fail, combat_menu_page_modale("avertissement"), "modale warn");
    _fail = combat_menu_test_check(_fail, combat_menu_page_modale("capacites"), "capacites sans colonne d'avant");
    _fail = combat_menu_test_check(_fail, !combat_menu_page_modale(""), "racine pas modale");

    var _m = combat_menu_modele();
    _fail = combat_menu_test_check(_fail, _m.page_x >= _m.x + _m.w, "colonnes separees");
    var _aj = combat_menu_ancrer(800, 360, "joueur", 1280, 720, 4, 0);
    _fail = combat_menu_test_check(_fail, _aj.x + _aj.w < 800, "menu joueur a gauche du sprite");
    var _ae = combat_menu_ancrer(400, 360, "ennemi", 1280, 720, 4, 3);
    _fail = combat_menu_test_check(_fail, _ae.x > 400, "menu ennemi a droite du sprite");
    _fail = combat_menu_test_check(_fail, _ae.page_x >= _ae.x + _ae.w, "ancre separe les colonnes");

    var _rs = combat_menu_rects_colonne(10, 20, 2, 100, 40, 6);
    _fail = combat_menu_test_check(_fail, combat_menu_hit(_rs, 10, 20) == 0, "coin inclus");
    _fail = combat_menu_test_check(_fail, combat_menu_hit(_rs, 110, 60) == 0, "bord bas droit");
    _fail = combat_menu_test_check(_fail, combat_menu_hit(_rs, 111, 60) == -1, "hors bord");
    _fail = combat_menu_test_check(_fail, combat_menu_hit(_rs, 10, 66) == 1, "deuxieme bouton");

    var _lay = combat_menu_layout("actions", 8, 10, 1280, 720);
    _fail = combat_menu_test_check(_fail, combat_menu_rects_separent(_lay.root, _lay.page), "8+10 sans chevauchement");
    var _c0 = _lay.root[0];
    var _cx = (_c0.x1 + _c0.x2) * 0.5;
    var _cy = (_c0.y1 + _c0.y2) * 0.5;
    _fail = combat_menu_test_check(_fail, combat_menu_hit(_lay.root, _cx, _cy) == 0, "clic racine");
    _fail = combat_menu_test_check(_fail, combat_menu_hit(_lay.page, _cx, _cy) == -1, "racine pas sur la page");
    var _p0 = _lay.page[0];
    var _px = (_p0.x1 + _p0.x2) * 0.5;
    var _py = (_p0.y1 + _p0.y2) * 0.5;
    _fail = combat_menu_test_check(_fail, combat_menu_hit(_lay.page, _px, _py) == 0, "clic page");
    _fail = combat_menu_test_check(_fail, combat_menu_hit(_lay.root, _px, _py) == -1, "page pas sur la racine");

    var _cap = combat_menu_layout("capacites", 8, 5, 1280, 720);
    _fail = combat_menu_test_check(_fail, array_length(_cap.root) == 0 && array_length(_cap.page) == 5, "capacites sans racine");
    var _ko = combat_menu_layout("switch_ko", 5, 3, 1280, 720);
    _fail = combat_menu_test_check(_fail, array_length(_ko.root) == 0 && array_length(_ko.page) == 3, "ko sans racine");
    var _aw = combat_menu_layout("avertissement", 5, 2, 1280, 720);
    _fail = combat_menu_test_check(_fail, array_length(_aw.root) == 0 && array_length(_aw.page) == 2, "warn sans racine");
    _fail = combat_menu_test_check(_fail, _aw.page[0].x2 < _aw.page[1].x1, "oui et non separes");
    _fail = combat_menu_test_check(_fail, _aw.page[0].x1 >= 0 && _aw.page[1].x2 <= 1280, "warn dans l'ecran");

    var _n = combat_menu_nav("racine", 0, 0, 3, 4, "down", false, false);
    _fail = combat_menu_test_check(_fail, _n.focus == "racine" && _n.i_racine == 1, "nav bas");
    _n = combat_menu_nav("racine", 0, 0, 3, 4, "up", false, false);
    _fail = combat_menu_test_check(_fail, _n.i_racine == 2, "nav wrap");
    _n = combat_menu_nav("racine", 1, 0, 3, 4, "right", false, false);
    _fail = combat_menu_test_check(_fail, _n.focus == "page", "nav page");
    _n = combat_menu_nav("page", 1, 2, 3, 4, "left", false, false);
    _fail = combat_menu_test_check(_fail, _n.focus == "racine" && _n.i_page == 2, "nav racine garde l'index");
    _n = combat_menu_nav("racine", 0, 0, 3, 0, "right", false, false);
    _fail = combat_menu_test_check(_fail, _n.focus == "racine", "droite sans page");
    _n = combat_menu_nav("page", 0, 1, 3, 2, "left", true, false);
    _fail = combat_menu_test_check(_fail, _n.focus == "page" && _n.i_page == 1, "ko ignore gauche");
    _n = combat_menu_nav("page", 0, 0, 3, 2, "right", true, true);
    _fail = combat_menu_test_check(_fail, _n.i_page == 1, "warn droite");

    var _s = combat_menu_sync_souris(-1, 2, -1, -1, "racine", 0, 0);
    _fail = combat_menu_test_check(_fail, _s.focus == "page" && _s.i_page == 2, "survol sans bouger");
    _s = combat_menu_sync_souris(-1, 2, -1, 2, "page", 0, 3);
    _fail = combat_menu_test_check(_fail, _s.focus == "page" && _s.i_page == 3, "curseur immobile garde le clavier");
    _s = combat_menu_sync_souris(1, -1, -1, 2, "page", 0, 3);
    _fail = combat_menu_test_check(_fail, _s.focus == "racine" && _s.i_racine == 1, "entree sur la racine");

    _fail = combat_menu_test_check(_fail, combat_menu_racine_ouverte("capacites", "capacites"), "marque capacites");
    _fail = combat_menu_test_check(_fail, combat_menu_racine_ouverte("actions", "changer"), "marque changer");
    _fail = combat_menu_test_check(_fail, !combat_menu_racine_ouverte("deplacement", "capacites"), "pas de marque croisee");

    var _items_d = [
        combat_menu_item("case", "a", true, 0),
        combat_menu_item("case", "b", true, 2),
        combat_menu_item("retour", "Annuler", true, undefined)
    ];
    _fail = combat_menu_test_check(_fail, combat_menu_deplacement_pas(_items_d, 0, true) == 1, "depl case suivante");
    _fail = combat_menu_test_check(_fail, combat_menu_deplacement_pas(_items_d, 1, true) == 0, "depl saute annuler");
    var _ar = combat_menu_deplacement_annuler_rect(1280, 720);
    _fail = combat_menu_test_check(_fail, _ar.y1 > 720 * 0.85, "annuler sous le terrain");
    _fail = combat_menu_test_check(_fail, combat_cam_mob_camp(true, true, "", "joueur") == "ennemi", "mob autre camp");
    _fail = combat_menu_test_check(_fail, combat_cam_mob_camp(true, true, "ennemi", "joueur") == "joueur", "mob alterne joueur");
    _fail = combat_menu_test_check(_fail, combat_cam_mob_camp(true, true, "joueur", "") == "ennemi", "mob alterne ennemi");
    _fail = combat_menu_test_check(_fail, combat_cam_mob_camp(false, true, "joueur", "joueur") == "ennemi", "mob seul ennemi");
    var _cd = jeu_souris_avancer(0, false, true, false, 16);
    _fail = combat_menu_test_check(_fail, _cd.reste == 30000 && !_cd.court, "souris 30s sans bouger");
    _cd = jeu_souris_avancer(30000, false, false, true, 16);
    _fail = combat_menu_test_check(_fail, _cd.reste == 2000 && _cd.court, "souris 2s si elle bouge");
    _cd = jeu_souris_avancer(2000, true, false, true, 500);
    _fail = combat_menu_test_check(_fail, _cd.reste == 1500, "le mouvement ne relance pas les 2s");
    _cd = jeu_souris_avancer(1500, true, true, false, 16);
    _fail = combat_menu_test_check(_fail, _cd.reste == 30000 && !_cd.court, "une touche relance 30s");
    var _qs = debug_menu_quitte_scope(false, false);
    _fail = combat_menu_test_check(_fail, !_qs.sortir && !_qs.arm, "sous-menu ignore la souris dehors");
    _qs = debug_menu_quitte_scope(false, true);
    _fail = combat_menu_test_check(_fail, _qs.arm && !_qs.sortir, "entrer dans le sous-menu arme");
    _qs = debug_menu_quitte_scope(true, false);
    _fail = combat_menu_test_check(_fail, _qs.sortir, "sortir du scope quitte");
    _fail = combat_menu_test_check(_fail, formule_test_vecteur(), "formule 50x40 / 3x50");
    _fail = combat_menu_test_check(_fail, combat_pa_doit_reprendre(true, "capacite", 1, 2), "2 points : rejoue");
    _fail = combat_menu_test_check(_fail, !combat_pa_doit_reprendre(true, "capacite", 1, 0), "0 point : tour suivant");
    _fail = combat_menu_test_check(_fail, !combat_pa_doit_reprendre(true, "passer", 0, 2), "passer termine");
    _fail = combat_menu_test_check(_fail, !combat_pa_doit_reprendre(false, "capacite", 1, 2), "sans points d'action");
    _fail = combat_menu_test_check(_fail, combat_analyse_test(), "analyse panneau, zoom, tours");
    return _fail;
}
