// =============================================================================
// Panneau planification (ordre dynamique) — voir docs/10-combat-planning-ui.md
// =============================================================================

/// @description Afficher le panneau latéral (planif globale, tour humain).
function combat_planning_ui_should_draw() {
    if (!instance_exists(obj_combat)) return false;
    if (!combat_planning_global_active(obj_combat)) return false;
    var _ctrl = instance_find(obj_turnBasedController, 0);
    if (!instance_exists(_ctrl) || _ctrl.etat_combat != "PLANNING") return false;
    var _a = combat_planning_queue_current_acteur(obj_combat);
    if (!instance_exists(_a)) return false;
    var _camp = get_actor_team(_a);
    return combat_camp_est_humain(_camp);
}

function combat_planning_ui_lang(_fr, _eng = _fr, _jap = "") {
    if (!instance_exists(obj_combat)) return _fr;
    return obj_combat.langue_get({ fr: _fr, eng: _eng, jap: _jap });
}

/// @description Détail vitesse pour l'affichage (ce tour de planification).
function combat_planning_ui_speed_breakdown(_acteur) {
    var _base = instance_exists(_acteur) ? get_final_stat(_acteur, "vitesse") : 0;
    var _mult = 1;
    var _report_on = combat_priorite_report_vitesse_active();
    if (_report_on && instance_exists(_acteur)) {
        combat_planning_ensure_mult_vars(_acteur);
        _mult = _acteur.combat_vitesse_mult_ce_tour;
        if (_mult == undefined || _mult <= 0) _mult = 1;
    }
    return {
        base: _base,
        mult_ce_tour: _mult,
        effective: _base * _mult,
        report_actif: _report_on
    };
}

/// @description Multiplicateur vitesse au prochain cycle si l'acteur choisit une priorité P.
function combat_planning_ui_next_turn_mult(_prio) {
    if (!combat_priorite_report_vitesse_active()) return 1;
    return 1 - (_prio / 10);
}

function combat_planning_ui_format_prio(_p) {
    if (_p > 0) return "+" + string(_p);
    if (_p < 0) return string(_p);
    return "0";
}

function combat_planning_ui_action_label(_type, _data) {
    switch (_type) {
        case "capture":
            return combat_planning_ui_lang("Capturer", "Catch");
        case "switch":
            return combat_planning_ui_lang("Changer de créature", "Switch Pokémon");
        case "deplacement":
            return combat_planning_ui_lang("Se déplacer", "Move");
        case "passer":
            return combat_planning_ui_lang("Passer", "Pass");
        case "read":
            return combat_planning_ui_lang("Read", "Read");
        case "capacite":
            if (is_struct(_data) && variable_struct_exists(_data, "move")
            && variable_instance_exists(_data.move, "nom")) {
                return obj_combat.langue_get(_data.move.nom);
            }
            return combat_planning_ui_lang("Capacité", "Move");
    }
    return string(_type);
}

