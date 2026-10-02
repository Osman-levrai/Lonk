// scr_combat_debug — Console de debug combat (UI Draw GUI)
// Raccourcis : F8 | ` | Ctrl+D = activer/désactiver · F4 = panneau · Espace = pause · PgUp/PgDn | molette = défiler
// Doc : docs/06-debug.md et AGENTS.md

#macro COMBAT_DBG_CAT_ORDER   0
#macro COMBAT_DBG_CAT_ACTION  1
#macro COMBAT_DBG_CAT_DAMAGE  2
#macro COMBAT_DBG_CAT_TALENT  3
#macro COMBAT_DBG_CAT_STAT    4
#macro COMBAT_DBG_CAT_INFO    5

function combat_debug_init() {
    if (!variable_global_exists("combat_debug")) {
        global.combat_debug = {
            enabled  : false,
            visible  : false,
            paused   : false,
            lines    : [],
            cats     : [],
            scroll   : 0,
            pin_bottom: true,
            turn_num : 0,
            max_lines: 400,
        };
    }
    if (!variable_struct_exists(global.combat_debug, "pin_bottom")) {
        global.combat_debug.pin_bottom = true;
    }
}

function combat_debug_scroll_max(_visible_lines) {
    combat_debug_init();
    var _total = array_length(global.combat_debug.lines);
    return max(0, _total - _visible_lines);
}

function combat_debug_pin_to_bottom(_visible_lines = 1) {
    combat_debug_init();
    var _d = global.combat_debug;
    _d.pin_bottom = true;
    _d.scroll = combat_debug_scroll_max(_visible_lines);
}

function combat_debug_active() {
    combat_debug_init();
    return global.combat_debug.enabled;
}

function combat_debug_showing() {
    combat_debug_init();
    var _d = global.combat_debug;
    var _can = _d.enabled || combat_ordre_dynamique_active();
    return _can && _d.visible;
}

function combat_debug_freeze_resolution(_etat) {
    if (!combat_debug_showing()) return false;
    if (!global.combat_debug.paused) return false;
    if (_etat == "PLANNING" || _etat == "FIN") return false;
    return true;
}

function combat_debug_actor_name(_acteur) {
    if (!instance_exists(_acteur)) return "(inconnu)";
    if (instance_exists(obj_combat)) return obj_combat.langue_get(_acteur.name);
    if (is_struct(_acteur.name)) return _acteur.name[$ global.langue] ?? "(?)";
    return string(_acteur.name);
}

function combat_debug_clear() {
    combat_debug_init();
    global.combat_debug.lines = [];
    global.combat_debug.cats  = [];
    global.combat_debug.scroll = 0;
}

function combat_debug_log(_text, _cat = COMBAT_DBG_CAT_INFO) {
    var _order_only = combat_ordre_dynamique_active()
        && (_cat == COMBAT_DBG_CAT_ORDER || _cat == COMBAT_DBG_CAT_STAT);
    if (!combat_debug_active() && !_order_only) return;
    combat_debug_init();
    var _d = global.combat_debug;
    array_push(_d.lines, _text);
    array_push(_d.cats, _cat);
    while (array_length(_d.lines) > _d.max_lines) {
        array_delete(_d.lines, 0, 1);
        array_delete(_d.cats, 0, 1);
        if (!_d.pin_bottom) _d.scroll = max(0, _d.scroll - 1);
    }
    if (_d.pin_bottom) {
        _d.scroll = max(0, array_length(_d.lines) - 1);
    }
}

function combat_debug_sep(_title = "") {
    if (!combat_debug_active() && !combat_ordre_dynamique_active()) return;
    combat_debug_log("──────────────────────────────────────", COMBAT_DBG_CAT_INFO);
    if (_title != "") combat_debug_log(_title, COMBAT_DBG_CAT_INFO);
}

