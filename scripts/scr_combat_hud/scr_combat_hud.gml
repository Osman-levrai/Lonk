// ============================================================
// scr_combat_hud — Helpers visuels pour le combat tactique
// Écran de fin : docs/03-combat.md — aperçu au lancement : docs/08-debug-menus.md
// ============================================================

/// @description Fond HUD fixe (écran) — couleur de base uniquement ; zones dessinées avec la caméra dans scr_draw_terrain.
function combat_hud_fond_terrain() {
    if (aventure_combat_sur_place()) return;
    var gw = display_get_gui_width();
    var gh = display_get_gui_height();

    draw_set_alpha(1);
    draw_set_color(make_color_rgb(10, 12, 22));
    draw_rectangle(0, 0, gw, gh, false);

    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(c_white);
    draw_set_alpha(1);
}

function combat_hud_terrain_zone_bounds(_case_debut, _case_fin, _gw, _gh, _pad_x, _pad_y) {
    var _x0 = 99999;
    var _y0 = 99999;
    var _x1 = -99999;
    var _y1 = -99999;
    for (var _c = _case_debut; _c <= _case_fin; _c++) {
        for (var _s = 0; _s < 3; _s++) {
            var _pos = get_pos_terrain_case(_c, _s, _gw, _gh);
            var _t = combat_cam_transform_pos(_pos.x, _pos.y);
            _x0 = min(_x0, _t.x - _pad_x);
            _y0 = min(_y0, _t.y - _pad_y);
            _x1 = max(_x1, _t.x + _pad_x);
            _y1 = max(_y1, _t.y + _pad_y);
        }
    }
    return { x0: _x0, y0: _y0, x1: _x1, y1: _y1 };
}

/// @description Fonds joueur/ennemi, séparateur et labels — suit le zoom (combat_cam_transform_pos).
function combat_hud_draw_terrain_zones() {
    if (aventure_combat_sur_place()) return;
    var gw = display_get_gui_width();
    var gh = display_get_gui_height();
    var _pad_x = 58;
    var _pad_y = 42;

    var _bj = combat_hud_terrain_zone_bounds(0, 2, gw, gh, _pad_x, _pad_y);
    var _be = combat_hud_terrain_zone_bounds(3, 5, gw, gh, _pad_x, _pad_y);

    draw_set_alpha(1);
    draw_set_color(make_color_rgb(16, 22, 38));
    draw_rectangle(_bj.x0, _bj.y0, _bj.x1, _bj.y1, false);
    draw_set_color(make_color_rgb(32, 14, 18));
    draw_rectangle(_be.x0, _be.y0, _be.x1, _be.y1, false);

    var _p2 = get_pos_terrain_case(2, 1, gw, gh);
    var _p3 = get_pos_terrain_case(3, 1, gw, gh);
    var _sep_x = (_p2.x + _p3.x) * 0.5;
    var _y_haut = gh * 0.12;
    var _y_bas = gh * 0.88;
    var _ts0 = combat_cam_transform_pos(_sep_x, _y_haut);
    var _ts1 = combat_cam_transform_pos(_sep_x, _y_bas);

    draw_set_color(make_color_rgb(35, 40, 60));
    draw_line_width(_ts0.x, _ts0.y, _ts1.x, _ts1.y, 3);
    draw_set_color(make_color_rgb(70, 78, 110));
    draw_line_width(_ts0.x, _ts0.y, _ts1.x, _ts1.y, 1);

    var _labels = ["G", "C", "D", "G", "C", "D"];
    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_valign(fa_top);
    for (var _c = 0; _c <= 5; _c++) {
        var _lp = get_pos_terrain_case(_c, 0, gw, gh);
        var _lt = combat_cam_transform_pos(_lp.x, gh * 0.06);
        var _camp_joueur = (_c <= 2);
        draw_set_color(_camp_joueur ? make_color_rgb(80, 130, 200) : make_color_rgb(200, 90, 90));
        draw_text(_lt.x, _lt.y, _labels[_c]);
    }

    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(c_white);
    draw_set_alpha(1);
}

/// @description Panneau opaque avec bordure (fond UI, ne masque pas les boutons par-dessus).
function combat_hud_panel(_x1, _y1, _x2, _y2, _border = make_color_rgb(70, 90, 140)) {
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(14, 18, 32));
    draw_rectangle(_x1, _y1, _x2, _y2, false);
    draw_set_color(_border);
    draw_rectangle(_x1, _y1, _x2, _y2, true);
    draw_set_color(make_color_rgb(45, 55, 85));
    draw_rectangle(_x1 + 1, _y1 + 1, _x2 - 1, _y2 - 1, true);
    draw_set_color(c_white);
}

/// @description Barre de PV centrée.
function combat_hud_barre_hp(_cx, _y, _hp, _hp_max, _w = 84) {
    if (_hp_max <= 0) return;
    var bh = 8;
    var ratio = clamp(_hp / _hp_max, 0, 1);
    var x1 = _cx - _w / 2;
    var x2 = _cx + _w / 2;
    var col = merge_color(c_red, c_lime, ratio);

    draw_set_color(c_black);
    draw_rectangle(x1 - 2, _y - 2, x2 + 2, _y + bh + 2, false);
    draw_set_color(make_color_rgb(24, 28, 42));
    draw_rectangle(x1, _y, x2, _y + bh, false);
    draw_set_color(col);
    draw_rectangle(x1, _y, x1 + _w * ratio, _y + bh, false);
    draw_set_alpha(0.3);
    draw_set_color(c_white);
    draw_rectangle(x1, _y, x2, _y + 2, false);
    draw_set_alpha(1);
    draw_set_color(c_white);
}

