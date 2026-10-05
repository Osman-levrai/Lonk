// =============================================================================
// Planification globale (mode ordre dynamique) — voir docs/09-combat-ordre-dynamique.md
// =============================================================================

function combat_planning_use_global() {
    return combat_ordre_dynamique_active();
}

function combat_priorite_report_vitesse_active() {
    return combat_test_mecanique_active("priorite_report_vitesse", false);
}

function combat_planning_ensure_mult_vars(_acteur) {
    if (!instance_exists(_acteur)) return;
    if (!variable_instance_exists(_acteur, "combat_vitesse_mult_ce_tour")) {
        _acteur.combat_vitesse_mult_ce_tour = 1;
    }
    if (!variable_instance_exists(_acteur, "combat_vitesse_mult_prochain_tour")) {
        _acteur.combat_vitesse_mult_prochain_tour = 1;
    }
}

/// @description Applique le report du tour précédent ; appeler une fois par cycle de planification.
function combat_planning_begin_turn_speed_mults() {
    if (!combat_priorite_report_vitesse_active()) return;
    var _all = get_tous_acteurs();
    for (var i = 0; i < array_length(_all); i++) {
        var _a = _all[i].acteur;
        combat_planning_ensure_mult_vars(_a);
        var _pending = _a.combat_vitesse_mult_prochain_tour;
        if (_pending == undefined || _pending <= 0) _pending = 1;
        _a.combat_vitesse_mult_ce_tour = _pending;
        _a.combat_vitesse_mult_prochain_tour = 1;
    }
}

function combat_planning_vitesse_effective(_acteur) {
    if (!instance_exists(_acteur)) return 0;
    var _v = get_final_stat(_acteur, "vitesse");
    if (!combat_priorite_report_vitesse_active()) return _v;
    combat_planning_ensure_mult_vars(_acteur);
    var _m = _acteur.combat_vitesse_mult_ce_tour;
    if (_m == undefined || _m <= 0) _m = 1;
    return _v * _m;
}

function combat_action_priority_from_type_data(_acteur, _type, _data) {
    if (_type == "capture") return regle_get("priorites_actions.capture", 4);
    if (_type == "switch") return regle_get("priorites_actions.switch", 6);
    if (_type == "deplacement") return regle_get("priorites_actions.deplacement", 2);
    if (_type == "capacite" && is_struct(_data) && variable_struct_exists(_data, "move")
    && variable_instance_exists(_data.move, "priorite")) {
        var _pa = { acteur: _acteur, type_action: _type, data: _data };
        return _data.move.priorite + combat_trigger_get_priority_for_action(_pa);
    }
    return 0;
}

function combat_planning_after_action_confirmed(_combat, _acteur, _type, _data) {
    if (!combat_priorite_report_vitesse_active() || !instance_exists(_acteur)) return;
    combat_planning_ensure_mult_vars(_acteur);
    var _prio = combat_action_priority_from_type_data(_acteur, _type, _data);
    _acteur.combat_vitesse_mult_prochain_tour = 1 - (_prio / 10);
}

function combat_planning_build_global_queue(_combat) {
    combat_sync_acteurs_terrain();
    var _entries = [];
    var _all = get_tous_acteurs();
    for (var i = 0; i < array_length(_all); i++) {
        var _a = _all[i].acteur;
        if (!instance_exists(_a) || !combat_acteur_est_vivant(_a)) continue;
        var _vit = combat_planning_vitesse_effective(_a);
        var _pseudo = { acteur: _a, type_action: "apercu", data: {} };
        var _tie = combat_ordre_tie_index_for_action(_pseudo);
        array_push(_entries, {
            acteur: _a,
            camp: _all[i].equipe,
            vit: _vit,
            tie: _tie
        });
    }
    var _n = array_length(_entries);
    for (var a = 0; a < _n - 1; a++) {
        for (var b = 0; b < _n - a - 1; b++) {
            var _swap = false;
            if (_entries[b].vit < _entries[b + 1].vit) _swap = true;
            else if (abs(_entries[b].vit - _entries[b + 1].vit) < 0.001
                && _entries[b].tie > _entries[b + 1].tie) _swap = true;
            if (_swap) {
                var _tmp = _entries[b];
                _entries[b] = _entries[b + 1];
                _entries[b + 1] = _tmp;
            }
        }
    }
    var _gid = 0;
    for (var t = 0; t < _n; t++) {
        if (t > 0 && abs(_entries[t].vit - _entries[t - 1].vit) >= 0.001) _gid++;
        _entries[t].tie_group_id = _gid;
    }
    _combat.planning_global = _entries;
    _combat.planning_global_index = 0;
}

function combat_planning_queue_current(_combat) {
    if (!is_array(_combat.planning_global)) return undefined;
    var _i = _combat.planning_global_index;
    if (_i < 0 || _i >= array_length(_combat.planning_global)) return undefined;
    return _combat.planning_global[_i];
}

function combat_planning_queue_current_acteur(_combat) {
    var _e = combat_planning_queue_current(_combat);
    if (_e == undefined) return noone;
    return _e.acteur;
}

function combat_planning_global_active(_combat) {
    return combat_planning_use_global()
        && is_array(_combat.planning_global)
        && array_length(_combat.planning_global) > 0;
}

function combat_planning_skip_current(_combat) {
    _combat.planning_global_index++;
    combat_planning_suivant(_combat);
}

function combat_planning_commit_action(_combat, _acteur, _type, _data) {
    var _camp = get_actor_team(_acteur);
    var _act = { acteur: _acteur, type_action: _type, data: _data };
    // Points d'action insuffisants (IA) : l'acteur passe (voir docs/15-points-action-read.md)
    if (!combat_action_payer(_act)) {
        _type = "passer";
        _data = {};
        _act = { acteur: _acteur, type_action: _type, data: _data, cout_pa: 0, pa_source: "reel" };
    }
    if (_camp == "joueur") {
        array_push(_combat.actions_joueur, _act);
    } else if (_camp == "ennemi") {
        array_push(_combat.actions_ennemi, _act);
    }
    combat_planning_after_action_confirmed(_combat, _acteur, _type, _data);
    var _cout_commit = variable_struct_exists(_act, "cout_pa") ? _act.cout_pa : 0;
    if (combat_pa_reprendre(_acteur, _type, _cout_commit)) {
        if (combat_camp_est_humain(_camp)) {
            _combat.activer();
            return;
        }
        combat_planning_suivant(_combat);
        return;
    }
    _combat.planning_global_index++;
    combat_planning_suivant(_combat);
}

function combat_planning_suivant(_combat) {
    if (!combat_planning_use_global()) return;

    while (_combat.planning_global_index < array_length(_combat.planning_global)) {
        var _entry = combat_planning_queue_current(_combat);
        if (_entry == undefined) break;

        var _acteur = _entry.acteur;
        _combat.tour_actuel = _entry.camp;

        if (!instance_exists(_acteur) || !combat_acteur_est_vivant(_acteur)) {
            _combat.planning_global_index++;
            continue;
        }

        if (combat_camp_est_humain(_entry.camp)) {
            _combat.activer();
            return;
        }

        if (ai_planifier_un_acteur(_combat, _acteur)) return;
        _combat.planning_global_index++;
    }

    obj_turnBasedController.tours_fini = true;
    _combat.desactiver_boutons();
}

function combat_planning_start_global(_combat) {
    combat_planning_begin_turn_speed_mults();
    _combat.actions_joueur = [];
    _combat.actions_ennemi = [];
    combat_planning_build_global_queue(_combat);
    combat_planning_suivant(_combat);
}