function combat_debug_priority_info(_action) {
    var _prio = 0;
    var _reason = "";
    switch (_action.type_action) {
        case "capture":
            _prio = regle_get("priorites_actions.capture", 4);
            _reason = "Capture (priorité fixe +" + string(_prio) + ", regles.json)";
            break;
        case "switch":
            _prio = regle_get("priorites_actions.switch", 6);
            _reason = "Changement de créature (priorité fixe +" + string(_prio) + ", regles.json)";
            break;
        case "deplacement":
            _prio = regle_get("priorites_actions.deplacement", 2);
            _reason = "Déplacement (priorité fixe +" + string(_prio) + ", regles.json)";
            break;
        case "capacite":
            if (variable_instance_exists(_action.data, "move")
            && variable_instance_exists(_action.data.move, "priorite")) {
                _prio = _action.data.move.priorite;
                var _mn = instance_exists(obj_combat)
                    ? obj_combat.langue_get(_action.data.move.nom) : "?";
                _reason = "Capacité « " + _mn + " » (priorité du coup = " + string(_prio) + ")";
            } else {
                _reason = "Capacité (priorité 0 par défaut)";
            }
            break;
        default:
            _reason = "Type « " + string(_action.type_action) + " »";
    }
    return { priority: _prio, reason: _reason };
}

function combat_debug_log_turn_order(_actions) {
    if (!combat_should_log_turn_order()) return;
    global.combat_debug.turn_num++;
    if (combat_debug_active()) {
        global.combat_debug.visible = true;
        global.combat_debug.paused  = true;
        global.combat_debug.pin_bottom = true;
    } else if (combat_ordre_dynamique_active()) {
        global.combat_debug.visible = true;
        global.combat_debug.paused  = false;
        global.combat_debug.pin_bottom = true;
    }

    combat_debug_sep("══ TOUR " + string(global.combat_debug.turn_num) + " — ORDRE D'EXÉCUTION ══");

    var _n = array_length(_actions);
    var _ranks = combat_order_compute_ranks(_actions);
    for (var i = 0; i < _n; i++) {
        var _a = _actions[i];
        var _nom = combat_debug_actor_name(_a.acteur);
        var _pi  = combat_debug_priority_info(_a);
        var _vit = get_final_stat_detail(_a.acteur, "vitesse");
        var _rk = string(_ranks[i]);
        if (i > 0 && combat_actions_tie_equal(_actions[i - 1], _a)) _rk += "=";
        else if (i < _n - 1 && combat_actions_tie_equal(_a, _actions[i + 1])) _rk += "=";

        combat_debug_log("#" + _rk + " — " + _nom, COMBAT_DBG_CAT_ORDER);
        combat_debug_log("  Action : " + string(_a.type_action), COMBAT_DBG_CAT_ORDER);
        combat_debug_log("  Priorité : " + string(_a.priority) + " — " + _pi.reason, COMBAT_DBG_CAT_ORDER);
        combat_debug_log("  Vitesse finale : " + string(_a.vitesse), COMBAT_DBG_CAT_ORDER);
        for (var vl = 0; vl < array_length(_vit.lines); vl++) {
            combat_debug_log("    " + _vit.lines[vl], COMBAT_DBG_CAT_STAT);
        }
        if (i == 0) {
            combat_debug_log("  → Premier de la file (priorité " + string(_a.priority)
                + ", vit " + string(_a.vitesse) + ")", COMBAT_DBG_CAT_ORDER);
        } else {
            combat_debug_log("  → " + combat_order_explain_first_before_second(_actions[i - 1], _a), COMBAT_DBG_CAT_ORDER);
        }
    }

    combat_debug_log("[Espace] pause/reprise  |  [F4] masquer  |  [PgUp/PgDn] défiler", COMBAT_DBG_CAT_INFO);
}

function combat_debug_log_action(_action) {
    if (!combat_debug_active()) return;
    var _nom = combat_debug_actor_name(_action.acteur);
    combat_debug_sep("▶ EXÉCUTION — " + _nom);

    switch (_action.type_action) {
        case "capacite":
            var _move = _action.data.move;
            var _mn = instance_exists(obj_combat) ? obj_combat.langue_get(_move.nom) : "?";
            combat_debug_log("Capacité : « " + _mn + " »", COMBAT_DBG_CAT_ACTION);
            combat_debug_log("  Catégorie : " + string(_move.categorie)
                + " | Puissance : " + string(_move.attaque)
                + " | Priorité coup : " + string(_move.priorite), COMBAT_DBG_CAT_ACTION);
            combat_debug_log("  Cibles : " + string(array_length(_action.data.cibles)), COMBAT_DBG_CAT_ACTION);
            break;
        case "deplacement":
            combat_debug_log("Déplacement vers case " + string(_action.data), COMBAT_DBG_CAT_ACTION);
            break;
        case "switch":
            combat_debug_log("Changement : sort #" + string(_action.data.out_index)
                + " → entre #" + string(_action.data.in_index), COMBAT_DBG_CAT_ACTION);
            break;
        case "capture":
            combat_debug_log("Tentative de capture", COMBAT_DBG_CAT_ACTION);
            break;
        default:
            combat_debug_log("Type : " + string(_action.type_action), COMBAT_DBG_CAT_ACTION);
    }
}

