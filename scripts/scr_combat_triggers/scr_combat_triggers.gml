/// @description Triggers de combat — config sur l'attaque (effets_triggers).

function combat_triggers_init() {
    if (!instance_exists(obj_combat)) return;
    obj_combat.combat_triggers_list = [];
}

function combat_triggers_reset() {
    combat_triggers_init();
}

function combat_triggers_list() {
    if (!instance_exists(obj_combat)) return [];
    combat_triggers_init();
    return obj_combat.combat_triggers_list;
}

function combat_trigger_move_key(_move) {
    if (!instance_exists(_move)) return "";
    if (variable_instance_exists(_move, "move_id") && is_string(_move.move_id) && _move.move_id != "") {
        return _move.move_id;
    }
    return string(_move);
}

function combat_trigger_effet_portee(_effet) {
    if (variable_struct_exists(_effet, "portee")) return _effet.portee;
    return "par_cible";
}

function combat_trigger_statut_lie(_move, _effet) {
    if (!is_undefined(_effet) && variable_struct_exists(_effet, "statut_visuel")) {
        var _sv = _effet.statut_visuel;
        if (is_string(_sv) && _sv != "") return _sv;
    }
    if (!instance_exists(_move) || !variable_instance_exists(_move, "effets_statuts")) return "";
    if (!is_array(_move.effets_statuts) || array_length(_move.effets_statuts) == 0) return "";
    var _ef = _move.effets_statuts[0];
    return variable_struct_exists(_ef, "statut") ? _ef.statut : "";
}

function combat_move_has_global_unique_trigger(_move) {
    var _effets = combat_move_get_effets_triggers(_move);
    for (var i = 0; i < array_length(_effets); i++) {
        if (combat_trigger_effet_portee(_effets[i]) == "global_unique_par_lanceur") return true;
    }
    return false;
}

function combat_trigger_find_index(_move_key, _source, _cible) {
    var _list = combat_triggers_list();
    for (var i = 0; i < array_length(_list); i++) {
        var _t = _list[i];
        if (_t.move_key != _move_key) continue;
        if (_source != noone && _t.source != _source) continue;
        if (_cible != noone && _t.cible != _cible) continue;
        return i;
    }
    return -1;
}

function combat_trigger_get_holder(_move_key, _source) {
    var _list = combat_triggers_list();
    for (var i = 0; i < array_length(_list); i++) {
        var _t = _list[i];
        if (_t.move_key == _move_key && _t.source == _source) return _t.cible;
    }
    return noone;
}

function combat_trigger_get_active(_move_key, _source, _cible) {
    var _idx = combat_trigger_find_index(_move_key, _source, _cible);
    if (_idx < 0) return undefined;
    return combat_triggers_list()[_idx];
}

function combat_trigger_retirer_index(_idx) {
    var _list = combat_triggers_list();
    if (_idx < 0 || _idx >= array_length(_list)) return;
    var _t = _list[_idx];
    if (instance_exists(_t.cible) && is_string(_t.statut_lie) && _t.statut_lie != "") {
        combat_statut_remove(_t.cible, _t.statut_lie);
    }
    array_delete(_list, _idx, 1);
}

function combat_trigger_retirer(_move_key, _source, _cible) {
    var _idx = combat_trigger_find_index(_move_key, _source, _cible);
    if (_idx >= 0) combat_trigger_retirer_index(_idx);
}

function combat_trigger_purge_statut_autres(_move, _effet, _cible_gardee) {
    var _sid = combat_trigger_statut_lie(_move, _effet);
    if (_sid == "") return;
    var _tous = get_tous_acteurs();
    for (var i = 0; i < array_length(_tous); i++) {
        var _a = _tous[i].acteur;
        if (!instance_exists(_a) || _a == _cible_gardee) continue;
        if (combat_statut_stacks(_a, _sid) > 0) {
            combat_statut_remove(_a, _sid);
        }
    }
}

function combat_trigger_on_acteur_retire(_acteur) {
    if (!instance_exists(_acteur)) return;
    var _list = combat_triggers_list();
    for (var i = array_length(_list) - 1; i >= 0; i--) {
        var _t = _list[i];
        if (_t.source == _acteur || _t.cible == _acteur) {
            combat_trigger_retirer_index(i);
        }
    }
}