/// @description Bannière de tour en bas de l'écran.
function combat_hud_banniere_tour(_titre, _sous_titre = "") {
    var gw = display_get_gui_width();
    var gh = display_get_gui_height();
    var bw = min(gw - 80, 520);
    var bh = (_sous_titre != "") ? 54 : 38;
    var by = gh - 28;
    combat_hud_panel(gw / 2 - bw / 2, by - bh / 2, gw / 2 + bw / 2, by + bh / 2, make_color_rgb(170, 150, 55));
    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_color(make_color_rgb(255, 225, 100));
    draw_text(gw / 2, by - (_sous_titre != "" ? 9 : 0), _titre);
    if (_sous_titre != "") {
        draw_set_color(c_white);
        draw_text(gw / 2, by + 11, _sous_titre);
    }
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(c_white);
}

/// @description Bandeau d'info en haut (ciblage, etc.).
function combat_hud_bandeau_haut(_titre, _sous = "") {
    var gw = display_get_gui_width();
    combat_hud_panel(16, 8, gw - 16, (_sous != "") ? 58 : 36, make_color_rgb(90, 110, 170));
    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_color(c_white);
    draw_text(gw / 2, 14, _titre);
    if (_sous != "") {
        draw_set_color(make_color_rgb(200, 200, 220));
        draw_text(gw / 2, 34, _sous);
    }
    draw_set_halign(fa_left);
}

/// @description Titre de section dans un panneau latéral.
function combat_hud_titre_section(_x, _y, _texte) {
    draw_set_color(make_color_rgb(130, 150, 210));
    draw_text(_x, _y, "— " + _texte + " —");
}

/// @description Bannière de tour courante (lit obj_combat).
function combat_hud_banniere_tour_actuelle() {
    if (!instance_exists(obj_combat)) return;
    var oc = obj_combat;
    var _acteur = noone;
    var _camp = oc.tour_actuel;

    if (combat_planning_global_active(oc)) {
        _acteur = combat_planning_queue_current_acteur(oc);
        _camp = instance_exists(_acteur) ? get_actor_team(_acteur) : oc.tour_actuel;
    } else if (array_length(oc.sequence) == 0) {
        return;
    } else {
        var etape = oc.sequence[oc.sequence_index];
        var est_dresseur = (etape == "dresseur");
        var dresseur_actif = (oc.tour_actuel == "joueur") ? oc.dresseur_joueur : oc.dresseur_ennemie;
        if (est_dresseur) {
            _acteur = dresseur_actif;
        } else {
            var idx = get_creature_index(etape);
            _acteur = combat_get_creature(oc.tour_actuel, idx);
        }
        _camp = oc.tour_actuel;
    }

    var nom_acteur = instance_exists(_acteur) ? oc.langue_get(_acteur.name) : "?";
    var _titre;
    if (variable_global_exists("combat_pvp") && global.combat_pvp) {
        _titre = (_camp == "joueur") ? "Joueur 1" : "Joueur 2";
    } else if (combat_camp_est_humain(_camp)) {
        _titre = "Votre tour";
    } else {
        _titre = "Tour IA";
    }
    combat_hud_banniere_tour(
        _titre,
        nom_acteur + " agit"
    );
}

/// @description Terrain + bannière (couche arrière des sous-menus combat).
function combat_hud_dessiner_scene(_surlignage = []) {
    scr_draw_terrain(_surlignage);
    combat_hud_banniere_tour_actuelle();
    draw_set_alpha(1);
    draw_set_color(c_white);
}

function combat_avertissement_ouvert() {
    if (!instance_exists(obj_combat)) return false;
    if (variable_instance_exists(obj_combat, "menu_page") && obj_combat.menu_page == "avertissement") return true;
    return instance_exists(obj_combat.menu_avertissement) && obj_combat.menu_avertissement.actif;
}

// --- Panneau ordre d'action (mode vitesse dynamique) ---

function combat_ordre_hud_reset() {
    global.combat_ordre_hud = {
        open: false,
        focus: 0,
        entries: [],
        source: "preview"
    };
}

function combat_ordre_hud_state() {
    if (!variable_global_exists("combat_ordre_hud") || !is_struct(global.combat_ordre_hud)) {
        combat_ordre_hud_reset();
    }
    return global.combat_ordre_hud;
}

function combat_ordre_hud_build_preview_from_field() {
    if (instance_exists(obj_combat) && combat_planning_global_active(obj_combat)) {
        var _sorted = [];
        var _q = obj_combat.planning_global;
        var _idx = obj_combat.planning_global_index;
        for (var p = 0; p < array_length(_q); p++) {
            var _a = _q[p].acteur;
            if (!instance_exists(_a)) continue;
            var _nom = obj_combat.langue_get(_a.name);
            array_push(_sorted, {
                nom: _nom,
                camp: _q[p].camp,
                rank: string(p + 1) + (p == _idx ? " ◀" : ""),
                priority: 0,
                vitesse: _q[p].vit,
                type_action: "planif",
                acteur: _a
            });
        }
        return _sorted;
    }

    var _entries = [];
    var _all = get_tous_acteurs();
    for (var i = 0; i < array_length(_all); i++) {
        var _a = _all[i].acteur;
        if (!instance_exists(_a)) continue;
        var _pseudo = {
            acteur: _a,
            type_action: "apercu",
            data: {},
            priority: 0
        };
        combat_action_apply_priority_speed(_pseudo);
        var _nom = instance_exists(obj_combat) ? obj_combat.langue_get(_a.name) : "?";
        array_push(_entries, {
            nom: _nom,
            camp: _all[i].equipe,
            priority: _pseudo.priority,
            vitesse: _pseudo.vitesse,
            type_action: "apercu",
            acteur: _a
        });
    }
    var _acts = [];
    for (var j = 0; j < array_length(_entries); j++) {
        array_push(_acts, {
            acteur: _entries[j].acteur,
            type_action: _entries[j].type_action,
            data: {},
            priority: _entries[j].priority,
            vitesse: _entries[j].vitesse,
            tie_order_index: j
        });
    }
    combat_sort_actions_turn_order(_acts);
    var _sorted = [];
    for (var k = 0; k < array_length(_acts); k++) {
        var _ac = _acts[k];
        var _nom2 = instance_exists(obj_combat) ? obj_combat.langue_get(_ac.acteur.name) : "?";
        var _camp = get_actor_team(_ac.acteur);
        array_push(_sorted, {
            nom: _nom2,
            camp: _camp,
            rank: combat_ordre_hud_rank_label(_acts, k),
            priority: _ac.priority,
            vitesse: _ac.vitesse,
            type_action: _ac.type_action,
            acteur: _ac.acteur
        });
    }
    return _sorted;
}

