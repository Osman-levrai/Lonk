// ============================================================
// scr_effects — Moteur d'effets data-driven (talents + moves)
// voir docs/14-effets.md
//
// Format d'une entrée (talents.json effets[] ou moves.json effets[]) :
//   { hook, conditions:[{type,...}], cibles, actions:[{type,...}],
//     limites:{par_tour,par_combat,chaine_max}, feedback:{popup} }
// Une entrée est « DSL » si elle a un tableau `actions` ; sinon c'est
// l'ancien format (`action` string) géré par __talent_appliquer_effet.
// Le catalogue (labels, paramètres) est dans datafiles/data/effects_registry.json.
// ============================================================

function effects_is_dsl(_e) {
    return is_struct(_e) && variable_struct_exists(_e, "actions") && is_array(_e.actions);
}

/// @description À appeler au début d'un combat (controller Create).
function effects_combat_reset() {
    global.effects_tour = 1;
    global.effects_usage = {};
    global.effects_depth = 0;
}

function effects_ensure_state() {
    if (!variable_global_exists("effects_tour")) effects_combat_reset();
}

/// @description Fin de tour : ON_TURN_END pour chaque acteur présent, puis compteur de tour +1.
function effects_fin_de_tour() {
    effects_ensure_state();
    if (instance_exists(obj_combat)) {
        var _all = get_tous_acteurs();
        for (var i = 0; i < array_length(_all); i++) {
            var _a = _all[i].acteur;
            if (!combat_acteur_est_vivant(_a)) continue;
            emit_combat_hook(COMBAT_HOOK.ON_TURN_END, _a, { acteur: _a, tour: global.effects_tour });
        }
    }
    global.effects_tour++;
}

/// @description Exécute les effets DSL d'un move pour un hook donné (porteur = lanceur).
function effects_run_move(_move, _hook, _ctx, _acteur) {
    if (!instance_exists(_move) || !variable_instance_exists(_move, "effets")) return;
    var _list = _move.effets;
    if (!is_array(_list) || array_length(_list) == 0) return;
    var _label = is_struct(_move.nom) ? (_move.nom[$ global.langue] ?? "Move") : string(_move.nom);
    var _mid = variable_instance_exists(_move, "move_id") ? string(_move.move_id) : string(_move);
    for (var i = 0; i < array_length(_list); i++) {
        var _e = _list[i];
        if (!effects_is_dsl(_e)) continue;
        if (talent_hook_from_string(_e[$ "hook"] ?? "") != _hook) continue;
        effects_run_entry(_e, _hook, _ctx, _acteur, _label, "move:" + _mid + "#" + string(i));
    }
}

/// @description Point d'entrée unique : conditions → limites → cibles → actions → feedback.
function effects_run_entry(_e, _hook, _ctx, _owner, _label, _key) {
    effects_ensure_state();
    if (!instance_exists(_owner)) return false;

    var _lim = _e[$ "limites"] ?? {};
    var _chaine_max = _lim[$ "chaine_max"] ?? regle_get("talents.chaine_max", 2);
    if (global.effects_depth >= _chaine_max) {
        effects_log(_label, "bloqué (chaîne max " + string(_chaine_max) + ")");
        return false;
    }

    var _conds = _e[$ "conditions"] ?? [];
    for (var i = 0; i < array_length(_conds); i++) {
        if (!effects_condition_ok(_conds[i], _ctx, _owner, _hook)) return false;
    }

    var _ukey = string(_owner) + "|" + _key;
    var _u = global.effects_usage[$ _ukey];
    if (_u == undefined) {
        _u = { tour: -1, n_tour: 0, n_combat: 0 };
        global.effects_usage[$ _ukey] = _u;
    }
    if (_u.tour != global.effects_tour) { _u.tour = global.effects_tour; _u.n_tour = 0; }
    var _par_tour = _lim[$ "par_tour"] ?? -1;
    var _par_combat = _lim[$ "par_combat"] ?? -1;
    if (_par_tour >= 0 && _u.n_tour >= _par_tour) { effects_log(_label, "limite par tour atteinte"); return false; }
    if (_par_combat >= 0 && _u.n_combat >= _par_combat) { effects_log(_label, "limite par combat atteinte"); return false; }
    _u.n_tour++;
    _u.n_combat++;

    var _cibles = effects_resolve_cibles(_e[$ "cibles"] ?? "owner", _ctx, _owner);
    effects_log(_label, "déclenché (" + string(_e[$ "hook"]) + ", " + string(array_length(_cibles)) + " cible(s))");

    global.effects_depth++;
    var _acts = _e.actions;
    for (var a = 0; a < array_length(_acts); a++) {
        effects_apply_action(_acts[a], _cibles, _ctx, _owner, _label);
    }
    global.effects_depth--;

    var _fb = _e[$ "feedback"];
    if (is_struct(_fb) && variable_struct_exists(_fb, "popup")) {
        var _txt = is_struct(_fb.popup) ? (_fb.popup[$ global.langue] ?? "") : string(_fb.popup);
        if (_txt != "") combat_statut_popup(_owner, _txt);
    }
    return true;
}

