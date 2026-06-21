// ============================================================
// scr_combat_debug — Console de debug combat
// F8 ou ` ou Ctrl+D : activer/désactiver | F4 : afficher/masquer | Espace : pause
// Espace : pause/reprise (pendant la résolution) | [/] : défilement
// ============================================================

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
            turn_num : 0,
            max_lines: 400,
        };
    }
}

function combat_debug_active() {
    combat_debug_init();
    return global.combat_debug.enabled;
}

function combat_debug_showing() {
    combat_debug_init();
    var _d = global.combat_debug;
    return _d.enabled && _d.visible;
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
    if (!combat_debug_active()) return;
    combat_debug_init();
    var _d = global.combat_debug;
    array_push(_d.lines, _text);
    array_push(_d.cats, _cat);
    while (array_length(_d.lines) > _d.max_lines) {
        array_delete(_d.lines, 0, 1);
        array_delete(_d.cats, 0, 1);
        _d.scroll = max(0, _d.scroll - 1);
    }
}

function combat_debug_sep(_title = "") {
    if (!combat_debug_active()) return;
    combat_debug_log("──────────────────────────────────────", COMBAT_DBG_CAT_INFO);
    if (_title != "") combat_debug_log(_title, COMBAT_DBG_CAT_INFO);
}

function combat_debug_priority_info(_action) {
    var _prio = 0;
    var _reason = "";
    switch (_action.type_action) {
        case "capture":
            _prio = 4;
            _reason = "Capture (priorité fixe 4 — joue avant tout)";
            break;
        case "switch":
            _prio = 3;
            _reason = "Changement de créature (priorité fixe 3)";
            break;
        case "deplacement":
            _prio = 2;
            _reason = "Déplacement (priorité fixe 2)";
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

function combat_debug_order_reason(_cur, _prev) {
    if (_cur.priority > _prev.priority) {
        return "Priorité " + string(_cur.priority) + " > " + string(_prev.priority)
            + " (" + combat_debug_priority_info(_cur).reason + ")";
    }
    if (_cur.priority == _prev.priority && _cur.vitesse > _prev.vitesse) {
        return "Même priorité (" + string(_cur.priority) + "), vitesse "
            + string(_cur.vitesse) + " > " + string(_prev.vitesse);
    }
    if (_cur.priority == _prev.priority && _cur.vitesse == _prev.vitesse) {
        if (variable_struct_exists(_cur, "debug_tie_random") && _cur.debug_tie_random != "") {
            return "Égalité priorité+vitesse → " + _cur.debug_tie_random;
        }
        return "Égalité priorité+vitesse → tirage aléatoire (50/50)";
    }
    return "Trié avant l'action précédente";
}

function combat_debug_log_turn_order(_actions) {
    if (!combat_debug_active()) return;
    global.combat_debug.turn_num++;
    global.combat_debug.visible = true;
    global.combat_debug.paused  = true;

    combat_debug_sep("══ TOUR " + string(global.combat_debug.turn_num) + " — ORDRE D'EXÉCUTION ══");

    var _n = array_length(_actions);
    for (var i = 0; i < _n; i++) {
        var _a = _actions[i];
        var _nom = combat_debug_actor_name(_a.acteur);
        var _pi  = combat_debug_priority_info(_a);
        var _vit = get_final_stat_detail(_a.acteur, "vitesse");

        combat_debug_log("#" + string(i + 1) + " — " + _nom, COMBAT_DBG_CAT_ORDER);
        combat_debug_log("  Action : " + string(_a.type_action), COMBAT_DBG_CAT_ORDER);
        combat_debug_log("  Priorité : " + string(_a.priority) + " — " + _pi.reason, COMBAT_DBG_CAT_ORDER);
        combat_debug_log("  Vitesse finale : " + string(_a.vitesse), COMBAT_DBG_CAT_ORDER);
        for (var vl = 0; vl < array_length(_vit.lines); vl++) {
            combat_debug_log("    " + _vit.lines[vl], COMBAT_DBG_CAT_STAT);
        }
        if (i == 0) {
            combat_debug_log("  → Premier de la file", COMBAT_DBG_CAT_ORDER);
        } else {
            combat_debug_log("  → Avant #" + string(i) + " car : " + combat_debug_order_reason(_a, _actions[i - 1]), COMBAT_DBG_CAT_ORDER);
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
    if (!_d.enabled) return;

    if (keyboard_check_pressed(vk_f4)) {
        _d.visible = !_d.visible;
    }

    if (!_d.visible) return;

    if (keyboard_check_pressed(vk_space)) {
        _d.paused = !_d.paused;
        combat_debug_log(_d.paused ? "⏸ PAUSE" : "▶ REPRISE", COMBAT_DBG_CAT_INFO);
    }

    if (keyboard_check_pressed(vk_pageup) || keyboard_check_pressed(ord("["))) {
        _d.scroll = max(0, _d.scroll - 3);
    }
    if (keyboard_check_pressed(vk_pagedown) || keyboard_check_pressed(ord("]"))) {
        _d.scroll = min(max(0, array_length(_d.lines) - 1), _d.scroll + 3);
    }
    if (keyboard_check_pressed(vk_home)) _d.scroll = 0;

    var _wheel = mouse_wheel_up() - mouse_wheel_down();
    if (_wheel != 0) _d.scroll = clamp(_d.scroll + _wheel * 2, 0, max(0, array_length(_d.lines) - 1));
}

function combat_debug_cat_color(_cat) {
    switch (_cat) {
        case COMBAT_DBG_CAT_ORDER:  return make_color_rgb(120, 220, 255);
        case COMBAT_DBG_CAT_ACTION: return make_color_rgb(255, 255, 255);
        case COMBAT_DBG_CAT_DAMAGE: return make_color_rgb(255, 180, 100);
        case COMBAT_DBG_CAT_TALENT: return make_color_rgb(220, 140, 255);
        case COMBAT_DBG_CAT_STAT:   return make_color_rgb(160, 170, 190);
    }
    return make_color_rgb(140, 200, 140);
}

function combat_debug_draw() {
    if (!combat_debug_showing()) return;

    var _d = global.combat_debug;
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _x1 = _gw * 0.42;
    var _y1 = 8;
    var _x2 = _gw - 8;
    var _y2 = _gh - 8;

    draw_set_alpha(0.88);
    draw_set_color(make_color_rgb(12, 14, 22));
    draw_rectangle(_x1, _y1, _x2, _y2, false);
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(70, 90, 130));
    draw_rectangle(_x1, _y1, _x2, _y2, true);

    draw_set_font(fnt_base);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);

    var _hdr = "DEBUG COMBAT";
    if (_d.paused) _hdr += "  ⏸ PAUSE";
    _hdr += "  (F8/`/Ctrl+D | F4 | Espace | PgUp/PgDn)";
    draw_set_color(make_color_rgb(255, 230, 120));
    draw_text(_x1 + 10, _y1 + 8, _hdr);

    var _line_h = 18;
    var _y = _y1 + 32;
    var _max_y = _y2 - 10;
    var _visible = floor((_max_y - _y) / _line_h);
    var _total = array_length(_d.lines);
    var _start = clamp(_d.scroll, 0, max(0, _total - _visible));

    for (var i = 0; i < _visible; i++) {
        var _idx = _start + i;
        if (_idx >= _total) break;
        draw_set_color(combat_debug_cat_color(_d.cats[_idx]));
        draw_text_ext(_x1 + 10, _y + i * _line_h, _d.lines[_idx], _line_h - 2, _x2 - _x1 - 20);
    }

    if (_total > _visible) {
        draw_set_color(make_color_rgb(100, 110, 130));
        draw_text(_x1 + 10, _y2 - 22, "Ligne " + string(_start + 1) + "-" + string(min(_total, _start + _visible)) + " / " + string(_total));
    }

    draw_set_color(c_white);
    draw_set_alpha(1);
}