function combat_debug_log_talent_fx(_text) {
    combat_debug_log("▶ Talent / FX : " + _text, COMBAT_DBG_CAT_TALENT);
}

function combat_debug_log_hook(_hook, _source, _ctx) {
    if (!combat_debug_active()) return;
    var _hook_name = "";
    switch (_hook) {
        case COMBAT_HOOK.ON_TURN_START: _hook_name = "ON_TURN_START"; break;
        case COMBAT_HOOK.BEFORE_ATTACK: _hook_name = "BEFORE_ATTACK"; break;
        case COMBAT_HOOK.ON_DAMAGE_TAKEN: _hook_name = "ON_DAMAGE_TAKEN"; break;
        case COMBAT_HOOK.ON_SWITCH: _hook_name = "ON_SWITCH"; break;
        case COMBAT_HOOK.ON_STAT_QUERY: _hook_name = "ON_STAT_QUERY"; break;
        case COMBAT_HOOK.ON_TURN_END: _hook_name = "ON_TURN_END"; break;
        case COMBAT_HOOK.AFTER_ATTACK: _hook_name = "AFTER_ATTACK"; break;
        case COMBAT_HOOK.ON_HIT_DEALT: _hook_name = "ON_HIT_DEALT"; break;
        case COMBAT_HOOK.ON_KO_DEALT: _hook_name = "ON_KO_DEALT"; break;
        case COMBAT_HOOK.ON_DAMAGE_DEALT: _hook_name = "ON_DAMAGE_DEALT"; break;
        default: _hook_name = "HOOK_" + string(_hook);
    }
    var _src = combat_debug_actor_name(_source);
    combat_debug_log("Hook " + _hook_name + " → " + _src, COMBAT_DBG_CAT_TALENT);
}

function combat_debug_log_talent_effet(_effet, _ctx, _label) {
    if (!combat_debug_active()) return;
    switch (_effet.action) {
        case "boost_stat":
            combat_debug_log("  Talent « " + _label + " » : boost "
                + string(_effet.stat) + " +" + string(_effet.valeur) + " palier(s)", COMBAT_DBG_CAT_TALENT);
            break;
        case "reduction_degats":
            if (variable_struct_exists(_ctx, "damage") && variable_struct_exists(_effet, "valeur")) {
                var _after = floor(_ctx.damage * _effet.valeur);
                combat_debug_log("  Talent « " + _label + " » : réduction dégâts ×"
                    + string(_effet.valeur) + " → " + string(_ctx.damage) + " → " + string(_after), COMBAT_DBG_CAT_TALENT);
            }
            break;
        case "multiplicateur_stat":
            if (variable_struct_exists(_ctx, "stat_name") && _ctx.stat_name == _effet.stat
            && variable_struct_exists(_ctx, "value") && variable_struct_exists(_effet, "valeur")) {
                var _after_s = _ctx.value * _effet.valeur;
                combat_debug_log("  Talent « " + _label + " » : "
                    + string(_effet.stat) + " ×" + string(_effet.valeur)
                    + " → " + string(_ctx.value) + " → " + string(_after_s), COMBAT_DBG_CAT_TALENT);
            }
            break;
    }
}

function combat_debug_log_boost(_target, _boost_var, _applied, _reason) {
    if (!combat_debug_active() || _applied == 0) return;
    combat_debug_log("Boost " + _boost_var + " " + ((_applied > 0) ? "+" : "") + string(_applied)
        + " palier(s) sur " + combat_debug_actor_name(_target)
        + ((_reason != "") ? " (" + _reason + ")" : ""), COMBAT_DBG_CAT_STAT);
}