/// @description Raison de verrouillage ou "" si utilisable (avertissement burn = pas lock).
function combat_planning_ui_option_lock_reason(_acteur, _type, _data) {
    if (!instance_exists(_acteur)) {
        return combat_planning_ui_lang("Acteur invalide", "Invalid actor");
    }
    if (!combat_acteur_est_vivant(_acteur) && _type != "switch") {
        return combat_planning_ui_lang("KO — changez de créature", "Fainted — switch");
    }

    switch (_type) {
        case "deplacement":
            if (!combat_acteur_peut_deplacer(_acteur)) {
                if (combat_statut_stacks(_acteur, "brulure") > 0) {
                    return combat_planning_ui_lang("Brûlure : déplacement bloqué", "Burned: cannot move");
                }
                return combat_planning_ui_lang("Déplacement impossible", "Cannot move");
            }
            var _case_act = 0;
            var _all = get_tous_acteurs();
            for (var di = 0; di < array_length(_all); di++) {
                if (_all[di].acteur == _acteur) {
                    _case_act = _all[di].case_;
                    break;
                }
            }
            var _cases = get_cases_deplacements_possibles(_case_act);
            if (array_length(_cases) == 0) {
                return combat_planning_ui_lang("Aucune case libre", "No free tile");
            }
            break;
        case "switch":
            if (_acteur == obj_combat.dresseur_joueur || _acteur == obj_combat.dresseur_ennemie) {
                return combat_planning_ui_lang("Le dresseur ne switch pas", "Trainers don't switch");
            }
            if (!combat_reserve_vivante_disponible(get_actor_team(_acteur))) {
                return combat_planning_ui_lang("Réserve vide ou KO", "No bench available");
            }
            break;
        case "capture":
            if (obj_combat.type_combat != "sauvage") {
                return combat_planning_ui_lang("Pas un combat sauvage", "Not a wild battle");
            }
            if (get_actor_team(_acteur) != "joueur") {
                return combat_planning_ui_lang("Capture : équipe joueur", "Player only");
            }
            break;
        case "capacite":
            if (!is_struct(_data) || !variable_struct_exists(_data, "move")) {
                return combat_planning_ui_lang("Capacité invalide", "Invalid move");
            }
            var _move = _data.move;
            if (variable_instance_exists(_move, "pp") && _move.pp <= 0) {
                return combat_planning_ui_lang("PP épuisés", "No PP left");
            }
            break;
    }
    return "";
}

/// @description Liste d'options { id, type, data, label, prio, lock } pour l'acteur courant.
function combat_planning_ui_collect_options(_combat, _acteur) {
    var _opts = [];
    if (!instance_exists(_acteur)) return _opts;

    var _is_dresseur = (_acteur == _combat.dresseur_joueur || _acteur == _combat.dresseur_ennemie);
    var _pool = variable_instance_exists(_acteur, "move_pool_act") ? _acteur.move_pool_act : [];

    for (var mi = 0; mi < array_length(_pool); mi++) {
        var _move = _pool[mi];
        var _data = { move: _move, move_index: mi };
        var _type = "capacite";
        var _prio = combat_action_priority_from_type_data(_acteur, _type, _data);
        array_push(_opts, {
            id: "move_" + string(mi),
            type: _type,
            data: _data,
            label: combat_planning_ui_action_label(_type, _data),
            prio: _prio,
            lock: combat_planning_ui_option_lock_reason(_acteur, _type, _data)
        });
    }

    var _types_extra = ["deplacement", "switch"];
    if (_combat.type_combat == "sauvage" && get_actor_team(_acteur) == "joueur") {
        array_push(_types_extra, "capture");
    }
    for (var ti = 0; ti < array_length(_types_extra); ti++) {
        var _t = _types_extra[ti];
        if (_t == "switch" && _is_dresseur) continue;
        var _d = {};
        var _p = combat_action_priority_from_type_data(_acteur, _t, _d);
        array_push(_opts, {
            id: _t,
            type: _t,
            data: _d,
            label: combat_planning_ui_action_label(_t, _d),
            prio: _p,
            lock: combat_planning_ui_option_lock_reason(_acteur, _t, _d)
        });
    }

    return _opts;
}

/// @description Regroupe les options par priorité décroissante (exécution).
function combat_planning_ui_group_options_by_prio(_options) {
    var _groups = [];
    for (var i = 0; i < array_length(_options); i++) {
        var _o = _options[i];
        var _found = -1;
        for (var g = 0; g < array_length(_groups); g++) {
            if (_groups[g].prio == _o.prio) {
                _found = g;
                break;
            }
        }
        if (_found < 0) {
            array_push(_groups, { prio: _o.prio, items: [_o] });
        } else {
            array_push(_groups[_found].items, _o);
        }
    }
    // tri desc priorité
    var _n = array_length(_groups);
    for (var a = 0; a < _n - 1; a++) {
        for (var b = 0; b < _n - a - 1; b++) {
            if (_groups[b].prio < _groups[b + 1].prio) {
                var _tmp = _groups[b];
                _groups[b] = _groups[b + 1];
                _groups[b + 1] = _tmp;
            }
        }
    }
    return _groups;
}