function combat_ordre_hud_rank_label(_actions, _index) {
    var _ranks = combat_order_compute_ranks(_actions);
    var _r = _ranks[_index];
    var _tie = false;
    if (_index > 0 && combat_actions_tie_equal(_actions[_index - 1], _actions[_index])) _tie = true;
    if (_index < array_length(_actions) - 1 && combat_actions_tie_equal(_actions[_index], _actions[_index + 1])) _tie = true;
    return string(_r) + (_tie ? "=" : "");
}

function combat_ordre_hud_set_queue(_actions) {
    if (!combat_ordre_dynamique_active()) return;
    var _h = combat_ordre_hud_state();
    _h.entries = [];
    _h.source = "queue";
    for (var i = 0; i < array_length(_actions); i++) {
        var _a = _actions[i];
        if (!is_struct(_a)) continue;
        var _nom = combat_debug_actor_name(_a.acteur);
        var _camp = instance_exists(_a.acteur) ? get_actor_team(_a.acteur) : "";
        var _why = "";
        if (i > 0) {
            if (combat_actions_tie_equal(_actions[i - 1], _a)) {
                _why = "Ex-aequo (rang " + combat_ordre_hud_rank_label(_actions, i) + ")";
            } else {
                _why = combat_order_explain_first_before_second(_actions[i - 1], _a);
            }
        }
        array_push(_h.entries, {
            nom: _nom,
            camp: _camp,
            rank: combat_ordre_hud_rank_label(_actions, i),
            priority: variable_struct_exists(_a, "priority") ? _a.priority : 0,
            vitesse: variable_struct_exists(_a, "vitesse") ? _a.vitesse : 0,
            type_action: _a.type_action,
            acteur: _a.acteur,
            why: _why
        });
    }
    _h.focus = clamp(_h.focus, 0, max(0, array_length(_h.entries) - 1));
}

function combat_ordre_hud_refresh_preview() {
    if (!combat_ordre_dynamique_active()) return;
    var _h = combat_ordre_hud_state();
    if (_h.source == "queue" && array_length(_h.entries) > 0) return;
    _h.entries = combat_ordre_hud_build_preview_from_field();
    for (var i = 0; i < array_length(_h.entries); i++) {
        if (i == 0) _h.entries[i].why = "Premier si tout le monde attaque (priorité 0)";
        else {
            var _p = { acteur: _h.entries[i - 1].acteur, priority: _h.entries[i - 1].priority,
                vitesse: _h.entries[i - 1].vitesse, type_action: _h.entries[i - 1].type_action, data: {} };
            var _c = { acteur: _h.entries[i].acteur, priority: _h.entries[i].priority,
                vitesse: _h.entries[i].vitesse, type_action: _h.entries[i].type_action, data: {} };
            _h.entries[i].why = combat_order_explain_first_before_second(_p, _c);
        }
    }
    _h.source = "preview";
}

function combat_ordre_hud_step() {
    if (!combat_ordre_dynamique_active()) return;
    var _h = combat_ordre_hud_state();
    var _ctrl = instance_find(obj_turnBasedController, 0);
    if (!instance_exists(_ctrl)) return;

    if (_ctrl.etat_combat == "ORDRE_EGALITE" && _ctrl.ordre_egalite_waiting_human) return;

    if (_ctrl.etat_combat == "PLANNING") {
        if (_h.source == "queue") {
            _h.source = "preview";
            _h.entries = [];
        }
        combat_ordre_hud_refresh_preview();
    }

    var _gw = display_get_gui_width();
    var _btn = combat_ordre_hud_button_rect();
    var _mx = device_mouse_x_to_gui(0);
    var _my = device_mouse_y_to_gui(0);
    if (jeu_souris_prete() && mouse_check_button_pressed(mb_left) && point_in_rectangle(_mx, _my, _btn.x1, _btn.y1, _btn.x2, _btn.y2)) {
        _h.open = !_h.open;
        if (_h.open) _h.focus = 0;
    }

    if (!_h.open) return;
    var _n = array_length(_h.entries);
    if (_n <= 0) return;

    if (InputPressed(INPUT_VERB.UP)) _h.focus = (_h.focus + _n - 1) mod _n;
    if (InputPressed(INPUT_VERB.DOWN)) _h.focus = (_h.focus + 1) mod _n;

    var _panel = combat_ordre_hud_panel_rect();
    if (jeu_souris_prete() && point_in_rectangle(_mx, _my, _panel.x1, _panel.y1, _panel.x2, _panel.y2)) {
        var _row_h = 36;
        var _y0 = _panel.y1 + 36;
        var _idx = floor((_my - _y0) / _row_h);
        if (_idx >= 0 && _idx < _n) _h.focus = _idx;
    }
}

function combat_ordre_hud_button_rect() {
    var _gw = display_get_gui_width();
    return { x1: _gw - 148, y1: 10, x2: _gw - 12, y2: 42 };
}