function effects_log(_label, _msg) {
    if (combat_debug_active()) combat_debug_log("  Effet « " + string(_label) + " » : " + _msg, COMBAT_DBG_CAT_TALENT);
}

// ------------------------------------------------------------
// Résolution des acteurs
// ------------------------------------------------------------

/// @description Résout un rôle unique (owner, attaquant, cible, mort, entrant) depuis le contexte.
function effects_resolve_one(_qui, _ctx, _owner) {
    switch (_qui) {
        case "owner":
        case "soi":
            return _owner;
        case "attaquant":
            if (variable_struct_exists(_ctx, "attaquant")) return _ctx.attaquant;
            if (variable_struct_exists(_ctx, "killer")) return _ctx.killer;
            if (variable_struct_exists(_ctx, "acteur")) return _ctx.acteur;
            return noone;
        case "cible":
            if (variable_struct_exists(_ctx, "cible")) return _ctx.cible;
            if (variable_struct_exists(_ctx, "cibles") && is_array(_ctx.cibles) && array_length(_ctx.cibles) > 0) return _ctx.cibles[0];
            return noone;
        case "mort":
            return _ctx[$ "dead"] ?? noone;
        case "entrant":
            return _ctx[$ "creature_in"] ?? noone;
    }
    return noone;
}

function effects_resolve_cibles(_mode, _ctx, _owner) {
    var _out = [];
    var _team = get_actor_team(_owner);
    switch (_mode) {
        case "owner": case "soi": case "attaquant": case "cible": case "mort": case "entrant": {
            var _a = effects_resolve_one(_mode, _ctx, _owner);
            if (instance_exists(_a)) array_push(_out, _a);
            return _out;
        }
        case "cibles_du_move":
            if (variable_struct_exists(_ctx, "cibles") && is_array(_ctx.cibles)) {
                for (var i = 0; i < array_length(_ctx.cibles); i++) {
                    if (instance_exists(_ctx.cibles[i])) array_push(_out, _ctx.cibles[i]);
                }
            } else if (variable_struct_exists(_ctx, "cible") && instance_exists(_ctx.cible)) {
                array_push(_out, _ctx.cible);
            }
            return _out;
        case "dresseur_allie":
        case "dresseur_ennemi": {
            if (!instance_exists(obj_combat)) return _out;
            var _camp = (_mode == "dresseur_allie") ? _team : ((_team == "joueur") ? "ennemi" : "joueur");
            var _d = (_camp == "joueur") ? obj_combat.dresseur_joueur : obj_combat.dresseur_ennemie;
            if (instance_exists(_d)) array_push(_out, _d);
            return _out;
        }
    }
    if (!instance_exists(obj_combat)) return _out;
    var _all = get_tous_acteurs();
    for (var j = 0; j < array_length(_all); j++) {
        var _act = _all[j].acteur;
        if (!combat_acteur_est_vivant(_act)) continue;
        var _meme = (_all[j].equipe == _team);
        switch (_mode) {
            case "allies":            if (_meme) array_push(_out, _act); break;
            case "allies_sauf_owner": if (_meme && _act != _owner) array_push(_out, _act); break;
            case "ennemis":           if (!_meme) array_push(_out, _act); break;
            case "tous":              array_push(_out, _act); break;
        }
    }
    return _out;
}

/// @description Zone d'un acteur vue de son camp : "avant" | "milieu" | "arriere" | "adverse".
function effects_zone_acteur(_acteur) {
    if (!instance_exists(_acteur) || !variable_instance_exists(_acteur, "case_")) return "";
    var _c = _acteur.case_;
    if (get_actor_team(_acteur) == "ennemi") {
        if (_c == 3) return "avant";
        if (_c == 4) return "milieu";
        if (_c == 5) return "arriere";
        return "adverse";
    }
    if (_c == 2) return "avant";
    if (_c == 1) return "milieu";
    if (_c == 0) return "arriere";
    return "adverse";
}