/// @description Actions déjà validées ce cycle (joueur + ennemi).
function combat_planning_ui_committed_actions(_combat) {
    var _out = [];
    var _lists = [_combat.actions_joueur, _combat.actions_ennemi];
    for (var L = 0; L < array_length(_lists); L++) {
        var _arr = _lists[L];
        for (var i = 0; i < array_length(_arr); i++) {
            var _raw = _arr[i];
            var _clone = {
                acteur: _raw.acteur,
                type_action: _raw.type_action,
                data: _raw.data
            };
            combat_action_apply_priority_speed(_clone);
            _clone.label = combat_planning_ui_action_label(_raw.type_action, _raw.data);
            _clone.nom_acteur = instance_exists(_raw.acteur)
                ? _combat.langue_get(_raw.acteur.name) : "?";
            array_push(_out, _clone);
        }
    }
    return _out;
}

/// @description File d'exécution prévue : actions commitées + option hypothétique.
function combat_planning_ui_build_exec_preview(_combat, _hypo_type, _hypo_data, _hypo_acteur) {
    var _acts = combat_planning_ui_committed_actions(_combat);
    if (instance_exists(_hypo_acteur) && _hypo_type != "") {
        var _lock = combat_planning_ui_option_lock_reason(_hypo_acteur, _hypo_type, _hypo_data);
        if (_lock == "") {
            var _hypo = {
                acteur: _hypo_acteur,
                type_action: _hypo_type,
                data: _hypo_data,
                hypothetical: true
            };
            combat_action_apply_priority_speed(_hypo);
            _hypo.label = combat_planning_ui_action_label(_hypo_type, _hypo_data);
            _hypo.nom_acteur = _combat.langue_get(_hypo_acteur.name);
            array_push(_acts, _hypo);
        }
    }
    combat_sort_actions_turn_order(_acts);
    return _acts;
}

/// @description Groupe la file d'exécution par priorité (même P affichés ensemble).
function combat_planning_ui_group_exec_preview(_actions) {
    var _groups = [];
    for (var i = 0; i < array_length(_actions); i++) {
        var _a = _actions[i];
        var _p = _a.priority;
        var _found = -1;
        for (var g = 0; g < array_length(_groups); g++) {
            if (_groups[g].prio == _p) {
                _found = g;
                break;
            }
        }
        if (_found < 0) {
            array_push(_groups, { prio: _p, items: [_a] });
        } else {
            array_push(_groups[_found].items, _a);
        }
    }
    for (var gi = 0; gi < array_length(_groups); gi++) {
        _groups[gi].simultaneous = array_length(_groups[gi].items) > 1;
    }
    // ordre desc priorité (comme resolve_turn)
    var _n = array_length(_groups);
    for (var a = 0; a < _n - 1; a++) {
        for (var b = 0; b < _n - a - 1; b++) {
            if (_groups[b].prio < _groups[b + 1].prio) {
                var _tmp = _groups[b];
                _groups[b] = _groups[b + 1];
                _groups[b + 1] = _tmp;
            }
        }
    }
    return _groups;
}

/// @description Ex-aequo planification : même vitesse effective → choix en même temps.
function combat_planning_ui_tie_planif_info(_combat) {
    if (!is_array(_combat.planning_global)) return { count: 0, noms: "" };
    var _idx = _combat.planning_global_index;
    if (_idx < 0 || _idx >= array_length(_combat.planning_global)) return { count: 0, noms: "" };
    var _vit = _combat.planning_global[_idx].vit;
    var _names = [];
    for (var p = _idx; p < array_length(_combat.planning_global); p++) {
        var _e = _combat.planning_global[p];
        if (abs(_e.vit - _vit) >= 0.001) break;
        if (!instance_exists(_e.acteur)) continue;
        array_push(_names, _combat.langue_get(_e.acteur.name));
    }
    var _joined = "";
    for (var ni = 0; ni < array_length(_names); ni++) {
        if (ni > 0) _joined += ", ";
        _joined += _names[ni];
    }
    return { count: array_length(_names), noms: _joined };
}

function combat_planning_ui_draw_text_dim(_x, _y, _text, _col = make_color_rgb(150, 160, 190)) {
    draw_set_color(_col);
    draw_text(_x, _y, _text);
}