function combat_debug_compute_damage(_acteur, _cible, _move) {
    var _result = { lines: [], damage: 0 };
    var _cn = combat_debug_actor_name(_cible);
    var _hp_max = variable_instance_exists(_cible, "hp_max") ? _cible.hp_max : "?";
    array_push(_result.lines, "Cible : " + _cn + " (HP " + string(_cible.hp) + "/" + string(_hp_max) + ")");

    var _boosts_a = get_zone_boost(_acteur, _acteur.case_);
    var _boosts_c = get_zone_boost(_cible, _cible.case_);

    var _atk_stat = "attaque";
    var _def_stat = "defense";
    var _bz_atk = _boosts_a.atk;
    var _bz_def = _boosts_c.def;
    var _cat = "physique";

    if (_move.categorie != TYPE_MOOV.PHYSIQUE) {
        _atk_stat = "attaque_spe";
        _def_stat = "defense_spe";
        _bz_atk = _boosts_a.atk_spe;
        _bz_def = _boosts_c.def_spe;
        _cat = "spécial";
    }

    var _atk_d = get_final_stat_detail(_acteur, _atk_stat);
    var _def_d = get_final_stat_detail(_cible, _def_stat);

    array_push(_result.lines, "Attaque " + _cat + " (finale) : " + string(_atk_d.final));
    for (var i = 0; i < array_length(_atk_d.lines); i++)
        array_push(_result.lines, "  " + _atk_d.lines[i]);
    array_push(_result.lines, "Défense " + _cat + " (finale) : " + string(_def_d.final));
    for (var j = 0; j < array_length(_def_d.lines); j++)
        array_push(_result.lines, "  " + _def_d.lines[j]);

    array_push(_result.lines, "Bonus zone attaquant (case " + string(_acteur.case_) + ") ×" + string(_bz_atk));
    array_push(_result.lines, "Bonus zone défenseur (case " + string(_cible.case_) + ") ×" + string(_bz_def));

    var _aff = get_type_multiplier_vs_defender(_move.type, _cible);
    array_push(_result.lines, "Affinité de type ×" + string(_aff));

    var _num = _atk_d.final * _move.attaque * _bz_atk * _aff;
    var _den = 3 * _def_d.final * _bz_def;
    var _raw = (_den > 0) ? (_num / _den) : 0;
    var _dmg = ceil(_raw);

    array_push(_result.lines, "Formule : ceil((ATK × Puissance × Zone_ATK × Affinité) / (3 × DEF × Zone_DEF))");
    array_push(_result.lines, "  = ceil((" + string(_atk_d.final) + " × " + string(_move.attaque)
        + " × " + string(_bz_atk) + " × " + string(_aff) + ") / (3 × " + string(_def_d.final)
        + " × " + string(_bz_def) + "))");
    array_push(_result.lines, "  = ceil(" + string(_num) + " / " + string(_den) + ") = ceil(" + string(_raw) + ") = " + string(_dmg));

    _result.damage = _dmg;
    return _result;
}

function combat_debug_toggle_pressed() {
    return keyboard_check_pressed(vk_f8)
        || keyboard_check_pressed(vk_f3)
        || keyboard_check_pressed(ord("`"))
        || keyboard_check_pressed(222)  // touche ²/` sur AZERTY Mac
        || (keyboard_check(vk_control) && keyboard_check_pressed(ord("D")));
}

function combat_debug_on_turn_end() {
    if (!combat_debug_active()) return;
    combat_debug_sep("══ FIN DU TOUR " + string(global.combat_debug.turn_num) + " ══");
    global.combat_debug.visible = false;
    global.combat_debug.paused  = false;
}

function combat_debug_handle_input() {
    combat_debug_init();
    var _d = global.combat_debug;

    if (combat_debug_toggle_pressed()) {
        _d.enabled = !_d.enabled;
        if (_d.enabled) {
            combat_debug_log("Mode debug combat ACTIVÉ (F8 / ` / Ctrl+D)", COMBAT_DBG_CAT_INFO);
            combat_debug_log("F4=console | Espace=pause | PageUp/Down=défiler", COMBAT_DBG_CAT_INFO);
        } else {
            _d.visible = false;
            _d.paused  = false;
        }
    }
    if (!_d.enabled && !combat_ordre_dynamique_active()) return;

    if (keyboard_check_pressed(vk_f4)) {
        _d.visible = !_d.visible;
    }

    if (!_d.visible) return;

    if (keyboard_check_pressed(vk_space)) {
        _d.paused = !_d.paused;
        combat_debug_log(_d.paused ? "⏸ PAUSE" : "▶ REPRISE", COMBAT_DBG_CAT_INFO);
    }

    var _vis_est = 20;
    var _max_s = combat_debug_scroll_max(_vis_est);

    if (keyboard_check_pressed(vk_pageup) || keyboard_check_pressed(ord("["))) {
        _d.pin_bottom = false;
        _d.scroll = max(0, _d.scroll - 3);
    }
    if (keyboard_check_pressed(vk_pagedown) || keyboard_check_pressed(ord("]"))) {
        _d.scroll = min(_max_s, _d.scroll + 3);
        if (_d.scroll >= _max_s) _d.pin_bottom = true;
    }
    if (keyboard_check_pressed(vk_home)) {
        _d.pin_bottom = false;
        _d.scroll = 0;
    }
    if (keyboard_check_pressed(vk_end)) {
        combat_debug_pin_to_bottom(_vis_est);
    }

    var _wheel = mouse_wheel_up() - mouse_wheel_down();
    if (_wheel != 0) {
        if (_wheel > 0) {
            _d.pin_bottom = false;
            _d.scroll = max(0, _d.scroll - 2);
        } else {
            _d.scroll = min(_max_s, _d.scroll + 2);
            if (_d.scroll >= _max_s) _d.pin_bottom = true;
        }
    }
}