function combat_ordre_hud_panel_rect() {
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _h = min(320, _gh - 120);
    return { x1: _gw - 300, y1: 48, x2: _gw - 12, y2: 48 + _h };
}

function combat_ordre_hud_draw() {
    if (!combat_ordre_dynamique_active()) return;
    var _h = combat_ordre_hud_state();
    var _btn = combat_ordre_hud_button_rect();
    var _on = _h.open;
    var _mx = device_mouse_x_to_gui(0);
    var _my = device_mouse_y_to_gui(0);
    var _hover = jeu_souris_menu_ok() && point_in_rectangle(_mx, _my, _btn.x1, _btn.y1, _btn.x2, _btn.y2);

    draw_set_alpha(1);
    draw_set_color(_on || _hover ? make_color_rgb(55, 85, 140) : make_color_rgb(22, 28, 48));
    draw_rectangle(_btn.x1, _btn.y1, _btn.x2, _btn.y2, false);
    draw_set_color(make_color_rgb(120, 160, 230));
    draw_rectangle(_btn.x1, _btn.y1, _btn.x2, _btn.y2, true);
    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_color(c_white);
    draw_text((_btn.x1 + _btn.x2) * 0.5, (_btn.y1 + _btn.y2) * 0.5, _on ? "Ordre ▲" : "Ordre ▼");
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);

    if (!_h.open) return;

    var _panel = combat_ordre_hud_panel_rect();
    combat_hud_panel(_panel.x1, _panel.y1, _panel.x2, _panel.y2, make_color_rgb(100, 180, 255));
    draw_set_color(make_color_rgb(150, 210, 255));
    draw_text(_panel.x1 + 12, _panel.y1 + 8, "Ordre d'action (vit. / priorité)");
    draw_set_color(make_color_rgb(140, 150, 175));
    var _sub = (_h.source == "queue") ? "Tour en cours — file réelle" : "Aperçu (attaques prio 0)";
    draw_text(_panel.x1 + 12, _panel.y1 + 24, _sub);

    var _entries = _h.entries;
    var _row_h = 36;
    var _y0 = _panel.y1 + 40;
    for (var i = 0; i < array_length(_entries); i++) {
        var _e = _entries[i];
        var _y = _y0 + i * _row_h;
        if (_y + _row_h > _panel.y2 - 8) break;
        var _sel = (i == _h.focus);
        if (_sel) {
            draw_set_color(make_color_rgb(40, 60, 100));
            draw_rectangle(_panel.x1 + 6, _y, _panel.x2 - 6, _y + _row_h - 4, false);
        }
        var _col = (_e.camp == "joueur") ? make_color_rgb(120, 180, 255) : make_color_rgb(255, 140, 140);
        draw_set_color(_col);
        var _rk = variable_struct_exists(_e, "rank") ? _e.rank : string(i + 1);
        draw_text(_panel.x1 + 12, _y + 4, _rk + ". " + _e.nom);
        draw_set_color(make_color_rgb(180, 190, 210));
        draw_text(_panel.x1 + 12, _y + 18, "P" + string(_e.priority) + " · Vit " + string(_e.vitesse));
    }

    if (_h.focus >= 0 && _h.focus < array_length(_entries)) {
        var _why = _entries[_h.focus].why;
        if (is_string(_why) && _why != "") {
            draw_set_color(make_color_rgb(255, 220, 120));
            draw_text_ext(_panel.x1 + 10, _panel.y2 - 52, _why, 14, _panel.x2 - _panel.x1 - 20);
        }
    }
    draw_set_color(c_white);
}

/// @description Pose le panneau dans le couloir entre les zones joueur et ennemi.
///              _gap_l = bord droit zone joueur, _gap_r = bord gauche zone ennemi (écran).
function combat_ordre_panel_dans_couloir(_gap_l, _gap_r, _camp, _pw, _ph, _gw, _gh, _y_mid) {
    var _marge = 10;
    var _x1 = (_camp == "ennemi") ? (_gap_r - _marge - _pw) : (_gap_l + _marge);
    if ((_gap_r - _gap_l) < _pw + _marge * 2) {
        _x1 = (_gap_l + _gap_r) * 0.5 - _pw * 0.5;
    }
    _x1 = clamp(_x1, 12, max(12, _gw - _pw - 12));
    var _y1 = _y_mid - _ph * 0.5;
    var _y_min = 52;
    var _y_max = _gh - 92 - _ph;
    if (_y_max < _y_min) _y_max = _y_min;
    _y1 = clamp(_y1, _y_min, _y_max);
    return { x1: _x1, y1: _y1, x2: _x1 + _pw, y2: _y1 + _ph };
}

/// @description Géométrie du choix d'ordre : couloir central, calé vers le camp qui décide.
function combat_ordre_egalite_layout(_ctrl) {
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _n = array_length(_ctrl.ordre_egalite_local);
    var _row_h = 34;
    var _header = 46;
    var _footer = 44;
    var _ph = _header + _n * _row_h + _footer;
    var _pw = 228;
    var _zj = combat_hud_terrain_zone_bounds(0, 2, _gw, _gh, 58, 42);
    var _ze = combat_hud_terrain_zone_bounds(3, 5, _gw, _gh, 58, 42);
    var _gap = _ze.x0 - _zj.x1;
    if (_gap < _pw + 20) _pw = max(168, _gap - 20);

    var _ysum = 0;
    var _yc = 0;
    for (var i = 0; i < _n; i++) {
        var _a = _ctrl.ordre_egalite_local[i].acteur;
        if (!instance_exists(_a)) continue;
        var _p = combat_cam_acteur_pos(_a);
        var _t = combat_cam_transform_pos(_p.x, _p.y);
        _ysum += _t.y;
        _yc++;
    }
    var _ymid = (_yc > 0) ? (_ysum / _yc) : (_gh * 0.5);
    var _camp = _ctrl.ordre_egalite_decider_camp;
    var _box = combat_ordre_panel_dans_couloir(_zj.x1, _ze.x0, _camp, _pw, _ph, _gw, _gh, _ymid);

    var _rows = [];
    for (var r = 0; r < _n; r++) {
        var _ry = _box.y1 + _header + r * _row_h;
        array_push(_rows, { x1: _box.x1 + 8, y1: _ry, x2: _box.x2 - 8, y2: _ry + _row_h - 4 });
    }
    return {
        box: _box,
        rows: _rows,
        valider: { x1: _box.x1 + 12, y1: _box.y2 - 34, x2: _box.x2 - 12, y2: _box.y2 - 8 }
    };
}