// ------------------------------------------------------------
// Conditions
// ------------------------------------------------------------

function effects_condition_ok(_c, _ctx, _owner, _hook) {
    var _ok = __effects_condition_eval(_c, _ctx, _owner, _hook);
    if (_c[$ "non"] == true) _ok = !_ok;
    return _ok;
}

function __effects_condition_eval(_c, _ctx, _owner, _hook) {
    var _qui = effects_resolve_one(_c[$ "qui"] ?? "owner", _ctx, _owner);
    var _move = _ctx[$ "move"];
    switch (_c[$ "type"]) {
        case "chance":
            return random(100) < (_c[$ "pct"] ?? 100);
        case "hp_sous":
            if (!instance_exists(_qui) || _qui.hp_max <= 0) return false;
            return (_qui.hp / _qui.hp_max) * 100 < (_c[$ "pct"] ?? 50);
        case "hp_dessus":
            if (!instance_exists(_qui) || _qui.hp_max <= 0) return false;
            return (_qui.hp / _qui.hp_max) * 100 >= (_c[$ "pct"] ?? 50);
        case "a_statut":
            return instance_exists(_qui) && combat_statut_stacks(_qui, _c[$ "statut"] ?? "") > 0;
        case "dans_zone":
            return effects_zone_acteur(_qui) == (_c[$ "zone"] ?? "");
        case "dans_terrain":
            return instance_exists(_qui) && combat_acteur_dans_terrain_id(_qui, _c[$ "terrain"] ?? "");
        case "est_type":
            if (!instance_exists(_qui) || !variable_instance_exists(_qui, "types")) return false;
            return array_contains(_qui.types, data_type_from_string(_c[$ "type_creature"] ?? ""));
        case "move_type":
            return instance_exists(_move) && _move.type == data_type_from_string(_c[$ "type_move"] ?? "");
        case "move_categorie":
            return instance_exists(_move) && _move.categorie == data_categorie_from_string(_c[$ "categorie"] ?? "");
        case "move_id":
            return instance_exists(_move) && variable_instance_exists(_move, "move_id") && _move.move_id == (_c[$ "move"] ?? "");
        case "priorite_min":
            return instance_exists(_move) && _move.priorite >= (_c[$ "valeur"] ?? 0);
        case "priorite_max":
            return instance_exists(_move) && _move.priorite <= (_c[$ "valeur"] ?? 0);
        case "mecanique_active":
            return combat_test_mecanique_active(_c[$ "mecanique"] ?? "");
        case "tour_min":
            return global.effects_tour >= (_c[$ "valeur"] ?? 1);
        case "boost_min":
            if (!instance_exists(_qui)) return false;
            var _bv = "boost_" + string(_c[$ "stat"] ?? "");
            return variable_instance_exists(_qui, _bv) && variable_instance_get(_qui, _bv) >= (_c[$ "valeur"] ?? 1);
        case "meme_camp":
            return instance_exists(_qui) && get_actor_team(_qui) == get_actor_team(_owner);
    }
    show_debug_message("[EFFETS] Condition inconnue : " + string(_c[$ "type"]));
    return false;
}

// ------------------------------------------------------------
// Actions
// ------------------------------------------------------------