function combat_debug_cat_color(_cat) {
    switch (_cat) {
        case COMBAT_DBG_CAT_ORDER:  return make_color_rgb(120, 220, 255);
        case COMBAT_DBG_CAT_ACTION: return make_color_rgb(240, 245, 255);
        case COMBAT_DBG_CAT_DAMAGE: return make_color_rgb(255, 190, 110);
        case COMBAT_DBG_CAT_TALENT: return make_color_rgb(210, 150, 255);
        case COMBAT_DBG_CAT_STAT:   return make_color_rgb(170, 185, 210);
    }
    return make_color_rgb(130, 210, 150);
}

function combat_debug_cat_label(_cat) {
    switch (_cat) {
        case COMBAT_DBG_CAT_ORDER:  return "Ordre";
        case COMBAT_DBG_CAT_ACTION: return "Action";
        case COMBAT_DBG_CAT_DAMAGE: return "Dégâts";
        case COMBAT_DBG_CAT_TALENT: return "Talent";
        case COMBAT_DBG_CAT_STAT:   return "Stats";
    }
    return "Info";
}

/// Badge discret quand le mode est actif mais le panneau masqué (F4).
function combat_debug_draw_hud_badge() {
    combat_debug_init();
    var _d = global.combat_debug;
    if (!_d.enabled || _d.visible) return;

    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _w = 168;
    var _h = 36;
    var _x1 = 12;
    var _y1 = _gh - _h - 12;

    draw_set_alpha(0.92);
    draw_set_color(make_color_rgb(18, 22, 34));
    draw_rectangle(_x1, _y1, _x1 + _w, _y1 + _h, false);
    draw_set_color(make_color_rgb(255, 210, 90));
    draw_rectangle(_x1, _y1, _x1 + _w, _y1 + 2, false);
    draw_set_alpha(1);

    draw_set_font(fnt_base);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(make_color_rgb(255, 230, 140));
    draw_text(_x1 + 10, _y1 + 6, "DEBUG ON");
    draw_set_color(make_color_rgb(150, 160, 185));
    draw_text(_x1 + 10, _y1 + 20, "F4 panneau · Tour " + string(_d.turn_num));
    draw_set_color(c_white);
}

function combat_debug_draw_panel_rect(_x1, _y1, _x2, _y2) {
    draw_set_alpha(0.94);
    draw_set_color(make_color_rgb(10, 12, 20));
    draw_rectangle(_x1, _y1, _x2, _y2, false);
    draw_set_alpha(0.35);
    draw_set_color(make_color_rgb(60, 100, 180));
    draw_rectangle(_x1 + 2, _y1 + 2, _x2 - 2, _y2 - 2, true);
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(55, 75, 115));
    draw_rectangle(_x1, _y1, _x2, _y2, true);
    draw_set_color(make_color_rgb(255, 200, 80));
    draw_rectangle(_x1, _y1, _x2, _y1 + 3, false);
}