function combat_ordre_clic(_rect) {
    if (!jeu_souris_prete()) return false;
    if (!mouse_check_button_pressed(mb_left) || !debug_menu_mouse_ready()) return false;
    return point_in_rectangle(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0),
        _rect.x1, _rect.y1, _rect.x2, _rect.y2);
}

function combat_ordre_egalite_step(_ctrl) {
    if (!instance_exists(_ctrl) || _ctrl.etat_combat != "ORDRE_EGALITE") return;
    if (!_ctrl.ordre_egalite_waiting_human) return;

    var _local = _ctrl.ordre_egalite_local;
    var _n = array_length(_local);
    if (_n <= 0) return;

    var _lay = combat_ordre_egalite_layout(_ctrl);
    for (var ri = 0; ri < array_length(_lay.rows); ri++) {
        if (combat_ordre_clic(_lay.rows[ri])) _ctrl.ordre_egalite_focus = ri;
    }

    if (InputPressed(INPUT_VERB.UP) && _ctrl.ordre_egalite_focus > 0) {
        var _f = _ctrl.ordre_egalite_focus;
        var _tmp = _local[_f];
        _local[_f] = _local[_f - 1];
        _local[_f - 1] = _tmp;
        _ctrl.ordre_egalite_focus--;
    }
    if (InputPressed(INPUT_VERB.DOWN) && _ctrl.ordre_egalite_focus < _n - 1) {
        var _f2 = _ctrl.ordre_egalite_focus;
        var _tmp2 = _local[_f2];
        _local[_f2] = _local[_f2 + 1];
        _local[_f2 + 1] = _tmp2;
        _ctrl.ordre_egalite_focus++;
    }
    if (InputPressed(INPUT_VERB.ACCEPT) || combat_ordre_clic(_lay.valider)) {
        _ctrl.ordre_egalite_local = _local;
        combat_ordre_egalite_confirm_human(_ctrl);
        return;
    }
    _ctrl.ordre_egalite_local = _local;
}

function combat_ordre_egalite_draw(_ctrl) {
    if (!instance_exists(_ctrl) || _ctrl.etat_combat != "ORDRE_EGALITE") return;
    if (!_ctrl.ordre_egalite_waiting_human) return;

    var _lay = combat_ordre_egalite_layout(_ctrl);
    var _box = _lay.box;
    var _local = _ctrl.ordre_egalite_local;

    combat_hud_panel(_box.x1, _box.y1, _box.x2, _box.y2, make_color_rgb(255, 200, 90));
    draw_set_font(fnt_base);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(make_color_rgb(255, 209, 102));
    draw_text(_box.x1 + 10, _box.y1 + 8, "Qui agit en premier ?");
    draw_set_color(make_color_rgb(150, 160, 185));
    var _dec = _ctrl.ordre_egalite_decider_camp;
    var _sous = "↑↓ · clic · Valider";
    if (_dec == "joueur") _sous = "Vous · ↑↓ · Valider";
    else if (_dec == "ennemi") _sous = "Joueur 2 · ↑↓ · Valider";
    draw_text(_box.x1 + 10, _box.y1 + 26, _sous);

    for (var i = 0; i < array_length(_local); i++) {
        if (i >= array_length(_lay.rows)) break;
        var _r = _lay.rows[i];
        var _sel = (i == _ctrl.ordre_egalite_focus);
        var _mx = device_mouse_x_to_gui(0);
        var _my = device_mouse_y_to_gui(0);
        var _hover = jeu_souris_prete() && point_in_rectangle(_mx, _my, _r.x1, _r.y1, _r.x2, _r.y2);
        if (_sel || _hover) {
            draw_set_color(_sel ? make_color_rgb(50, 75, 120) : make_color_rgb(32, 42, 68));
            draw_rectangle(_r.x1, _r.y1, _r.x2, _r.y2, false);
        }
        var _act = _local[i];
        var _nom = combat_debug_actor_name(_act.acteur);
        var _camp = instance_exists(_act.acteur) ? get_actor_team(_act.acteur) : "";
        draw_set_color(_camp == "joueur" ? make_color_rgb(130, 190, 255) : make_color_rgb(255, 150, 150));
        draw_text(_r.x1 + 6, _r.y1 + 2, string(i + 1) + "  " + debug_menu_clip_text(_nom, _r.x2 - _r.x1 - 16));
        draw_set_color(make_color_rgb(150, 160, 180));
        draw_text(_r.x1 + 6, _r.y1 + 15, "Vit " + string(_act.vitesse));
    }

    debug_menu_draw_button(_lay.valider.x1, _lay.valider.y1, _lay.valider.x2, _lay.valider.y2, "Valider", true, true);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(c_white);
}

// ------------------------------------------------------------
// Écran de fin — carte résultat (combat réel et aperçu du hub)
// ------------------------------------------------------------

function combat_fin_ids() {
    return ["victoire", "defaite", "capture"];
}

