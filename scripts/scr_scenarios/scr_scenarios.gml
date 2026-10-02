// ============================================================
// scr_scenarios — Scénarios de test (datafiles/data/scenarios.json)
// voir docs/14-effets.md §Scénarios
//
// Un scénario = combat libre figé + état initial + graine aléatoire.
// Lancement : hub (Scénarios de test), engine (bouton Tester → _launch.json),
// ou F6 en combat pour relancer le dernier scénario.
// ============================================================

function scenario_liste_ids() {
    data_init();
    if (!is_struct(global.data_scenarios)) return [];
    var _ids = variable_struct_get_names(global.data_scenarios);
    array_sort(_ids, true);
    return _ids;
}

function scenario_nom(_id) {
    data_init();
    var _s = global.data_scenarios[$ _id];
    if (!is_struct(_s)) return string(_id);
    var _n = _s[$ "nom"];
    if (is_struct(_n)) return _n[$ global.langue] ?? string(_id);
    if (is_string(_n) && _n != "") return _n;
    return string(_id);
}

function scenario_objectif(_id) {
    data_init();
    var _s = global.data_scenarios[$ _id];
    if (!is_struct(_s)) return "";
    var _o = _s[$ "objectif"];
    if (is_struct(_o)) return _o[$ global.langue] ?? "";
    return is_string(_o) ? _o : "";
}

/// @description Configure global.combat_libre depuis le scénario puis lance le combat.
function scenario_lancer(_id) {
    data_init();
    var _s = global.data_scenarios[$ _id];
    if (!is_struct(_s)) {
        show_debug_message("[SCENARIO] Inconnu : " + string(_id));
        data_toast("Scénario inconnu : " + string(_id));
        return false;
    }

    combat_libre_reset();
    var _cfg = global.combat_libre;
    var _camps = ["joueur", "ennemi"];
    for (var c = 0; c < 2; c++) {
        var _src = _s[$ _camps[c]];
        if (!is_struct(_src)) continue;
        var _dst = _cfg[$ _camps[c]];
        if (variable_struct_exists(_src, "dresseur")) _dst.dresseur = _src.dresseur;
        if (is_array(_src[$ "equipe"])) {
            _dst.equipe = [];
            var _max = regle_get("equipe.max", 6);
            for (var i = 0; i < min(_max, array_length(_src.equipe)); i++) array_push(_dst.equipe, _src.equipe[i]);
        }
    }
    if (variable_struct_exists(_s, "mode")) _cfg.mode = _s.mode;
    _cfg.camp_humain = combat_libre_camp_humain_pour_mode(_cfg.mode);
    if (variable_struct_exists(_s, "ia_type")) _cfg.ia_type = _s.ia_type;
    if (variable_struct_exists(_s, "difficulte")) _cfg.difficulte = _s.difficulte;
    if (variable_struct_exists(_s, "ordre_equipes")) _cfg.test.ordre_equipes = _s.ordre_equipes;
    _cfg.test.debug_combat = _s[$ "debug_combat"] ?? true;
    if (is_struct(_s[$ "mecaniques"])) {
        var _mk = variable_struct_get_names(_s.mecaniques);
        for (var m = 0; m < array_length(_mk); m++) _cfg.test.mecaniques[$ _mk[m]] = _s.mecaniques[$ _mk[m]];
    }

    debug_menu_start_combat_libre();
    global.scenario_pending = { id: _id, def: _s };
    global.scenario_dernier_id = _id;
    show_debug_message("[SCENARIO] Lancement : " + string(_id));
    return true;
}

/// @description Appelé par obj_turnBasedController (Create) après construction des équipes.
function scenario_appliquer_au_combat() {
    if (!variable_global_exists("scenario_pending") || !is_struct(global.scenario_pending)) {
        global.scenario_actif = undefined;
        return;
    }
    var _p = global.scenario_pending;
    global.scenario_pending = undefined;
    global.scenario_actif = _p;
    var _s = _p.def;

    var _graine = _s[$ "graine"] ?? -1;
    if (_graine >= 0) random_set_seed(_graine);
    else randomize();
    global.scenario_graine = random_get_seed();

    var _etats = _s[$ "etat_initial"];
    if (is_array(_etats)) {
        for (var i = 0; i < array_length(_etats); i++) scenario_appliquer_etat(_etats[i]);
    }

    if (combat_debug_active()) {
        combat_debug_log("Scénario « " + scenario_nom(_p.id) + " » (graine " + string(global.scenario_graine) + ")", COMBAT_DBG_CAT_ACTION);
        var _obj = scenario_objectif(_p.id);
        if (_obj != "") combat_debug_log("Objectif : " + _obj, COMBAT_DBG_CAT_ACTION);
    }
}