function combat_trigger_preparer_portee(_effet, _move_key, _source, _cible) {
    var _portee = combat_trigger_effet_portee(_effet);
    var _limite = variable_struct_exists(_effet, "limite") ? _effet.limite : 1;
    var _list = combat_triggers_list();

    if (_portee == "global_unique_par_lanceur") {
        for (var i = array_length(_list) - 1; i >= 0; i--) {
            if (_list[i].move_key == _move_key && _list[i].source == _source) {
                combat_trigger_retirer_index(i);
            }
        }
        return;
    }

    if (_portee == "par_cible") {
        combat_trigger_retirer(_move_key, _source, _cible);
        return;
    }

    if (_portee == "par_cible_globale") {
        for (var j = array_length(_list) - 1; j >= 0; j--) {
            if (_list[j].move_key == _move_key && _list[j].cible == _cible) {
                combat_trigger_retirer_index(j);
            }
        }
        return;
    }

    if (_portee == "limite_n") {
        var _count = 0;
        var _oldest = -1;
        for (var k = 0; k < array_length(_list); k++) {
            if (_list[k].move_key != _move_key) continue;
            if (_oldest < 0) _oldest = k;
            _count++;
        }
        while (_count >= _limite && _oldest >= 0) {
            combat_trigger_retirer_index(_oldest);
            _count--;
            _oldest = -1;
            _list = combat_triggers_list();
            for (var m = 0; m < array_length(_list); m++) {
                if (_list[m].move_key == _move_key) { _oldest = m; break; }
            }
        }
    }
}

function combat_trigger_get_activation(_effet) {
    if (!variable_struct_exists(_effet, "activation")) {
        return {
            flinch: false,
            annule_degats: false,
            priorite_bonus: 0,
            consomme: false,
            move_id: "",
            effets_stats: [],
            effets_statuts: []
        };
    }
    var _a = _effet.activation;
    var _out = {
        flinch: variable_struct_exists(_a, "flinch") ? _a.flinch : false,
        annule_degats: variable_struct_exists(_a, "annule_degats") ? _a.annule_degats : false,
        priorite_bonus: variable_struct_exists(_a, "priorite_bonus") ? _a.priorite_bonus : 0,
        consomme: variable_struct_exists(_a, "consomme") ? _a.consomme : false,
        move_id: variable_struct_exists(_a, "move_id") ? _a.move_id : "",
        effets_stats: variable_struct_exists(_a, "effets_stats") ? _a.effets_stats : [],
        effets_statuts: variable_struct_exists(_a, "effets_statuts") ? _a.effets_statuts : []
    };
    if (variable_struct_exists(_a, "priorite")) _out.priorite = _a.priorite;
    return _out;
}

function combat_move_get_effets_triggers(_move) {
    if (!variable_instance_exists(_move, "effets_triggers") || !is_array(_move.effets_triggers)) return [];
    return _move.effets_triggers;
}

/// @description La cible porte-t-elle le marqueur de cette attaque pour ce lanceur ?
function combat_trigger_est_marque(_move, _source, _cible) {
    if (!instance_exists(_move) || !instance_exists(_source) || !instance_exists(_cible)) return false;

    var _move_key = combat_trigger_move_key(_move);
    if (_move_key == "") return false;

    var _holder = combat_trigger_get_holder(_move_key, _source);
    if (instance_exists(_holder)) return _cible == _holder;

    if (!combat_move_has_global_unique_trigger(_move)) return false;

    var _sid = combat_trigger_statut_lie(_move, undefined);
    if (_sid == "" || combat_statut_stacks(_cible, _sid) <= 0) return false;

    var _tous = get_tous_acteurs();
    var _seul = noone;
    var _nb = 0;
    for (var i = 0; i < array_length(_tous); i++) {
        var _a = _tous[i].acteur;
        if (!instance_exists(_a) || combat_statut_stacks(_a, _sid) <= 0) continue;
        _seul = _a;
        _nb++;
    }
    return (_nb == 1 && _seul == _cible);
}

/// @description Avant les dégâts : déplacer le marqueur global unique vers la nouvelle cible visée.
function combat_trigger_relocate_global_unique(_move, _source, _new_cible) {
    if (!instance_exists(_move) || !instance_exists(_source) || !instance_exists(_new_cible)) return;

    var _move_key = combat_trigger_move_key(_move);
    var _effets = combat_move_get_effets_triggers(_move);
    for (var i = 0; i < array_length(_effets); i++) {
        var _ef = _effets[i];
        if (combat_trigger_effet_portee(_ef) != "global_unique_par_lanceur") continue;
        combat_trigger_preparer_portee(_ef, _move_key, _source, _new_cible);
        combat_trigger_purge_statut_autres(_move, _ef, _new_cible);
    }
}