function combat_planning_ui_draw() {
    if (!combat_planning_ui_should_draw()) return;

    var _combat = obj_combat;
    var _acteur = combat_planning_queue_current_acteur(_combat);
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _x1 = floor(_gw * 0.52);
    var _x2 = _gw - 12;
    var _y1 = 68;
    var _y2 = _gh - 72;
    var _pad = 14;
    var _x = _x1 + _pad;
    var _y = _y1 + _pad;
    var _line = 20;
    var _w = _x2 - _x1 - _pad * 2;

    combat_hud_panel(_x1, _y1, _x2, _y2, make_color_rgb(88, 110, 165));

    draw_set_font(fnt_base);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);

    combat_hud_titre_section(_x, _y, combat_planning_ui_lang("Priorité & vitesse", "Priority & speed"));
    _y += _line + 4;

    var _nom = _combat.langue_get(_acteur.name);
    draw_set_color(c_white);
    draw_text(_x, _y, _nom);
    _y += _line;

    var _spd = combat_planning_ui_speed_breakdown(_acteur);
    if (_spd.report_actif) {
        draw_set_color(make_color_rgb(200, 210, 235));
        draw_text(_x, _y, combat_planning_ui_lang("Vitesse ce tour (planif.)", "Speed this planning turn"));
        _y += _line;
        draw_text(_x + 8, _y, string(round(_spd.base)) + " × " + string_format(_spd.mult_ce_tour, 1, 2)
            + " = " + string(round(_spd.effective)));
        _y += _line + 4;
        combat_planning_ui_draw_text_dim(_x, _y,
            combat_planning_ui_lang(
                "Le report vient du coup du tour précédent (×(1−P/10)).",
                "Carry-over from last turn's move (×(1−P/10))."
            ));
        _y += _line + 6;
    } else {
        combat_planning_ui_draw_text_dim(_x, _y,
            combat_planning_ui_lang("Report priorité→vitesse : désactivé", "Priority→speed carry: off"));
        _y += _line + 6;
    }

    var _tie = combat_planning_ui_tie_planif_info(_combat);
    if (_tie.count > 1) {
        draw_set_color(make_color_rgb(255, 220, 130));
        draw_text_ext(_x, _y,
            combat_planning_ui_lang(
                "Même vitesse : choix simultané avec ",
                "Same speed: choose together with "
            ) + _tie.noms, _line, _w);
        _y += _line * min(3, 1 + _tie.count);
        combat_planning_ui_draw_text_dim(_x, _y,
            combat_planning_ui_lang(
                "À l'exécution, ordre aléatoire dans le groupe.",
                "At resolve: random order within the group."
            ));
        _y += _line + 8;
    }

    combat_hud_titre_section(_x, _y, combat_planning_ui_lang("Vos actions (par priorité d'exécution)", "Your actions (by exec. priority)"));
    _y += _line + 4;

    var _opts = combat_planning_ui_collect_options(_combat, _acteur);
    var _groups = combat_planning_ui_group_options_by_prio(_opts);

    for (var gi = 0; gi < array_length(_groups); gi++) {
        var _g = _groups[gi];
        var _pl = combat_planning_ui_format_prio(_g.prio);
        draw_set_color(make_color_rgb(140, 200, 255));
        draw_text(_x, _y, combat_planning_ui_lang("Priorité ", "Priority ") + _pl);
        _y += _line;
        if (array_length(_g.items) > 1) {
            combat_planning_ui_draw_text_dim(_x + 8, _y,
                combat_planning_ui_lang("Plusieurs coups à cette priorité — même rang d'exécution.",
                    "Several moves at this priority — same exec. rank."));
            _y += _line;
        }

        for (var ii = 0; ii < array_length(_g.items); ii++) {
            var _it = _g.items[ii];
            var _locked = (_it.lock != "");
            var _col = _locked ? make_color_rgb(110, 115, 130) : make_color_rgb(230, 235, 250);
            draw_set_color(_col);
            var _bullet = _locked ? "⊘ " : "• ";
            draw_text(_x + 8, _y, _bullet + _it.label);
            _y += _line;
            if (_locked) {
                combat_planning_ui_draw_text_dim(_x + 20, _y, _it.lock, make_color_rgb(255, 140, 140));
                _y += _line;
            } else if (_spd.report_actif) {
                var _nm = combat_planning_ui_next_turn_mult(_it.prio);
                combat_planning_ui_draw_text_dim(_x + 20, _y,
                    combat_planning_ui_lang("Tour suivant : vit × ", "Next turn: spd × ")
                    + string_format(_nm, 1, 2) + " (P=" + _pl + ")");
                _y += _line;
            }
            if (_y > _y2 - 120) break;
        }
        _y += 4;
        if (_y > _y2 - 100) break;
    }

    // Aperçu file globale d'exécution (actions déjà choisies)
    var _committed = combat_planning_ui_committed_actions(_combat);
    if (array_length(_committed) > 0) {
        _y = min(_y, _y2 - 90);
        combat_hud_titre_section(_x, _y, combat_planning_ui_lang("Déjà planifié ce tour", "Already planned"));
        _y += _line + 2;
        var _exec_g = combat_planning_ui_group_exec_preview(_committed);
        for (var eg = 0; eg < array_length(_exec_g); eg++) {
            var _eg = _exec_g[eg];
            var _sim = _eg.simultaneous
                ? combat_planning_ui_lang(" ⟷ simultané", " ⟷ simultaneous") : "";
            draw_set_color(make_color_rgb(180, 190, 220));
            draw_text(_x, _y, "P" + combat_planning_ui_format_prio(_eg.prio) + _sim);
            _y += _line;
            for (var ei = 0; ei < array_length(_eg.items); ei++) {
                var _ea = _eg.items[ei];
                draw_text(_x + 8, _y, _ea.nom_acteur + " : " + _ea.label);
                _y += _line;
            }
        }
    }

    draw_set_color(make_color_rgb(120, 130, 160));
    var _foot_y = _y2 - _pad - _line;
    draw_text_ext(_x, _foot_y,
        combat_planning_ui_lang(
            "Validez via le menu à gauche. Priorité = ordre d'exécution ce tour ; report = vitesse au prochain choix.",
            "Confirm via left menu. Priority = exec. order this turn; carry = speed next planning turn."
        ), _line - 2, _w);
    draw_set_color(c_white);
}