function combat_fin_labels() {
    return ["Victoire", "Défaite", "Capturé"];
}

function combat_fin_phrase(_resultat) {
    if (_resultat == "capture") return "La créature rejoint le PC.";
    if (_resultat == "defaite") return "Votre dresseur est K.O.";
    return "L'adversaire est K.O.";
}

function combat_fin_theme(_resultat) {
    if (_resultat == "defaite") {
        return { titre: "DÉFAITE", accent: make_color_rgb(255, 107, 138), encre: c_white };
    }
    if (_resultat == "capture") {
        return { titre: "CAPTURÉ", accent: make_color_rgb(69, 224, 160), encre: make_color_rgb(12, 28, 22) };
    }
    return { titre: "VICTOIRE", accent: make_color_rgb(255, 209, 102), encre: make_color_rgb(28, 20, 6) };
}

/// @description Rectangles partagés par le dessin et les clics.
function combat_fin_geom(_deux_boutons, _apercu = false) {
    var gw = display_get_gui_width();
    var gh = display_get_gui_height();
    var cw = min(860, gw - 48);
    var ch = min(540, gh - (_apercu ? 120 : 64));
    var x1 = (gw - cw) * 0.5;
    var y1 = (gh - ch) * 0.5 + (_apercu ? 18 : 0);
    var x2 = x1 + cw;
    var y2 = y1 + ch;
    var bh = 40;
    var bw = 200;
    var gap = 24;
    var by2 = y2 - 16;
    var by1 = by2 - bh;
    var _continuer, _hub;
    if (_deux_boutons) {
        var _total = bw * 2 + gap;
        var _bx = (gw - _total) * 0.5;
        _continuer = { x1: _bx, y1: by1, x2: _bx + bw, y2: by2 };
        _hub = { x1: _bx + bw + gap, y1: by1, x2: _bx + _total, y2: by2 };
    } else {
        var _bx1 = (gw - bw) * 0.5;
        _continuer = { x1: _bx1, y1: by1, x2: _bx1 + bw, y2: by2 };
        _hub = { x1: 0, y1: 0, x2: 0, y2: 0 };
    }
    return {
        gw: gw, gh: gh, x1: x1, y1: y1, x2: x2, y2: y2,
        pill_y: y1 - 44,
        continuer: _continuer,
        hub: _hub
    };
}

function combat_fin_texte_nom(_nom) {
    if (is_struct(_nom)) {
        var _lang = variable_global_exists("langue") ? global.langue : "fr";
        var _v = "";
        if (variable_struct_exists(_nom, _lang)) _v = string(_nom[$ _lang]);
        if (_v == "" && variable_struct_exists(_nom, "fr")) _v = string(_nom.fr);
        if (_v == "") _v = "?";
        return _v;
    }
    return string(_nom);
}

function combat_fin_hp_data(_data) {
    if (is_struct(_data) && variable_struct_exists(_data, "stats") && is_struct(_data.stats)
    && variable_struct_exists(_data.stats, "hp")) {
        return max(1, _data.stats.hp);
    }
    return 40;
}

function combat_fin_ligne_inst(_inst, _role) {
    if (!instance_exists(_inst)) return undefined;
    var _hp = variable_instance_exists(_inst, "hp") ? _inst.hp : 0;
    var _mx = variable_instance_exists(_inst, "hp_max") ? _inst.hp_max : 1;
    return {
        nom: combat_debug_actor_name(_inst),
        hp: max(0, _hp),
        hp_max: max(1, _mx),
        role: _role,
        tag: ""
    };
}

function combat_fin_lignes_camp(_dresseur, _equipe) {
    var _rows = [];
    var _d = combat_fin_ligne_inst(_dresseur, "Dresseur");
    if (is_struct(_d)) array_push(_rows, _d);
    if (instance_exists(_equipe) && variable_instance_exists(_equipe, "creatures")) {
        var _cs = _equipe.creatures;
        for (var i = 0; i < array_length(_cs); i++) {
            var _r = combat_fin_ligne_inst(_cs[i], "");
            if (is_struct(_r)) array_push(_rows, _r);
        }
    }
    return _rows;
}

function combat_fin_modele_combat() {
    var _res = "victoire";
    if (instance_exists(obj_turnBasedController) && obj_turnBasedController.combat_resultat != "") {
        _res = obj_turnBasedController.combat_resultat;
    }
    var _vous = [];
    var _eux = [];
    if (instance_exists(obj_combat)) {
        _vous = combat_fin_lignes_camp(obj_combat.dresseur_joueur, obj_combat.equipe_joueur);
        _eux = combat_fin_lignes_camp(obj_combat.dresseur_ennemie, obj_combat.equipe_ennemi);
    }
    if (_res == "capture" && array_length(_eux) > 0) _eux[0].tag = "PC";
    return { resultat: _res, apercu: false, apercu_idx: 0, phrase: combat_fin_phrase(_res), vous: _vous, eux: _eux };
}

function combat_fin_collecter(_struct, _max, _role_premier) {
    var _out = [];
    if (!is_struct(_struct)) return _out;
    var _keys = variable_struct_get_names(_struct);
    var _n = min(_max, array_length(_keys));
    for (var i = 0; i < _n; i++) {
        var _d = _struct[$ _keys[i]];
        var _nom = _keys[i];
        if (is_struct(_d) && variable_struct_exists(_d, "nom")) _nom = combat_fin_texte_nom(_d.nom);
        array_push(_out, {
            nom: _nom,
            hp_max: combat_fin_hp_data(_d),
            role: (i == 0) ? _role_premier : ""
        });
    }
    return _out;
}