/// @param _e { camp:"joueur"|"ennemi", slot:int|"dresseur", talent, hp_pct, statuts:[{id,tours}], boosts:{stat:paliers} }
function scenario_appliquer_etat(_e) {
    if (!is_struct(_e) || !instance_exists(obj_combat)) return;
    var _camp = _e[$ "camp"] ?? "joueur";
    var _slot = _e[$ "slot"] ?? 0;
    var _a = noone;
    if (is_string(_slot)) {
        _a = (_camp == "joueur") ? obj_combat.dresseur_joueur : obj_combat.dresseur_ennemie;
    } else {
        var _eq = (_camp == "joueur") ? obj_combat.equipe_joueur : obj_combat.equipe_ennemi;
        if (instance_exists(_eq) && _slot >= 0 && _slot < array_length(_eq.creatures)) _a = _eq.creatures[_slot];
    }
    if (!instance_exists(_a)) {
        show_debug_message("[SCENARIO] etat_initial : acteur introuvable (" + _camp + " / " + string(_slot) + ")");
        return;
    }

    if (is_string(_e[$ "talent"])) {
        if (variable_instance_exists(_a, "talent") && instance_exists(_a.talent)) instance_destroy(_a.talent);
        _a.talent = talent_create(_e.talent, _a);
    }
    if (variable_struct_exists(_e, "hp_pct") && variable_instance_exists(_a, "hp_max")) {
        _a.hp = clamp(ceil(_a.hp_max * _e.hp_pct / 100), 0, _a.hp_max);
    }
    var _st = _e[$ "statuts"];
    if (is_array(_st)) {
        for (var i = 0; i < array_length(_st); i++) {
            var _s = _st[i];
            var _sid = is_struct(_s) ? (_s[$ "id"] ?? "") : string(_s);
            var _tours = is_struct(_s) ? (_s[$ "tours"] ?? -1) : -1;
            combat_statut_apply(_a, _sid, _tours, noone, "Scénario");
        }
    }
    var _b = _e[$ "boosts"];
    if (is_struct(_b)) {
        var _bk = variable_struct_get_names(_b);
        for (var k = 0; k < array_length(_bk); k++) {
            var _var = "boost_" + _bk[k];
            if (variable_instance_exists(_a, _var)) variable_instance_set(_a, _var, clamp(_b[$ _bk[k]], -6, 6));
        }
    }
}

/// @description F6 : relance le dernier scénario (après F5 pour prendre les nouvelles données).
function scenario_handle_input() {
    if (!keyboard_check_pressed(vk_f6)) return;
    if (!variable_global_exists("scenario_dernier_id") || !is_string(global.scenario_dernier_id)) {
        data_toast("Aucun scénario lancé");
        return;
    }
    scenario_lancer(global.scenario_dernier_id);
}

/// @description Vérifie _launch.json toutes les ~0,5 s (hub et combat) : l'engine peut lancer à chaud.
function scenario_poll_launch() {
    if (!variable_global_exists("scenario_poll_timer")) global.scenario_poll_timer = 0;
    global.scenario_poll_timer++;
    if (global.scenario_poll_timer < 30) return false;
    global.scenario_poll_timer = 0;
    return scenario_consommer_launch_file();
}

/// @description Lit datafiles/_launch.json (écrit par l'engine, bouton Tester), le supprime, lance.
/// @returns {bool} true si un lancement a eu lieu
function scenario_consommer_launch_file() {
    var _src = data_source_dir();
    if (_src == "") return false;
    var _path = _src + "_launch.json";
    if (!file_exists(_path)) return false;
    var _buf = buffer_load(_path);
    if (_buf == -1) return false;
    var _txt = buffer_read(_buf, buffer_text);
    buffer_delete(_buf);
    file_delete(_path);
    var _l = undefined;
    try { _l = json_parse(_txt); } catch (_err) { show_debug_message("[SCENARIO] _launch.json invalide"); return false; }
    if (!is_struct(_l)) return false;
    data_reload();
    var _sid = _l[$ "scenario"];
    if (is_string(_sid) && _sid != "") return scenario_lancer(_sid);
    return false;
}