function effects_apply_action(_a, _cibles, _ctx, _owner, _label) {
    var _type = _a[$ "type"];
    switch (_type) {
        // Actions sur le contexte (valeur en cours de calcul), indépendantes des cibles
        case "multiplicateur_degats":
        case "reduction_degats":
            if (variable_struct_exists(_ctx, "damage")) {
                var _av = _ctx.damage;
                _ctx.damage = floor(_ctx.damage * (_a[$ "valeur"] ?? 1));
                effects_log(_label, "dégâts " + string(_av) + " → " + string(_ctx.damage));
            }
            return;
        case "multiplicateur_stat":
            if (variable_struct_exists(_ctx, "stat_name") && _ctx.stat_name == (_a[$ "stat"] ?? "")
            && variable_struct_exists(_ctx, "value")) {
                _ctx.value *= (_a[$ "valeur"] ?? 1);
            }
            return;
        case "popup":
            combat_statut_popup(_owner, is_struct(_a[$ "texte"]) ? (_a.texte[$ global.langue] ?? "") : string(_a[$ "texte"] ?? ""));
            return;
        case "poser_terrain": {
            var _tid = _a[$ "terrain"] ?? "";
            if (_tid == "" || combat_terrain_existe(_tid)) return;
            var _sl = variable_instance_exists(_owner, "slot_visual") ? _owner.slot_visual : _owner.slot;
            combat_terrain_placer_direct(_tid, _owner.case_, _sl, _a[$ "w"] ?? 2, _a[$ "h"] ?? 2, _a[$ "tours"] ?? 3, _owner);
            return;
        }
    }

    for (var i = 0; i < array_length(_cibles); i++) {
        var _t = _cibles[i];
        if (!instance_exists(_t)) continue;
        switch (_type) {
            case "boost_stat":
                apply_combat_boost(_t, "boost_" + string(_a[$ "stat"] ?? "attaque"), _a[$ "valeur"] ?? 1, _owner, _label);
                break;
            case "appliquer_statut":
                combat_statut_apply(_t, _a[$ "statut"] ?? "", _a[$ "tours"] ?? 2, _owner, _label);
                break;
            case "retirer_statut":
                combat_statut_remove(_t, _a[$ "statut"] ?? "");
                break;
            case "soin_pct": {
                if (_t.hp <= 0) break;
                var _soin = ceil(_t.hp_max * (_a[$ "pct"] ?? 10) / 100);
                _t.hp = min(_t.hp_max, _t.hp + _soin);
                effects_log(_label, "soin +" + string(_soin) + " PV");
                break;
            }
            case "degats_pct_pv": {
                if (_t.hp <= 0) break;
                var _dg = ceil(_t.hp_max * (_a[$ "pct"] ?? 10) / 100);
                _t.hp = max(0, _t.hp - _dg);
                combat_acteur_apply_damage_vfx(_t, _dg);
                effects_log(_label, "dégâts directs " + string(_dg) + " PV");
                if (_t.hp <= 0) notify_death_hooks(_t, _owner, _ctx[$ "action"]);
                break;
            }
            default:
                show_debug_message("[EFFETS] Action inconnue : " + string(_type));
                return;
        }
    }
}

// ------------------------------------------------------------
// Validation (data_validate)
// ------------------------------------------------------------

/// @returns {array<string>} problèmes détectés (vide = OK)
function effects_validate_entry(_e) {
    var _pb = [];
    var _reg = global.data_effects_registry;
    if (talent_hook_from_string(_e[$ "hook"] ?? "") == -1) {
        array_push(_pb, "hook inconnu « " + string(_e[$ "hook"]) + " »");
    }
    var _cib = _e[$ "cibles"] ?? "owner";
    if (is_struct(_reg[$ "cibles"]) && !variable_struct_exists(_reg.cibles, _cib)) {
        array_push(_pb, "cibles inconnues « " + string(_cib) + " »");
    }
    __effects_validate_list(_pb, _e[$ "conditions"] ?? [], _reg[$ "conditions"], "condition");
    __effects_validate_list(_pb, _e.actions, _reg[$ "actions"], "action");
    if (array_length(_e.actions) == 0) array_push(_pb, "aucune action");
    return _pb;
}

function __effects_validate_list(_pb, _list, _cat, _label) {
    if (!is_array(_list) || !is_struct(_cat)) return;
    for (var i = 0; i < array_length(_list); i++) {
        var _it = _list[i];
        var _t = _it[$ "type"];
        if (!variable_struct_exists(_cat, _t)) {
            array_push(_pb, _label + " inconnue « " + string(_t) + " »");
            continue;
        }
        var _params = _cat[$ _t][$ "params"];
        if (!is_struct(_params)) continue;
        var _names = variable_struct_get_names(_params);
        for (var k = 0; k < array_length(_names); k++) {
            var _p = _params[$ _names[k]];
            if ((_p[$ "requis"] ?? false) && !variable_struct_exists(_it, _names[k])) {
                array_push(_pb, _label + " « " + _t + " » : paramètre manquant « " + _names[k] + " »");
            }
            if (variable_struct_exists(_it, _names[k])) {
                var _ref = _p[$ "ref"];
                var _v = _it[$ _names[k]];
                var _db = undefined;
                if (_ref == "status.json") _db = global.data_status;
                else if (_ref == "terrain.json") _db = global.data_terrain;
                else if (_ref == "moves.json") _db = global.data_moves;
                if (is_struct(_db) && is_string(_v) && !variable_struct_exists(_db, _v)) {
                    array_push(_pb, _label + " « " + _t + " » : « " + _v + " » absent de " + _ref);
                }
            }
        }
    }
}