function combat_fin_appliquer_ratios(_src, _ratios) {
    var _rows = [];
    for (var i = 0; i < array_length(_src); i++) {
        var _ratio = (i < array_length(_ratios)) ? _ratios[i] : 1;
        var _mx = max(1, _src[i].hp_max);
        array_push(_rows, {
            nom: _src[i].nom,
            hp: floor(_mx * clamp(_ratio, 0, 1)),
            hp_max: _mx,
            role: _src[i].role,
            tag: ""
        });
    }
    return _rows;
}

/// @param {real} _idx 0 victoire, 1 défaite, 2 capture
function combat_fin_apercu_modele(_idx) {
    var _ids = combat_fin_ids();
    _idx = clamp(_idx, 0, array_length(_ids) - 1);
    var _res = _ids[_idx];

    var _vous_src = [];
    var _eux_src = [];
    if (variable_global_exists("data_dresseurs")) {
        _vous_src = combat_fin_collecter(global.data_dresseurs, 1, "Dresseur");
    }
    if (variable_global_exists("data_creatures")) {
        var _creatures = combat_fin_collecter(global.data_creatures, 6, "");
        var _moitie = min(3, ceil(array_length(_creatures) / 2));
        for (var i = 0; i < array_length(_creatures); i++) {
            if (i < _moitie) array_push(_vous_src, _creatures[i]);
            else array_push(_eux_src, _creatures[i]);
        }
    }
    if (array_length(_eux_src) == 0 && variable_global_exists("data_dresseurs")) {
        var _dr = combat_fin_collecter(global.data_dresseurs, 2, "Dresseur");
        if (array_length(_dr) > 1) array_push(_eux_src, _dr[1]);
    }
    if (array_length(_vous_src) == 0) {
        _vous_src = [{ nom: "Vous", hp_max: 80, role: "Dresseur" }];
    }
    if (array_length(_eux_src) == 0) {
        _eux_src = [{ nom: "Adversaire", hp_max: 80, role: "Dresseur" }];
    }

    var _rv, _re;
    if (_res == "defaite") {
        _rv = [0, 0.12, 0, 0.28];
        _re = [0.92, 0.7, 1, 0.84];
    } else if (_res == "capture") {
        _rv = [0.86, 1, 0.64, 0.78];
        _re = [0.16, 0.4, 1, 0.9];
    } else {
        _rv = [1, 0.7, 0.42, 0.88];
        _re = [0, 0, 0.2, 0.62];
    }

    var _vous = combat_fin_appliquer_ratios(_vous_src, _rv);
    var _eux = combat_fin_appliquer_ratios(_eux_src, _re);
    if (_res == "capture" && array_length(_eux) > 0) _eux[0].tag = "PC";
    return {
        resultat: _res,
        apercu: true,
        apercu_idx: _idx,
        phrase: combat_fin_phrase(_res),
        vous: _vous,
        eux: _eux
    };
}

function combat_fin_barre(_x, _y, _w, _hp, _hp_max) {
    var _ratio = (_hp_max <= 0) ? 0 : clamp(_hp / _hp_max, 0, 1);
    var _col = make_color_rgb(255, 107, 138);
    if (_ratio > 0.5) _col = make_color_rgb(69, 224, 160);
    else if (_ratio > 0.25) _col = make_color_rgb(255, 209, 102);
    draw_set_color(make_color_rgb(20, 24, 38));
    draw_rectangle(_x, _y, _x + _w, _y + 5, false);
    if (_ratio > 0) {
        draw_set_color(_col);
        draw_rectangle(_x, _y, _x + _w * _ratio, _y + 5, false);
    }
}

function combat_fin_draw_colonne(_x, _y, _w, _titre, _rows, _accent, _row_h, _zone_bot) {
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_font(fnt_base);
    draw_set_color(_accent);
    draw_text(_x, _y, _titre);

    var _ko = 0;
    for (var k = 0; k < array_length(_rows); k++) {
        if (_rows[k].hp <= 0) _ko++;
    }
    if (_ko > 0) {
        draw_set_halign(fa_right);
        draw_set_color(make_color_rgb(255, 107, 138));
        draw_text(_x + _w, _y, string(_ko) + " K.O.");
        draw_set_halign(fa_left);
    }

    var _yy = _y + 26;
    for (var i = 0; i < array_length(_rows); i++) {
        if (_yy + _row_h > _zone_bot) break;
        var _row = _rows[i];
        var _mort = (_row.hp <= 0);
        if (_row.role != "") {
            draw_set_color(_accent);
            draw_rectangle(_x - 8, _yy + 3, _x - 4, _yy + 13, false);
        }
        draw_set_color(_mort ? DBG_MENU_COL_MUT : DBG_MENU_COL_TEXT);
        draw_text(_x, _yy, debug_menu_clip_text(_row.nom, _w * 0.62));
        draw_set_halign(fa_right);
        if (_row.tag != "") {
            draw_set_color(_accent);
            draw_text(_x + _w, _yy, _row.tag);
        } else if (_mort) {
            draw_set_color(make_color_rgb(255, 107, 138));
            draw_text(_x + _w, _yy, "K.O.");
        } else {
            draw_set_color(DBG_MENU_COL_MUT);
            draw_text(_x + _w, _yy, string(_row.hp) + " / " + string(_row.hp_max));
        }
        draw_set_halign(fa_left);
        combat_fin_barre(_x, _yy + 16, _w, _row.hp, _row.hp_max);
        _yy += _row_h;
    }
}

function combat_fin_draw_primaire(_rect, _label, _accent, _encre) {
    var _hover = jeu_souris_menu_ok() && point_in_rectangle(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0),
        _rect.x1, _rect.y1, _rect.x2, _rect.y2);
    draw_set_alpha(1);
    draw_set_color(_hover ? merge_color(_accent, c_white, 0.22) : _accent);
    draw_rectangle(_rect.x1, _rect.y1, _rect.x2, _rect.y2, false);
    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_color(_encre);
    draw_text((_rect.x1 + _rect.x2) * 0.5, (_rect.y1 + _rect.y2) * 0.5, _label);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}