function combat_trigger_get_priority_for_action(_action) {
    if (_action.type_action != "capacite") return 0;
    if (!variable_struct_exists(_action, "data") || !variable_struct_exists(_action.data, "move")) return 0;
    if (!variable_struct_exists(_action.data, "cibles")) return 0;

    var _move = _action.data.move;
    var _bonus = 0;
    var _effets = combat_move_get_effets_triggers(_move);
    for (var i = 0; i < array_length(_effets); i++) {
        var _act = combat_trigger_get_activation(_effets[i]);
        for (var c = 0; c < array_length(_action.data.cibles); c++) {
            var _cible = _action.data.cibles[c];
            if (!instance_exists(_cible)) continue;
            if (!combat_trigger_est_marque(_move, _action.acteur, _cible)) continue;
            if (variable_struct_exists(_act, "priorite") && is_real(_act.priorite)) {
                var _base = variable_instance_exists(_move, "priorite") ? _move.priorite : 0;
                return _act.priorite - _base;
            }
            _bonus = max(_bonus, _act.priorite_bonus);
        }
    }
    return _bonus;
}

/// @returns {struct|undefined}
function combat_trigger_try_activate(_move, _source, _cible, _effet) {
    if (!instance_exists(_source) || !instance_exists(_cible) || _cible.hp <= 0) return undefined;
    if (!combat_trigger_est_marque(_move, _source, _cible)) return undefined;

    var _chance = variable_struct_exists(_effet, "chance") ? _effet.chance : 1.0;
    if (_chance < 1 && random(1) > _chance) return undefined;

    return combat_trigger_get_activation(_effet);
}

function combat_trigger_appliquer_activation(_activation, _move, _source, _cible) {
    if (!is_struct(_activation) || !instance_exists(_cible)) return;

    var _nom = instance_exists(obj_combat) ? obj_combat.langue_get(_move.nom) : "?";

    if (_activation.flinch) {
        combat_marquer_action_annulee(_cible, _nom);
        combat_statut_popup(_cible, "Flinch ! (" + _nom + ")");
    }

    if (variable_struct_exists(_activation, "effets_stats") && is_array(_activation.effets_stats)) {
        for (var i = 0; i < array_length(_activation.effets_stats); i++) {
            var _ef = _activation.effets_stats[i];
            var _ch = variable_struct_exists(_ef, "chance") ? _ef.chance : 1.0;
            if (_ch < 1 && random(1) > _ch) continue;
            apply_combat_boost(_cible, "boost_" + _ef.stat, _ef.delta, _source, _nom);
        }
    }

    if (variable_struct_exists(_activation, "effets_statuts") && is_array(_activation.effets_statuts)) {
        for (var j = 0; j < array_length(_activation.effets_statuts); j++) {
            var _es = _activation.effets_statuts[j];
            var _ch2 = variable_struct_exists(_es, "chance") ? _es.chance : 1.0;
            if (_ch2 < 1 && random(1) > _ch2) continue;
            combat_statut_apply(_cible, _es.statut,
                variable_struct_exists(_es, "tours") ? _es.tours : 3,
                _source, _nom);
        }
    }

    if (_activation.consomme) {
        combat_trigger_retirer(combat_trigger_move_key(_move), _source, _cible);
    }
}

function combat_trigger_poser(_move, _source, _cible, _effet) {
    if (!instance_exists(_move) || !instance_exists(_source) || !instance_exists(_cible) || _cible.hp <= 0) return;

    var _move_key = combat_trigger_move_key(_move);
    if (_move_key == "") return;

    var _chance = variable_struct_exists(_effet, "chance") ? _effet.chance : 1.0;
    if (_chance < 1 && random(1) > _chance) return;

    if (combat_trigger_get_active(_move_key, _source, _cible) != undefined) return;

    combat_trigger_preparer_portee(_effet, _move_key, _source, _cible);
    combat_trigger_purge_statut_autres(_move, _effet, _cible);

    array_push(combat_triggers_list(), {
        move_key: _move_key,
        source: _source,
        cible: _cible,
        statut_lie: combat_trigger_statut_lie(_move, _effet),
        effet: _effet
    });

    var _nom = instance_exists(obj_combat) ? obj_combat.langue_get(_move.nom) : "?";
    combat_statut_popup(_cible, _nom + " — marqueur actif !");
}

function combat_trigger_poser_apres_degats(_move, _source, _cible) {
    if (!instance_exists(_move) || !instance_exists(_source) || !instance_exists(_cible)) return;
    var _effets = combat_move_get_effets_triggers(_move);
    for (var i = 0; i < array_length(_effets); i++) {
        combat_trigger_poser(_move, _source, _cible, _effets[i]);
    }
}

function combat_trigger_move_effectif(_move, _activation) {
    if (!is_struct(_activation)) return _move;
    if (!variable_struct_exists(_activation, "move_id")) return _move;
    var _mid = _activation.move_id;
    if (!is_string(_mid) || _mid == "") return _move;
    var _alt = move_create(_mid);
    if (!instance_exists(_alt)) return _move;
    return _alt;
}