function combat_debug_draw() {
    if (!combat_debug_showing()) return;

    var _d = global.combat_debug;
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _margin = 10;
    var _legend_w = 118;
    var _x1 = floor(_gw * 0.38);
    var _y1 = _margin;
    var _x2 = _gw - _margin;
    var _y2 = _gh - _margin;

    combat_debug_draw_panel_rect(_x1, _y1, _x2, _y2);

    var _content_x = _x1 + _legend_w + 8;
    var _hdr_y = _y1 + 12;

    // --- En-tête ---
    draw_set_font(fnt_base);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);

    draw_set_color(make_color_rgb(255, 230, 130));
    draw_text(_x1 + 12, _hdr_y, "LONK · Console combat");

    var _state = _d.paused ? "PAUSE" : "LECTURE";
    var _state_col = _d.paused ? make_color_rgb(255, 120, 100) : make_color_rgb(100, 220, 160);
    draw_set_color(_state_col);
    draw_text(_content_x, _hdr_y, "Tour " + string(_d.turn_num) + "  ·  " + _state);

    draw_set_color(make_color_rgb(110, 125, 155));
    var _pin_txt = _d.pin_bottom ? "suivi auto" : "défilement manuel";
    draw_text(_x1 + 12, _hdr_y + 20, "F8 · F4 · Espace · Fin=suivre le bas (" + _pin_txt + ")");

    // --- Légende catégories ---
    var _ly = _y1 + 52;
    draw_set_color(make_color_rgb(90, 105, 130));
    draw_text(_x1 + 12, _ly, "Légende");
    _ly += 18;
    for (var _c = 0; _c <= COMBAT_DBG_CAT_INFO; _c++) {
        draw_set_color(combat_debug_cat_color(_c));
        draw_rectangle(_x1 + 12, _ly + 3, _x1 + 22, _ly + 13, false);
        draw_set_color(make_color_rgb(180, 190, 210));
        draw_text(_x1 + 28, _ly, combat_debug_cat_label(_c));
        _ly += 17;
    }

    draw_set_color(make_color_rgb(45, 55, 75));
    draw_line(_x1 + _legend_w, _y1 + 48, _x1 + _legend_w, _y2 - 36);

    // --- Zone log ---
    var _line_h = 17;
    var _log_y = _y1 + 48;
    var _footer_h = 28;
    var _max_y = _y2 - _footer_h;
    var _visible = max(1, floor((_max_y - _log_y) / _line_h));
    var _total = array_length(_d.lines);
    var _max_scroll = max(0, _total - _visible);
    if (_d.pin_bottom) {
        _d.scroll = _max_scroll;
    } else {
        _d.scroll = clamp(_d.scroll, 0, _max_scroll);
        if (_d.scroll >= _max_scroll) _d.pin_bottom = true;
    }
    var _start = _d.scroll;

    for (var i = 0; i < _visible; i++) {
        var _idx = _start + i;
        if (_idx >= _total) break;
        var _line = _d.lines[_idx];
        var _is_sep = (string_pos("──", _line) > 0 || string_pos("══", _line) > 0);
        if (_is_sep) {
            draw_set_alpha(0.45);
            draw_set_color(make_color_rgb(80, 95, 120));
            draw_text(_content_x, _log_y + i * _line_h, _line);
            draw_set_alpha(1);
        } else {
            draw_set_color(combat_debug_cat_color(_d.cats[_idx]));
            draw_text_ext(_content_x, _log_y + i * _line_h, _line, _line_h - 1, _x2 - _content_x - 28);
        }
    }

    // --- Barre de défilement ---
    if (_total > _visible) {
        var _track_x1 = _x2 - 18;
        var _track_x2 = _x2 - 10;
        var _track_h = _max_y - _log_y;
        draw_set_alpha(0.5);
        draw_set_color(make_color_rgb(30, 36, 52));
        draw_rectangle(_track_x1, _log_y, _track_x2, _log_y + _track_h, false);
        var _thumb_h = max(24, floor(_track_h * (_visible / _total)));
        var _thumb_y = _log_y + floor((_track_h - _thumb_h) * (_start / max(1, _max_scroll)));
        draw_set_alpha(0.9);
        draw_set_color(make_color_rgb(255, 200, 90));
        draw_rectangle(_track_x1 + 1, _thumb_y, _track_x2 - 1, _thumb_y + _thumb_h, false);
        draw_set_alpha(1);
    }

    // --- Pied de page ---
    draw_set_color(make_color_rgb(45, 55, 75));
    draw_line(_x1 + 8, _y2 - _footer_h, _x2 - 8, _y2 - _footer_h);
    draw_set_color(make_color_rgb(120, 135, 165));
    var _foot = string(_total) + " lignes";
    if (_total > _visible) {
        _foot += "  ·  " + string(_start + 1) + "–" + string(min(_total, _start + _visible)) + " visibles";
    }
    draw_text(_x1 + 12, _y2 - _footer_h + 8, _foot);

    draw_set_color(c_white);
    draw_set_alpha(1);
}