/// @description Tests unitaires légers (show_debug_message). Appeler depuis la console debug si besoin.
function combat_planning_ui_run_self_tests() {
    var _fail = 0;

    if (combat_action_priority_from_type_data(noone, "capture", {}) != 4) {
        show_debug_message("[planning_ui] FAIL: capture prio 4");
        _fail++;
    }
    if (combat_action_priority_from_type_data(noone, "switch", {}) != 6) {
        show_debug_message("[planning_ui] FAIL: switch prio 6");
        _fail++;
    }
    if (combat_action_priority_from_type_data(noone, "deplacement", {}) != 2) {
        show_debug_message("[planning_ui] FAIL: depl prio 2");
        _fail++;
    }
    if (abs(combat_planning_ui_next_turn_mult(5) - 0.5) >= 0.001) {
        show_debug_message("[planning_ui] FAIL: next mult P5");
        _fail++;
    }
    if (abs(combat_planning_ui_next_turn_mult(-3) - 1.3) >= 0.001) {
        show_debug_message("[planning_ui] FAIL: next mult P-3");
        _fail++;
    }

    var _opts = [
        { prio: 0, label: "a" },
        { prio: 2, label: "b" },
        { prio: 2, label: "c" },
        { prio: -1, label: "d" }
    ];
    var _grp = combat_planning_ui_group_options_by_prio(_opts);
    if (array_length(_grp) != 3) {
        show_debug_message("[planning_ui] FAIL: group count");
        _fail++;
    }
    if (_grp[0].prio != 2 || array_length(_grp[0].items) != 2) {
        show_debug_message("[planning_ui] FAIL: group first prio 2");
        _fail++;
    }

    if (_fail == 0) show_debug_message("[planning_ui] All self-tests passed.");
    else show_debug_message("[planning_ui] " + string(_fail) + " test(s) failed.");
    return _fail;
}