/// @description Dessine la carte de fin. `_modele` vient de combat_fin_modele_combat ou combat_fin_apercu_modele.
function combat_fin_draw(_modele) {
    var _theme = combat_fin_theme(_modele.resultat);
    var _g = combat_fin_geom(!_modele.apercu, _modele.apercu);
    var _gw = _g.gw;
    var _gh = _g.gh;

    draw_set_alpha(1);
    if (!aventure_combat_sur_place()) {
        draw_set_color(make_color_rgb(8, 9, 15));
        draw_rectangle(0, 0, _gw, _gh, false);
        draw_set_alpha(0.16);
        draw_set_color(_theme.accent);
        draw_rectangle(0, 0, _gw, _gh * 0.42, false);
        draw_set_alpha(0.07);
        draw_set_color(make_color_rgb(180, 140, 255));
        draw_rectangle(_gw * 0.45, _gh * 0.5, _gw, _gh, false);
        draw_set_alpha(1);
    }

    if (_modele.apercu) {
        debug_menu_draw_tabs(combat_fin_labels(), _modele.apercu_idx, _gw * 0.5, _g.pill_y, 10, 2);
    }

    draw_set_color(make_color_rgb(14, 16, 28));
    draw_rectangle(_g.x1, _g.y1, _g.x2, _g.y2, false);
    draw_set_color(_theme.accent);
    draw_rectangle(_g.x1, _g.y1, _g.x2, _g.y1 + 4, false);
    draw_set_alpha(0.1);
    draw_set_color(c_white);
    draw_rectangle(_g.x1, _g.y1, _g.x2, _g.y2, true);
    draw_set_alpha(1);

    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_valign(fa_top);
    draw_set_color(DBG_MENU_COL_MUT);
    draw_text(_gw * 0.5, _g.y1 + 16, _modele.apercu ? "APERÇU" : "COMBAT TERMINÉ");
    draw_set_color(_theme.accent);
    draw_text_transformed(_gw * 0.5, _g.y1 + 36, _theme.titre, 1.7, 1.7, 0);
    draw_set_color(DBG_MENU_COL_TEXT);
    draw_text(_gw * 0.5, _g.y1 + 78, _modele.phrase);

    var _mid = (_g.x1 + _g.x2) * 0.5;
    draw_set_color(make_color_rgb(40, 48, 72));
    draw_line(_g.x1 + 20, _g.y1 + 104, _g.x2 - 20, _g.y1 + 104);
    draw_line(_mid, _g.y1 + 116, _mid, _g.continuer.y1 - 14);

    var _pad = 28;
    var _col_w = _mid - _g.x1 - _pad - 16;
    var _zone_top = _g.y1 + 116;
    var _zone_bot = _g.continuer.y1 - 10;
    var _max_n = max(array_length(_modele.vous), array_length(_modele.eux));
    var _avail = _zone_bot - _zone_top - 26;
    var _row_h = 36;
    if (_max_n > 0 && _max_n * _row_h > _avail) _row_h = max(24, floor(_avail / _max_n));

    combat_fin_draw_colonne(_g.x1 + _pad, _zone_top, _col_w, "Vous", _modele.vous, make_color_rgb(123, 159, 255), _row_h, _zone_bot);
    combat_fin_draw_colonne(_mid + 16, _zone_top, _col_w, "Adversaire", _modele.eux, make_color_rgb(255, 140, 150), _row_h, _zone_bot);

    var _btn = _modele.apercu ? "Vers le hub" : "Continuer";
    combat_fin_draw_primaire(_g.continuer, _btn, _theme.accent, _theme.encre);
    if (!_modele.apercu) {
        debug_menu_draw_button(_g.hub.x1, _g.hub.y1, _g.hub.x2, _g.hub.y2, "Menu debug", false, true);
    }

    draw_set_halign(fa_center);
    draw_set_valign(fa_top);
    draw_set_color(DBG_MENU_COL_MUT);
    var _hint = _modele.apercu
        ? "← → changer de résultat · clic sur une pastille · Entrée ou Échap : hub"
        : "Continuer valide le résultat · Menu debug ou F9 abandonne sans le marquer";
    draw_text(_gw * 0.5, min(_gh - 28, _g.y2 + 14), _hint);
    draw_set_halign(fa_left);
    draw_set_color(c_white);
    draw_set_alpha(1);
}

/// @description Aperçu au hub : ←→ / pastilles, Entrée ou Échap revient à la liste.
function combat_fin_apercu_step(_menu) {
    if (!variable_instance_exists(_menu, "fin_idx")) _menu.fin_idx = 0;
    var _g = combat_fin_geom(false, true);
    var _tab = debug_menu_tabs_mouse(combat_fin_labels(), _g.gw * 0.5, _g.pill_y, 2);
    if (_tab >= 0) _menu.fin_idx = _tab;
    if (InputPressed(INPUT_VERB.LEFT)) _menu.fin_idx = (_menu.fin_idx + 2) mod 3;
    if (InputPressed(INPUT_VERB.RIGHT)) _menu.fin_idx = (_menu.fin_idx + 1) mod 3;

    var _go = InputPressed(INPUT_VERB.ACCEPT) || InputPressed(INPUT_VERB.PAUSE)
        || debug_menu_button_hit(_g.continuer.x1, _g.continuer.y1, _g.continuer.x2, _g.continuer.y2, true);
    if (!_go) return;
    _menu.screen = "hub";
    _menu.input_attente_relachement = true;
    debug_menu_arm_mouse_block();
}
