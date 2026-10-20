// Résolution des actions. Formule des dégâts : docs/16-formule.md
// Dernier coup reçu (panneau d'analyse) : docs/17-analyse.md
// Effets avant le coup, immunité, contre, forçage : docs/14-effets.md
/// @function get_type_multiplier(_att, _def)
function get_type_multiplier(_att, _def) {
    if (_att == TYPE.NOTHING || _def == TYPE.NOTHING) return 1.0;

    data_init();
    if (variable_global_exists("data_types") && is_struct(global.data_types)
        && variable_struct_exists(global.data_types, "matrix")) {
        var _matrix = global.data_types.matrix;
        if (real(_att) < array_length(_matrix)) {
            var _row = _matrix[real(_att)];
            if (is_array(_row) && real(_def) < array_length(_row)) {
                return _row[real(_def)];
            }
        }
    }

    static matrix = [
        // ENFER, ZODIAQUE, CELESTE, TENEBRES, HEROIQUE, CHAOS, OCEAN, MAUDIT, ARCANE, SYLVESTRE, TELLURIQUE, BRASIER
        [1, 1, 0.5, 2, 0.5, 1, 0.5, 2, 1, 0.5, 0.5, 2],    // ENFER
        [1, 1, 0.5, 1, 0.5, 2, 1, 2, 2, 1, 1, 1],          // ZODIAQUE
        [2, 2, 0, 2, 0.5, 0.5, 1, 2, 1, 0.5, 1, 1],        // CELESTE
        [0.5, 1, 1, 1, 2, 0.5, 0.5, 2, 1, 2, 1, 0.5],      // TENEBRES
        [2, 2, 2, 1, 0.5, 1, 0.5, 2, 1, 0, 0.5, 0.5],      // HEROIQUE
        [0.5, 0.5, 2, 2, 1, 1, 1, 2, 2, 1, 1, 1],          // CHAOS
        [1, 1, 1, 1, 2, 1, 1, 2, 0.5, 0.5, 2, 2],          // OCEAN
        [0, 2, 2, 2, 2, 2, 2, 1, 2, 2, 2, 2],              // MAUDIT
        [1, 0.5, 1, 0.5, 1, 0.5, 2, 2, 1, 1, 2, 2],        // ARCANE
        [2, 1, 0, 0.5, 2, 0.5, 2, 2, 1, 1, 0.5, 0.5],      // SYLVESTRE
        [1, 1, 1, 1, 2, 0.5, 2, 2, 0.5, 0.5, 1, 2],        // TELLURIQUE
        [0.5, 1, 1, 2, 2, 1, 0.5, 2, 0.5, 2, 1, 0.5]       // BRASIER
    ];
    
    if (real(_att) >= array_length(matrix)) return 1.0;
    var row = matrix[real(_att)];
    if (real(_def) >= array_length(row)) return 1.0;
    
    return row[real(_def)];
}

/// @description Types défensifs d'une cible (dual-type supporté).
function combat_get_defender_types(_cible) {
    if (variable_instance_exists(_cible, "types") && is_array(_cible.types) && array_length(_cible.types) > 0)
        return _cible.types;
    if (variable_instance_exists(_cible, "type"))
        return [_cible.type];
    return [TYPE.NOTHING];
}

/// @description Multiplicateur d'affinité contre une cible (produit des types défensifs).
function get_type_multiplier_vs_defender(_att, _defender) {
    var _types = combat_get_defender_types(_defender);
    var _mult = 1.0;
    for (var i = 0; i < array_length(_types); i++)
        _mult *= get_type_multiplier(_att, _types[i]);
    return combat_terrain_affinite(_att, _defender, _mult);
}

/// @function get_zone_boost(_acteur, _case)
function get_zone_boost(_acteur, _case) {    
    var boosts = { atk: 1.0, def: 1.0, atk_spe: 1.0, def_spe: 1.0 };
    
    var equipe = "joueur";
    if (instance_exists(obj_combat)) {
        if (array_contains(obj_combat.equipe_ennemi.creatures, _acteur) || _acteur == obj_combat.dresseur_ennemie) {
            equipe = "ennemi";
        }
    }

    if (equipe == "joueur") {
        if (_case == 0) { boosts.atk_spe = 1.2; boosts.def = 1.2; }      // G_soi
        else if (_case == 2) { boosts.atk = 1.2; boosts.def_spe = 1.2; } // D_soi
        else if (_case == 3) { boosts.atk = 0.8; boosts.def_spe = 0.8; } // D_ennemi
        else if (_case == 5) { boosts.atk_spe = 0.8; boosts.def = 0.8; } // G_ennemi
    } else {
        if (_case == 5) { boosts.atk_spe = 1.2; boosts.def = 1.2; }      // G_soi
        else if (_case == 3) { boosts.atk = 1.2; boosts.def_spe = 1.2; } // D_soi
        else if (_case == 2) { boosts.atk = 0.8; boosts.def_spe = 0.8; } // D_joueur
        else if (_case == 0) { boosts.atk_spe = 0.8; boosts.def = 0.8; } // G_joueur
    }
    
    return boosts;
}

/// @function get_final_stat_detail(_acteur, _stat_base_name)
/// @returns {struct} { final, base, lines[] }
function get_final_stat_detail(_acteur, _stat_base_name) {
    var _lines = [];
    var _query_stat = combat_terrain_swap_stat_query(_acteur, _stat_base_name);
    if (!variable_instance_exists(_acteur, _query_stat)) {
        return { final: 1.0, base: 1.0, lines: _lines };
    }

    var val = variable_instance_get(_acteur, _query_stat);
    var _base = val;
    if (_query_stat != _stat_base_name) {
        array_push(_lines, "Terrain : " + _stat_base_name + " ← " + _query_stat + " = " + string(val));
    } else {
        array_push(_lines, "Valeur de base " + _stat_base_name + " = " + string(val));
    }

    var boost_var_name = "boost_" + _query_stat;
    if (variable_instance_exists(_acteur, boost_var_name)) {
        var b = variable_instance_get(_acteur, boost_var_name);
        if (b != 0) {
            var _mult = (1.0 + b * 0.1);
            val *= _mult;
            array_push(_lines, "Palier boost (cumulable) " + string(b) + " → ×" + string(_mult) + " = " + string(val));
        }
    }

    if (instance_exists(_acteur.talent) && variable_instance_exists(_acteur.talent, "modificatrice_stat")) {
        var _av_t = val;
        val = _acteur.talent.modificatrice_stat(_stat_base_name, val);
        if (val != _av_t) {
            array_push(_lines, "Talent modificatrice_stat : " + string(_av_t) + " → " + string(val));
        }
    }

    var _av_st = val;
    val = combat_statut_modify_stat(_acteur, _stat_base_name, val);
    if (val != _av_st) {
        array_push(_lines, "Statuts : " + string(_av_st) + " → " + string(val));
    }

    var _ctx_stat = {
        acteur: _acteur,
        stat_name: _stat_base_name,
        value: val
    };
    emit_combat_hook(COMBAT_HOOK.ON_STAT_QUERY, _acteur, _ctx_stat);
    if (val != _ctx_stat.value) {
        array_push(_lines, "Hooks ON_STAT_QUERY : " + string(val) + " → " + string(_ctx_stat.value));
        val = _ctx_stat.value;
    }

    var _av_zone = val;
    val = combat_terrain_modifie_stat(_acteur, _stat_base_name, val);
    if (val != _av_zone) {
        array_push(_lines, "Terrain : " + string(_av_zone) + " → " + string(val));
    }

    _ctx_stat.value = val;
    emit_combat_hook(COMBAT_HOOK.IN_TERRAIN, _acteur, _ctx_stat);
    if (val != _ctx_stat.value) {
        array_push(_lines, "Hooks IN_TERRAIN (boost situationnel) : " + string(val) + " → " + string(_ctx_stat.value));
        val = _ctx_stat.value;
    }

    _ctx_stat.value = val;
    emit_combat_hook(COMBAT_HOOK.HAS_STATUT, _acteur, _ctx_stat);
    if (val != _ctx_stat.value) {
        array_push(_lines, "Hooks HAS_STATUT : " + string(val) + " → " + string(_ctx_stat.value));
        val = _ctx_stat.value;
    }

    return { final: val, base: _base, lines: _lines };
}

/// @function get_final_stat(_acteur, _stat_base_name)
function get_final_stat(_acteur, _stat_base_name) {
    return get_final_stat_detail(_acteur, _stat_base_name).final;
}

/// @description Stats de créature que la formule peut brancher. Voir docs/16-formule.md.
function formule_stat_connue(_id) {
    return _id == "hp" || _id == "attaque" || _id == "defense"
        || _id == "attaque_spe" || _id == "defense_spe" || _id == "vitesse";
}

/// @description Bonus de case qui correspond à la stat choisie. PV et vitesse n'ont pas de zone.
function formule_zone_pour(_boosts, _stat) {
    if (!is_struct(_boosts)) return 1;
    if (_stat == "attaque") return _boosts.atk;
    if (_stat == "defense") return _boosts.def;
    if (_stat == "attaque_spe") return _boosts.atk_spe;
    if (_stat == "defense_spe") return _boosts.def_spe;
    return 1;
}

/// @description Expression par défaut. Même texte que regles.json → formule.expr. Voir docs/16-formule.md.
function formule_expr_defaut(_categorie) {
    if (_categorie == TYPE_MOOV.PHYSIQUE) {
        return "(lanceur.attaque * puissance * lanceur.zone.attaque * affinite) / (diviseur * receveur.defense * receveur.zone.defense)";
    }
    return "(lanceur.attaque_spe * puissance * lanceur.zone.attaque_spe * affinite) / (diviseur * receveur.defense_spe * receveur.zone.defense_spe)";
}

function formule_expr_pour(_categorie) {
    var _phys = (_categorie == TYPE_MOOV.PHYSIQUE);
    var _cle = _phys ? "PHYSIQUE" : "SPECIAL";
    var _def = formule_expr_defaut(_categorie);
    var _e = regle_get("formule.expr." + _cle, _def);
    if (!is_string(_e)) return _def;
    var _compact = string_replace_all(string_replace_all(_e, " ", ""), "\t", "");
    _compact = string_replace_all(string_replace_all(_compact, "\n", ""), "\r", "");
    if (string_length(_compact) == 0) return _def;
    return _e;
}

/// @description Noms connus, les plus longs d'abord (attaque_spe avant attaque).
function formule_noms() {
    return [
        "lanceur.zone.attaque_spe", "lanceur.zone.defense_spe",
        "receveur.zone.attaque_spe", "receveur.zone.defense_spe",
        "lanceur.zone.attaque", "lanceur.zone.defense",
        "receveur.zone.attaque", "receveur.zone.defense",
        "lanceur.attaque_spe", "lanceur.defense_spe", "lanceur.vitesse", "lanceur.attaque", "lanceur.defense", "lanceur.hp",
        "receveur.attaque_spe", "receveur.defense_spe", "receveur.vitesse", "receveur.attaque", "receveur.defense", "receveur.hp",
        "puissance", "affinite", "diviseur"
    ];
}

function formule_contexte_degats(_lanceur, _receveur, _puissance, _affinite, _div) {
    var _ctx = {};
    var _stats = ["hp", "attaque", "defense", "attaque_spe", "defense_spe", "vitesse"];
    var _zones = ["attaque", "defense", "attaque_spe", "defense_spe"];
    var _cl = -1;
    var _cr = -1;
    if (variable_instance_exists(_lanceur, "case_")) _cl = _lanceur.case_;
    if (variable_instance_exists(_receveur, "case_")) _cr = _receveur.case_;
    var _bz_l = get_zone_boost(_lanceur, _cl);
    var _bz_r = get_zone_boost(_receveur, _cr);
    for (var i = 0; i < array_length(_stats); i++) {
        var _s = _stats[i];
        _ctx[$ "lanceur." + _s] = get_final_stat(_lanceur, _s);
        _ctx[$ "receveur." + _s] = get_final_stat(_receveur, _s);
    }
    for (var z = 0; z < array_length(_zones); z++) {
        var _z = _zones[z];
        _ctx[$ "lanceur.zone." + _z] = formule_zone_pour(_bz_l, _z);
        _ctx[$ "receveur.zone." + _z] = formule_zone_pour(_bz_r, _z);
    }
    _ctx[$ "puissance"] = _puissance;
    _ctx[$ "affinite"] = _affinite;
    _ctx[$ "diviseur"] = _div;
    return _ctx;
}

function formule_char(_st) {
    if (_st.i < 1 || _st.i > _st.n) return "";
    return string_char_at(_st.src, _st.i);
}

function formule_skip(_st) {
    while (_st.i <= _st.n) {
        var _c = string_char_at(_st.src, _st.i);
        if (_c != " " && _c != "\t" && _c != "\n" && _c != "\r") break;
        _st.i += 1;
    }
}

function formule_est_chiffre(_c) {
    return _c >= "0" && _c <= "9";
}

function formule_est_lettre(_c) {
    if (_c >= "a" && _c <= "z") return true;
    if (_c >= "A" && _c <= "Z") return true;
    return _c == "_";
}

function formule_est_nom(_c) {
    if (_c == "") return false;
    return formule_est_lettre(_c) || formule_est_chiffre(_c) || _c == "_" || _c == ".";
}

function formule_lire_nombre(_st) {
    var _s = "";
    var _dot = false;
    while (_st.i <= _st.n) {
        var _c = string_char_at(_st.src, _st.i);
        if (formule_est_chiffre(_c)) {
            _s += _c;
            _st.i += 1;
        } else if (_c == "." && !_dot) {
            _dot = true;
            _s += _c;
            _st.i += 1;
        } else break;
    }
    if (_s == "" || _s == ".") {
        _st.err = "nombre invalide";
        return 0;
    }
    return real(_s);
}

function formule_lire_nom(_st, _ctx) {
    var _s = "";
    while (_st.i <= _st.n) {
        var _c = string_char_at(_st.src, _st.i);
        if (!formule_est_nom(_c)) break;
        _s += _c;
        _st.i += 1;
    }
    if (string_pos("..", _s) > 0 || string_char_at(_s, string_length(_s)) == ".") {
        _st.err = "nom invalide";
        return 0;
    }
    if (!is_struct(_ctx) || !variable_struct_exists(_ctx, _s)) {
        _st.err = "inconnu : " + _s;
        return 0;
    }
    return _ctx[$ _s];
}

function formule_parse_somme(_st, _ctx) {
    var _v = formule_parse_produit(_st, _ctx);
    if (_st.err != "") return 0;
    while (true) {
        formule_skip(_st);
        var _c = formule_char(_st);
        if (_c != "+" && _c != "-") break;
        _st.i += 1;
        var _d = formule_parse_produit(_st, _ctx);
        if (_st.err != "") return 0;
        if (_c == "+") _v += _d;
        else _v -= _d;
    }
    return _v;
}

function formule_parse_produit(_st, _ctx) {
    var _v = formule_parse_unaire(_st, _ctx);
    if (_st.err != "") return 0;
    while (true) {
        formule_skip(_st);
        var _c = formule_char(_st);
        if (_c != "*" && _c != "/") break;
        _st.i += 1;
        var _d = formule_parse_unaire(_st, _ctx);
        if (_st.err != "") return 0;
        if (_c == "*") _v *= _d;
        else if (_d == 0) {
            _st.err = "division par zéro";
            return 0;
        } else _v /= _d;
    }
    return _v;
}

function formule_parse_unaire(_st, _ctx) {
    formule_skip(_st);
    var _c = formule_char(_st);
    if (_c == "-") {
        _st.i += 1;
        return -formule_parse_unaire(_st, _ctx);
    }
    if (_c == "+") {
        _st.i += 1;
        return formule_parse_unaire(_st, _ctx);
    }
    return formule_parse_primaire(_st, _ctx);
}

function formule_parse_primaire(_st, _ctx) {
    formule_skip(_st);
    var _c = formule_char(_st);
    if (_c == "") {
        _st.err = "formule incomplète";
        return 0;
    }
    if (_c == "(") {
        _st.i += 1;
        var _v = formule_parse_somme(_st, _ctx);
        formule_skip(_st);
        if (formule_char(_st) != ")") {
            _st.err = "parenthèse manquante";
            return 0;
        }
        _st.i += 1;
        return _v;
    }
    if (formule_est_chiffre(_c) || _c == ".") return formule_lire_nombre(_st);
    if (formule_est_lettre(_c)) return formule_lire_nom(_st, _ctx);
    _st.err = "caractère inattendu";
    return 0;
}

/// @description Calcule une formule. { ok, value, err }. Pas de code arbitraire : + - * / et parenthèses.
function formule_eval(_expr, _ctx) {
    var _src = string(_expr);
    var _st = { src: _src, i: 1, n: string_length(_src), err: "" };
    if (_st.n <= 0) return { ok: false, value: 0, err: "formule vide" };
    var _v = formule_parse_somme(_st, _ctx);
    formule_skip(_st);
    if (_st.err != "") return { ok: false, value: 0, err: _st.err };
    if (_st.i <= _st.n) return { ok: false, value: 0, err: "reste illisible" };
    return { ok: true, value: _v, err: "" };
}

function formule_nom_present(_expr, _nom) {
    var _p = 1;
    var _n = string_length(_nom);
    var _e = string_length(_expr);
    while (_p <= _e) {
        var _reste = string_copy(_expr, _p, _e);
        var _at = string_pos(_nom, _reste);
        if (_at <= 0) return false;
        var _abs = _p + _at - 1;
        var _avant = (_abs > 1) ? string_char_at(_expr, _abs - 1) : "";
        var _apres_i = _abs + _n;
        var _apres = (_apres_i <= _e) ? string_char_at(_expr, _apres_i) : "";
        if (!formule_est_nom(_avant) && !formule_est_nom(_apres)) return true;
        _p = _abs + 1;
    }
    return false;
}

function formule_test_vecteur() {
    var _ctx = {};
    _ctx[$ "lanceur.attaque"] = 50;
    _ctx[$ "lanceur.zone.attaque"] = 1;
    _ctx[$ "receveur.defense"] = 50;
    _ctx[$ "receveur.zone.defense"] = 1;
    _ctx[$ "puissance"] = 40;
    _ctx[$ "affinite"] = 1;
    _ctx[$ "diviseur"] = 3;
    var _ev = formule_eval(formule_expr_defaut(TYPE_MOOV.PHYSIQUE), _ctx);
    if (!_ev.ok) return false;
    if (abs(_ev.value - (2000 / 150)) > 0.0001) return false;
    var _bad = formule_eval("lanceur.foo", _ctx);
    if (_bad.ok) return false;
    var _z = formule_eval("1/0", _ctx);
    return !_z.ok;
}

function get_actor_team(_acteur) {
    if (!instance_exists(obj_combat) || !instance_exists(_acteur)) return "";
    for (var i = 0; i < array_length(obj_combat.equipe_joueur.creatures); i++) {
        if (obj_combat.equipe_joueur.creatures[i] == _acteur) return "joueur";
    }
    if (obj_combat.dresseur_joueur == _acteur) return "joueur";
    for (var j = 0; j < array_length(obj_combat.equipe_ennemi.creatures); j++) {
        if (obj_combat.equipe_ennemi.creatures[j] == _acteur) return "ennemi";
    }
    if (obj_combat.dresseur_ennemie == _acteur) return "ennemi";
    return "";
}

function is_actor_present(_acteur) {
    if (!instance_exists(_acteur) || _acteur.hp <= 0) return false;
    var _all = get_tous_acteurs();
    for (var i = 0; i < array_length(_all); i++) {
        if (_all[i].acteur == _acteur) return true;
    }
    return false;
}

function _hook_method_name(_hook) {
    switch (_hook) {
        case COMBAT_HOOK.ON_TURN_START: return "on_turn_start";
        case COMBAT_HOOK.BEFORE_ATTACK: return "before_attack";
        case COMBAT_HOOK.ON_DAMAGE_TAKEN: return "on_damage_taken";
        case COMBAT_HOOK.ON_SWITCH: return "on_switch";
        case COMBAT_HOOK.ON_DEATH: return "on_death";
        case COMBAT_HOOK.ON_DEATH_FRIEND: return "on_death_friend";
        case COMBAT_HOOK.ON_DEATH_FRIEND_AND_PRESENT: return "on_death_friend_and_present";
        case COMBAT_HOOK.ON_STAT_QUERY: return "on_stat_query";
        case COMBAT_HOOK.HAS_STATUT: return "has_statut";
        case COMBAT_HOOK.IN_TERRAIN: return "in_terrain";
        case COMBAT_HOOK.ENTER_TERRAIN: return "enter_terrain";
        case COMBAT_HOOK.LEAVE_TERRAIN: return "leave_terrain";
        case COMBAT_HOOK.ON_TURN_END: return "on_turn_end";
        case COMBAT_HOOK.AFTER_ATTACK: return "after_attack";
        case COMBAT_HOOK.ON_HIT_DEALT: return "on_hit_dealt";
        case COMBAT_HOOK.ON_KO_DEALT: return "on_ko_dealt";
        case COMBAT_HOOK.ON_DAMAGE_DEALT: return "on_damage_dealt";
        case COMBAT_HOOK.ON_BOOST: return "on_boost";
        case COMBAT_HOOK.ON_MOVE: return "on_move";
    }
    return "";
}

function run_talent_hook_on_actor(_acteur, _hook, _ctx) {
    if (!instance_exists(_acteur) || !variable_instance_exists(_acteur, "talent")) return;

    var _talent = _acteur.talent;
    if (!instance_exists(_talent) && !is_struct(_talent)) return;
    var _is_talent_struct = is_struct(_talent);

    // Mode 1 : map de handlers talent.hook_handlers[hook]
    if ((_is_talent_struct && variable_struct_exists(_talent, "hook_handlers")) || (!_is_talent_struct && variable_instance_exists(_talent, "hook_handlers"))) {
        var _handlers = _talent.hook_handlers;
        if (is_struct(_handlers)) {
            var _key = "h" + string(_hook);
            if (variable_struct_exists(_handlers, _key)) {
                var _fn = _handlers[$ _key];
                if (is_method(_fn)) {
                    _fn(_acteur, _ctx);
                }
            }
        }
    }

    // Mode 2 : convention de nom de méthode sur le talent
    var _method = _hook_method_name(_hook);
    var _has_method = (_method != "") && ((_is_talent_struct && variable_struct_exists(_talent, _method)) || (!_is_talent_struct && variable_instance_exists(_talent, _method)));
    if (_has_method) {
        var _m = _talent[$ _method];
        if (is_method(_m)) {
            _m(_acteur, _ctx);
        }
    }

    // Mode 3 : handler générique talent.on_hook(hook, actor, ctx)
    if ((_is_talent_struct && variable_struct_exists(_talent, "on_hook")) || (!_is_talent_struct && variable_instance_exists(_talent, "on_hook"))) {
        var _generic = _talent.on_hook;
        if (is_method(_generic)) {
            _generic(_hook, _acteur, _ctx);
        }
    }
}

function emit_combat_hook(_hook, _source, _ctx) {
    if (!instance_exists(obj_combat)) return;

    if (combat_debug_active()) combat_debug_log_hook(_hook, _source, _ctx);

    // Source écoute toujours son propre hook
    if (instance_exists(_source)) {
        run_talent_hook_on_actor(_source, _hook, _ctx);
    }

    // Certains hooks restent locaux (évite les déclenchements en boucle).
    var _broadcast = (_hook == COMBAT_HOOK.ON_SWITCH || _hook == COMBAT_HOOK.ON_DEATH_FRIEND || _hook == COMBAT_HOOK.ON_DEATH_FRIEND_AND_PRESENT);
    if (!_broadcast) return;

    // Hooks broadcast : tous les autres présents peuvent réagir.
    var _all = get_tous_acteurs();
    for (var i = 0; i < array_length(_all); i++) {
        var _acteur = _all[i].acteur;
        if (!instance_exists(_acteur) || _acteur == _source) continue;
        run_talent_hook_on_actor(_acteur, _hook, _ctx);
    }
}

function notify_death_hooks(_dead, _killer, _source_action) {
    if (!instance_exists(_dead)) return;

    var _ctx_self = {
        dead: _dead,
        killer: _killer,
        action: _source_action
    };
    emit_combat_hook(COMBAT_HOOK.ON_DEATH, _dead, _ctx_self);
    combat_trigger_on_acteur_retire(_dead);

    var _dead_team = get_actor_team(_dead);
    if (_dead_team == "") return;

    var _all = get_tous_acteurs();
    for (var i = 0; i < array_length(_all); i++) {
        var _ally = _all[i].acteur;
        if (!instance_exists(_ally) || _ally == _dead) continue;
        if (get_actor_team(_ally) != _dead_team) continue;

        var _ctx_friend = {
            dead: _dead,
            ally: _ally,
            killer: _killer,
            action: _source_action
        };
        run_talent_hook_on_actor(_ally, COMBAT_HOOK.ON_DEATH_FRIEND, _ctx_friend);

        if (is_actor_present(_ally)) {
            run_talent_hook_on_actor(_ally, COMBAT_HOOK.ON_DEATH_FRIEND_AND_PRESENT, _ctx_friend);
        }
    }
}

function queue_talent_action(_source, _target, _sprite_ref, _text, _pause_frames) {
    var _ctrl = instance_find(obj_turnBasedController, 0);
    if (_ctrl == noone) return;

    var _spr = resolve_talent_fx_sprite(_sprite_ref);
    if (_spr < 0) return;

    var _fx_duration = get_talent_fx_duration(_spr);
    var _pause = (_pause_frames > 0) ? max(_pause_frames, _fx_duration) : _fx_duration;

    array_push(_ctrl.talent_actions_queue, {
        source: _source,
        target: _target,
        sprite_index: _spr,
        text: _text,
        pause_frames: _pause,
        fx_timer: _fx_duration
    });
}

/// @description Palier de stat (±6). ON_BOOST part avant l'écriture : le talent du receveur peut changer ctx.delta (voir docs/14-effets.md).
function apply_combat_boost(_target, _boost_var, _delta, _source, _reason_text) {
    if (!instance_exists(_target) || _delta == 0) return 0;
    if (!variable_instance_exists(_target, _boost_var)) return 0;

    var _stat = string(_boost_var);
    if (string_length(_stat) > 6 && string_copy(_stat, 1, 6) == "boost_") {
        _stat = string_delete(_stat, 1, 6);
    }
    var _ctx_boost = {
        acteur: _target,
        receveur: _target,
        source: _source,
        stat: _stat,
        delta: _delta,
        raison: _reason_text
    };
    emit_combat_hook(COMBAT_HOOK.ON_BOOST, _target, _ctx_boost);
    _delta = _ctx_boost.delta;
    if (!is_real(_delta)) return 0;
    _delta = round(_delta);
    if (_delta == 0) return 0;

    var _old = variable_instance_get(_target, _boost_var);
    var _next = clamp(_old + _delta, -6, 6);
    variable_instance_set(_target, _boost_var, _next);

    var _applied = _next - _old;
    if (_applied == 0) return 0;

    combat_debug_log_boost(_target, _boost_var, _applied, _reason_text);

    var _spr = (_applied > 0) ? combat_acteur_boost_sprite(_target) : spr_test_debuff;
    var _label = (_applied > 0) ? "Boost" : "Malus";
    var _nom = obj_combat.langue_get(_target.name);
    var _msg = _nom + " : " + _label;
    if (is_string(_reason_text) && _reason_text != "") {
        _msg += " (" + _reason_text + ")";
    }
    queue_talent_action(_source, _target, _spr, _msg, -1);

    return _applied;
}

/// @description Priorité + vitesse finale sur une action (mutate le struct).
function combat_action_apply_priority_speed(_act) {
    if (!is_struct(_act) || !variable_struct_exists(_act, "acteur")) return;
    var _ctx_turn_start = { action: _act };
    if (instance_exists(_act.acteur)) {
        emit_combat_hook(COMBAT_HOOK.ON_TURN_START, _act.acteur, _ctx_turn_start);
    }

    var base_priority = 0;
    if (_act.type_action == "capture") {
        base_priority = regle_get("priorites_actions.capture", 4);
    } else if (_act.type_action == "switch") {
        base_priority = regle_get("priorites_actions.switch", 6);
    } else if (_act.type_action == "deplacement") {
        base_priority = regle_get("priorites_actions.deplacement", 2);
    } else if (_act.type_action == "capacite" && is_struct(_act.data)
        && variable_struct_exists(_act.data, "move")
        && variable_instance_exists(_act.data.move, "priorite")) {
        base_priority = _act.data.move.priorite + combat_trigger_get_priority_for_action(_act);
    }
    _act.priority = base_priority;
    _act.vitesse  = instance_exists(_act.acteur) ? combat_planning_vitesse_effective(_act.acteur) : 0;
}

function combat_actions_tie_equal(_a, _b) {
    if (!is_struct(_a) || !is_struct(_b)) return false;
    var _pa = variable_struct_exists(_a, "priority") ? _a.priority : 0;
    var _pb = variable_struct_exists(_b, "priority") ? _b.priority : 0;
    var _va = variable_struct_exists(_a, "vitesse") ? _a.vitesse : 0;
    var _vb = variable_struct_exists(_b, "vitesse") ? _b.vitesse : 0;
    return (_pa == _pb) && (abs(_va - _vb) < 0.001);
}

/// @description true si _a doit passer APRÈS _b dans la file (donc on swap pour mettre _b avant _a).
function combat_action_should_act_after(_a, _b) {
    if (_a.priority < _b.priority) return true;
    if (_a.priority > _b.priority) return false;
    if (_a.vitesse < _b.vitesse) return true;
    if (_a.vitesse > _b.vitesse) return false;
    var _ia = variable_struct_exists(_a, "tie_order_index") ? _a.tie_order_index : 0;
    var _ib = variable_struct_exists(_b, "tie_order_index") ? _b.tie_order_index : 0;
    return _ia > _ib;
}

function combat_sort_actions_turn_order(_actions) {
    var _n = array_length(_actions);
    for (var i = 0; i < _n - 1; i++) {
        for (var j = 0; j < _n - i - 1; j++) {
            var _a = _actions[j];
            var _b = _actions[j + 1];
            if (combat_action_should_act_after(_a, _b)) {
                _actions[j] = _b;
                _actions[j + 1] = _a;
            }
        }
    }
}

function combat_find_tie_groups(_actions) {
    var _groups = [];
    var _n = array_length(_actions);
    if (_n < 2) return _groups;
    var _start = 0;
    for (var i = 1; i < _n; i++) {
        if (!combat_actions_tie_equal(_actions[i - 1], _actions[i])) {
            var _cnt = i - _start;
            if (_cnt >= 2) array_push(_groups, { start: _start, count: _cnt });
            _start = i;
        }
    }
    var _cnt_end = _n - _start;
    if (_cnt_end >= 2) array_push(_groups, { start: _start, count: _cnt_end });
    return _groups;
}

function combat_order_compute_ranks(_actions) {
    var _n = array_length(_actions);
    var _ranks = array_create(_n, 1);
    var _rank = 1;
    for (var i = 0; i < _n; i++) {
        if (i > 0 && !combat_actions_tie_equal(_actions[i - 1], _actions[i])) {
            _rank = i + 1;
        }
        _ranks[i] = _rank;
    }
    return _ranks;
}

function combat_shuffle_array(_arr) {
    var _n = array_length(_arr);
    for (var i = _n - 1; i > 0; i--) {
        var _j = irandom(i);
        var _tmp = _arr[i];
        _arr[i] = _arr[_j];
        _arr[_j] = _tmp;
    }
    return _arr;
}

// =============================================================================
// Ordre d'exécution (statique vs dynamique, ex-aequo, empilement terrain)
// Spécification complète : docs/09-combat-ordre-dynamique.md
// =============================================================================

function combat_resolve_tie_groups_random(_actions) {
    var _groups = combat_find_tie_groups(_actions);
    for (var g = 0; g < array_length(_groups); g++) {
        combat_ordre_tie_group_shuffle(_actions, _groups[g].start, _groups[g].count);
    }
}

/// Slot terrain : 0 = créature haute, 1 = dresseur, 2 = créature basse (voir get_tous_acteurs).
function combat_acteur_terrain_slot_info(_acteur) {
    if (!instance_exists(_acteur)) return { equipe: "", slot: -1 };
    var _equipe = get_actor_team(_acteur);
    var _pos = combat_acteur_case_slot(_acteur);
    if (_equipe != "" && _pos.slot >= 0) return { equipe: _equipe, slot: _pos.slot };
    var _all = get_tous_acteurs();
    for (var i = 0; i < array_length(_all); i++) {
        if (_all[i].acteur == _acteur || _all[i].acteur.id == _acteur.id) {
            return { equipe: _all[i].equipe, slot: _all[i].slot };
        }
    }
    return { equipe: _equipe, slot: _pos.slot };
}

function combat_acteurs_empiles_meme_camp(_acteur_a, _acteur_b) {
    var _ia = combat_acteur_terrain_slot_info(_acteur_a);
    var _ib = combat_acteur_terrain_slot_info(_acteur_b);
    if (_ia.equipe == "" || _ia.equipe != _ib.equipe) return false;
    if (_ia.slot < 0 || _ib.slot < 0) return false;
    return _ia.slot != _ib.slot;
}

/// Choix manuel uniquement si au moins deux acteurs du groupe sont empilés verticalement (même camp).
function combat_ordre_group_requires_manual_choice(_actions, _start, _count) {
    if (_count < 2) return false;
    for (var i = 0; i < _count; i++) {
        for (var j = i + 1; j < _count; j++) {
            var _ai = _actions[_start + i].acteur;
            var _aj = _actions[_start + j].acteur;
            if (combat_acteurs_empiles_meme_camp(_ai, _aj)) return true;
        }
    }
    return false;
}

/// Index stable avant tirage / choix humain : camp puis slot terrain (0=haut, 1=dresseur, 2=bas).
function combat_ordre_tie_index_for_action(_act) {
    if (!is_struct(_act) || !instance_exists(_act.acteur)) return 9999;
    var _info = combat_acteur_terrain_slot_info(_act.acteur);
    var _team = 2;
    if (_info.equipe == "joueur") _team = 0;
    else if (_info.equipe == "ennemi") _team = 1;
    var _slot = (_info.slot >= 0) ? _info.slot : 9;
    return _team * 10 + _slot;
}

function combat_ordre_tie_group_shuffle(_actions, _start, _count) {
    if (_count < 2) return;
    var _slice = [];
    for (var k = 0; k < _count; k++) array_push(_slice, _actions[_start + k]);
    _slice = combat_shuffle_array(_slice);
    for (var k2 = 0; k2 < _count; k2++) {
        _actions[_start + k2] = _slice[k2];
        _actions[_start + k2].tie_resolved_by = "alea";
        _actions[_start + k2].debug_tie_random = "tirage aléatoire après planification";
    }
}

function combat_ordre_group_has_human(_actions, _start, _count) {
    for (var i = 0; i < _count; i++) {
        var _act = _actions[_start + i];
        if (!is_struct(_act) || !instance_exists(_act.acteur)) continue;
        var _camp = get_actor_team(_act.acteur);
        if (_camp != "" && combat_camp_est_humain(_camp)) return true;
    }
    return false;
}

function combat_ordre_egalite_decider_camp(_actions, _start, _count) {
    for (var i = 0; i < _count; i++) {
        var _act = _actions[_start + i];
        if (!instance_exists(_act.acteur)) continue;
        var _camp = get_actor_team(_act.acteur);
        if (_camp == "joueur" && combat_camp_est_humain("joueur")) return "joueur";
    }
    for (var j = 0; j < _count; j++) {
        var _act2 = _actions[_start + j];
        if (!instance_exists(_act2.acteur)) continue;
        var _camp2 = get_actor_team(_act2.acteur);
        if (_camp2 == "ennemi" && combat_camp_est_humain("ennemi")) return "ennemi";
    }
    return "";
}

function combat_ordre_egalite_collect_stacked(_actions, _start, _count) {
    var _out = [];
    for (var i = 0; i < _count; i++) {
        var _ai = _actions[_start + i].acteur;
        for (var j = 0; j < _count; j++) {
            if (i == j) continue;
            if (combat_acteurs_empiles_meme_camp(_ai, _actions[_start + j].acteur)) {
                array_push(_out, _actions[_start + i]);
                break;
            }
        }
    }
    return _out;
}

function combat_ordre_egalite_apply_group(_actions, _start, _ordered_local) {
    for (var i = 0; i < array_length(_ordered_local); i++) {
        _actions[_start + i] = _ordered_local[i];
    }
}

/// Réordonne seulement les acteurs empilés dans un bloc ex-aequo (les autres gardent leur place).
function combat_ordre_egalite_apply_stacked_order(_actions, _start, _count, _ordered_subset) {
    var _n = array_length(_ordered_subset);
    if (_n < 2 || _count < 2) return;
    var _slice = [];
    for (var i = 0; i < _count; i++) array_push(_slice, _actions[_start + i]);
    var _positions = [];
    for (var s = 0; s < _n; s++) {
        for (var k = 0; k < _count; k++) {
            if (_slice[k].acteur == _ordered_subset[s].acteur) {
                array_push(_positions, k);
                break;
            }
        }
    }
    array_sort(_positions, true);
    for (var o = 0; o < _n; o++) {
        _slice[_positions[o]] = _ordered_subset[o];
    }
    for (var i2 = 0; i2 < _count; i2++) _actions[_start + i2] = _slice[i2];
}

function combat_ordre_finalize_turn(_ctrl, _actions) {
    if (!instance_exists(_ctrl)) return;
    combat_debug_log_turn_order(_actions);
    combat_ordre_hud_set_queue(_actions);
    _ctrl.actions_queue = _actions;
    _ctrl.etat_combat = "RESOLVING";
    _ctrl.tours_fini = false;
    _ctrl.ordre_egalite_waiting_human = false;
    _ctrl.ordre_egalite_local = [];
}

function combat_ordre_egalite_start_current_group(_ctrl) {
    if (!instance_exists(_ctrl)) return;
    var _actions = _ctrl.ordre_egalite_actions;
    var _groups = _ctrl.ordre_egalite_groups;
    if (_ctrl.ordre_egalite_gi >= array_length(_groups)) {
        combat_ordre_finalize_turn(_ctrl, _actions);
        return;
    }
    var _g = _groups[_ctrl.ordre_egalite_gi];
    _ctrl.ordre_egalite_group_start = _g.start;
    _ctrl.ordre_egalite_group_count = _g.count;
    _ctrl.ordre_egalite_local = combat_ordre_egalite_collect_stacked(_actions, _g.start, _g.count);
    _ctrl.ordre_egalite_focus = 0;

    if (array_length(_ctrl.ordre_egalite_local) < 2) {
        combat_ordre_tie_group_shuffle(_actions, _g.start, _g.count);
        _ctrl.ordre_egalite_gi++;
        combat_ordre_egalite_start_current_group(_ctrl);
        return;
    }

    var _has_human = false;
    for (var hi = 0; hi < array_length(_ctrl.ordre_egalite_local); hi++) {
        var _camp = get_actor_team(_ctrl.ordre_egalite_local[hi].acteur);
        if (_camp != "" && combat_camp_est_humain(_camp)) {
            _has_human = true;
            break;
        }
    }

    if (_has_human) {
        _ctrl.ordre_egalite_waiting_human = true;
        var _st = _ctrl.ordre_egalite_group_start;
        var _cnt = array_length(_ctrl.ordre_egalite_local);
        var _pseudo = array_create(_cnt);
        for (var pi_ = 0; pi_ < _cnt; pi_++) _pseudo[pi_] = _ctrl.ordre_egalite_local[pi_];
        _ctrl.ordre_egalite_decider_camp = combat_ordre_egalite_decider_camp(_pseudo, 0, _cnt);
        combat_cam_reset(_ctrl);
        return;
    }

    combat_ordre_tie_group_shuffle(_actions, _g.start, _g.count);
    _ctrl.ordre_egalite_gi++;
    combat_ordre_egalite_start_current_group(_ctrl);
}

function combat_ordre_egalite_confirm_human(_ctrl) {
    if (!instance_exists(_ctrl) || !_ctrl.ordre_egalite_waiting_human) return;
    var _actions = _ctrl.ordre_egalite_actions;
    var _st = _ctrl.ordre_egalite_group_start;
    for (var i = 0; i < array_length(_ctrl.ordre_egalite_local); i++) {
        _ctrl.ordre_egalite_local[i].tie_resolved_by = "humain";
    }
    var _gc = _ctrl.ordre_egalite_group_count;
    if (array_length(_ctrl.ordre_egalite_local) < _gc) {
        combat_ordre_egalite_apply_stacked_order(_actions, _st, _gc, _ctrl.ordre_egalite_local);
    } else {
        combat_ordre_egalite_apply_group(_actions, _st, _ctrl.ordre_egalite_local);
    }
    _ctrl.ordre_egalite_waiting_human = false;
    _ctrl.ordre_egalite_gi++;
    combat_ordre_egalite_start_current_group(_ctrl);
}

function combat_ordre_egalite_begin(_ctrl, _actions) {
    if (!instance_exists(_ctrl) || !combat_ordre_dynamique_active()) return false;
    var _all_groups = combat_find_tie_groups(_actions);
    if (array_length(_all_groups) <= 0) return false;

    var _manual = [];
    for (var g = 0; g < array_length(_all_groups); g++) {
        var _g = _all_groups[g];
        if (combat_ordre_group_requires_manual_choice(_actions, _g.start, _g.count)) {
            array_push(_manual, _g);
        } else {
            combat_ordre_tie_group_shuffle(_actions, _g.start, _g.count);
        }
    }
    if (array_length(_manual) <= 0) return false;

    _ctrl.ordre_egalite_actions = _actions;
    _ctrl.ordre_egalite_groups = _manual;
    _ctrl.ordre_egalite_gi = 0;
    _ctrl.ordre_egalite_waiting_human = false;
    _ctrl.ordre_egalite_local = [];
    _ctrl.etat_combat = "ORDRE_EGALITE";
    _ctrl.tours_fini = false;
    if (instance_exists(obj_combat)) obj_combat.actif = false;
    combat_debug_log("Ordre dynamique : choix empilé (groupe " + string(array_length(_manual)) + ")", COMBAT_DBG_CAT_ORDER);
    combat_ordre_egalite_start_current_group(_ctrl);
    return true;
}

/// @description Pourquoi _first agit avant _second dans la file triée.
function combat_order_explain_first_before_second(_first, _second) {
    var _fn = combat_debug_actor_name(_first.acteur);
    var _sn = combat_debug_actor_name(_second.acteur);
    if (_first.priority > _second.priority) {
        return _fn + " avant " + _sn + " : priorité " + string(_first.priority)
            + " > " + string(_second.priority) + " (" + combat_debug_priority_info(_first).reason + ")";
    }
    if (_first.priority == _second.priority && _first.vitesse > _second.vitesse) {
        return _fn + " avant " + _sn + " : même priorité (" + string(_first.priority)
            + "), plus rapide (" + string(_first.vitesse) + " > " + string(_second.vitesse) + ")";
    }
    if (_first.priority == _second.priority && abs(_first.vitesse - _second.vitesse) < 0.001) {
        if (variable_struct_exists(_first, "tie_resolved_by")) {
            switch (_first.tie_resolved_by) {
                case "humain": return _fn + " avant " + _sn + " : égalité — choix du joueur";
                case "alea": return _fn + " avant " + _sn + " : égalité — tirage aléatoire";
            }
        }
        return _fn + " avant " + _sn + " : égalité de vitesse (même rang)";
    }
    return _fn + " avant " + _sn + " : priorité " + string(_first.priority)
        + ", vit " + string(_first.vitesse) + " vs " + string(_second.vitesse);
}

function combat_should_log_turn_order() {
    return combat_debug_active() || combat_ordre_dynamique_active();
}

/// @function resolve_turn() — Prépare la file d'attente (voir docs/09-combat-ordre-dynamique.md)
function resolve_turn() {
    var _ctrl = obj_turnBasedController;
    if (_ctrl.etat_combat == "ORDRE_EGALITE") return;

    var _combat = _ctrl.combat;
    if (!instance_exists(_combat)) return;
    
    show_debug_message("--- DÉBUT RÉSOLUTION ---");
    show_debug_message("Actions Joueur : " + string(array_length(_combat.actions_joueur)));
    show_debug_message("Actions Ennemi : " + string(array_length(_combat.actions_ennemi)));

    // Synchro cases
    combat_sync_acteurs_terrain();
    combat_reset_hits_resolution();

    var all_actions = [];
    for (var i = 0; i < array_length(_combat.actions_joueur); i++) {
        array_push(all_actions, _combat.actions_joueur[i]);
    }
    for (var i = 0; i < array_length(_combat.actions_ennemi); i++) {
        array_push(all_actions, _combat.actions_ennemi[i]);
    }

    // Reads : verdict + retrait des reads / passes / bonus de read ratée (scr_combat_lien)
    all_actions = combat_read_resoudre(all_actions);
    
    if (array_length(all_actions) == 0) {
        show_debug_message("!!! ERREUR : Aucune action trouvée dans la file d'attente !!!");
    }
    
    for (var i = 0; i < array_length(all_actions); i++) {
        combat_action_apply_priority_speed(all_actions[i]);
        all_actions[i].tie_order_index = combat_ordre_tie_index_for_action(all_actions[i]);
    }
    combat_sort_actions_turn_order(all_actions);
    var _n = array_length(all_actions);

    if (combat_ordre_dynamique_active()) {
        combat_debug_log("Ordre dynamique : file triée (" + string(_n) + " action(s))", COMBAT_DBG_CAT_ORDER);
    }

    show_debug_message("--- ORDRE DE RÉSOLUTION ---");
    for (var i = 0; i < _n; i++) {
        var _act = all_actions[i];
        show_debug_message("  [" + string(i) + "] " + string(_act.acteur.name)
            + "  type=" + _act.type_action
            + "  prio=" + string(_act.priority)
            + "  vit="  + string(_act.vitesse));
    }

    if (combat_ordre_egalite_begin(_ctrl, all_actions)) return;

    if (!combat_ordre_dynamique_active()) {
        combat_resolve_tie_groups_random(all_actions);
    }
    combat_ordre_finalize_turn(_ctrl, all_actions);
}

/// @function apply_action_logic(_action) — Applique réellement les effets
function apply_action_logic(_action) {
    if (!instance_exists(_action.acteur)) return;
    if (_action.type_action != "switch" && !combat_acteur_est_vivant(_action.acteur)) return;
    
    if (_action.type_action == "capacite") {
        var acteur = _action.acteur;
        var move = _action.data.move;
        var cibles = _action.data.cibles;

        var _ctx_before_attack = {
            action: _action,
            acteur: acteur,
            move: move,
            cibles: cibles
        };
        emit_combat_hook(COMBAT_HOOK.BEFORE_ATTACK, acteur, _ctx_before_attack);

        move = _ctx_before_attack.move;
        cibles = _ctx_before_attack.cibles;
        cibles = combat_appliquer_taunt_cibles(move, cibles, acteur);
        cibles = combat_appliquer_redirection_cibles(move, cibles);
        cibles = combat_appliquer_reprise_volee(move, cibles, acteur);
        _ctx_before_attack.move = move;
        _ctx_before_attack.cibles = cibles;
        // voir docs/14-effets.md — vol de palier et échec, avant les dégâts
        effects_run_move(move, COMBAT_HOOK.BEFORE_ATTACK, _ctx_before_attack, acteur);
        if (instance_exists(move) && variable_instance_exists(move, "move_id")) {
            acteur.dernier_move_id = string(move.move_id);
        }
        if (_ctx_before_attack[$ "annule"] == true) {
            if (combat_debug_active()) combat_debug_log("Capacité annulée", COMBAT_DBG_CAT_ACTION);
            return;
        }

        if (combat_move_is_terrain(move)) {
            if (combat_debug_active()) {
                combat_debug_log("Capacité terrain", COMBAT_DBG_CAT_ACTION);
            }
            combat_apply_terrain_move(move, acteur, cibles,
                variable_struct_exists(_action.data, "terrain_anchor") ? _action.data.terrain_anchor : undefined);
            return;
        }

        if (combat_move_is_non_offensif(move)) {
            if (combat_debug_active()) {
                combat_debug_log("Capacité non offensive (stats / statuts)", COMBAT_DBG_CAT_ACTION);
            }
            combat_apply_non_offensif(move, acteur, cibles);
            combat_move_poser_contre(move, acteur);
            handle_custom_move_effects(move, acteur, cibles);
            var _ctx_after_no = { action: _action, acteur: acteur, move: move, cibles: cibles };
            emit_combat_hook(COMBAT_HOOK.AFTER_ATTACK, acteur, _ctx_after_no);
            effects_run_move(move, COMBAT_HOOK.AFTER_ATTACK, _ctx_after_no, acteur);
            return;
        }
        
        for (var i = 0; i < array_length(cibles); i++) {
            var cible = cibles[i];
            if (!instance_exists(cible) || cible.hp <= 0) continue;

            var _move_eff = move;
            var _activation = undefined;
            var _effets_trig = combat_move_get_effets_triggers(move);

            // Réattaque cible déjà marquée → activation ; sinon déplacer marqueur unique vers cette cible
            var _deja_marque = combat_trigger_est_marque(move, acteur, cible);
            if (!_deja_marque) {
                combat_trigger_relocate_global_unique(move, acteur, cible);
            }

            for (var _ti = 0; _ti < array_length(_effets_trig); _ti++) {
                var _act_trig = combat_trigger_try_activate(move, acteur, cible, _effets_trig[_ti]);
                if (_act_trig == undefined) continue;
                _activation = _act_trig;
                combat_trigger_appliquer_activation(_act_trig, move, acteur, cible);
                _move_eff = combat_trigger_move_effectif(move, _act_trig);
                if (combat_debug_active()) {
                    combat_debug_log("Trigger activé (« " + combat_trigger_move_key(move) + " ») sur "
                        + string(cible.name), COMBAT_DBG_CAT_ACTION);
                }
                break;
            }

            if (_activation != undefined && variable_struct_exists(_activation, "annule_degats") && _activation.annule_degats) {
                continue;
            }

            if (combat_debug_active()) {
                var _bd = combat_debug_compute_damage(acteur, cible, move);
                combat_debug_log("── Calcul dégâts ──", COMBAT_DBG_CAT_DAMAGE);
                for (var _dl = 0; _dl < array_length(_bd.lines); _dl++) {
                    combat_debug_log(_bd.lines[_dl], COMBAT_DBG_CAT_DAMAGE);
                }
            }

            var _hp_before = cible.hp;
            var _div = regle_get("formule.diviseur", 3);
            if (_div <= 0) _div = 3;
            var _puiss = combat_move_puissance_effective(_move_eff, acteur);
            var affinite = get_type_multiplier_vs_defender(_move_eff.type, cible);
            // voir docs/16-formule.md — l'expression vit dans regles.json
            var _expr = formule_expr_pour(_move_eff.categorie);
            var _ctx_f = formule_contexte_degats(acteur, cible, _puiss, affinite, _div);
            var _ev = formule_eval(_expr, _ctx_f);
            var degats = 0;
            if (_ev.ok) degats = max(0, ceil(_ev.value));
            else if (combat_debug_active()) {
                combat_debug_log("Formule invalide : " + _ev.err, COMBAT_DBG_CAT_DAMAGE);
            }

            // voir docs/17-analyse.md — une ligne par palier qui change le nombre
            var _etapes_an = [];
            if (_ev.ok) {
                array_push(_etapes_an, "Expression = " + string(_ev.value) + "  →  plafond " + string(degats));
            } else {
                array_push(_etapes_an, "Expression illisible (" + _ev.err + ")  →  0");
            }

            var _mult_stab = combat_talent_maitrise_type_mult(acteur, _move_eff);
            if (_mult_stab != 1) {
                degats = max(0, ceil(degats * _mult_stab));
                array_push(_etapes_an, "Maîtrise du type ×" + string(_mult_stab) + "  →  " + string(degats));
                if (combat_debug_active()) {
                    combat_debug_log("STAB (Maîtrise du type) ×" + string(_mult_stab), COMBAT_DBG_CAT_DAMAGE);
                }
            }

            var _mult_combo = combat_combo_heroique_mult(acteur, _move_eff, cible);
            if (_mult_combo != 1) {
                degats = max(0, ceil(degats * _mult_combo));
                array_push(_etapes_an, "Combo héroïque ×" + string(_mult_combo) + "  →  " + string(degats));
                if (combat_debug_active()) {
                    combat_debug_log("Combo héroïque ×" + string(_mult_combo), COMBAT_DBG_CAT_DAMAGE);
                }
                combat_statut_popup(acteur, "Combo ×" + string(_mult_combo));
            }

            var _hits_avant = (variable_instance_exists(cible, "combat_hits_resolution"))
                ? cible.combat_hits_resolution : 0;
            var _decay = regle_get("formule.multi_decay", 0.5);
            var _mult_multi = power(_decay, _hits_avant);
            if (_mult_multi < 1) {
                degats = max(0, ceil(degats * _mult_multi));
                array_push(_etapes_an, "Multi-attaques ×" + string(_mult_multi)
                    + " (frappe " + string(_hits_avant + 1) + ")  →  " + string(degats));
                if (combat_debug_active()) {
                    combat_debug_log("Malus multi-attaques (×" + string(_mult_multi) + ") : "
                        + string(_hits_avant + 1) + "e attaque ce tour", COMBAT_DBG_CAT_DAMAGE);
                }
                combat_statut_popup(cible, "Multi-attaque ×" + string(_mult_multi));
            }
            cible.combat_hits_resolution = _hits_avant + 1;
            
            if (instance_exists(cible.talent) && variable_instance_exists(cible.talent, "recevoir_degats")) {
                var _dmg_av = degats;
                degats = cible.talent.recevoir_degats(degats, acteur, move);
                if (degats != _dmg_av) {
                    array_push(_etapes_an, "Talent recevoir_degats : " + string(_dmg_av) + " → " + string(degats));
                }
                if (combat_debug_active() && degats != _dmg_av) {
                    combat_debug_log("Talent recevoir_degats : " + string(_dmg_av) + " → " + string(degats), COMBAT_DBG_CAT_TALENT);
                }
            }
            
            var _dmg_av2 = degats;
            degats = check_sacrifice_talent(cible, degats);
            if (degats != _dmg_av2) {
                array_push(_etapes_an, "Pion sacrificiel : " + string(_dmg_av2) + " → " + string(degats));
            }
            if (combat_debug_active() && degats != _dmg_av2) {
                combat_debug_log("Talent Pion sacrificiel : " + string(_dmg_av2) + " → " + string(degats), COMBAT_DBG_CAT_TALENT);
            }

            var _av_dealt = degats;
            var _ctx_dmg_dealt = {
                action: _action,
                acteur: acteur,
                attaquant: acteur,
                cible: cible,
                move: move,
                damage: degats
            };
            emit_combat_hook(COMBAT_HOOK.ON_DAMAGE_DEALT, acteur, _ctx_dmg_dealt);
            effects_run_move(move, COMBAT_HOOK.ON_DAMAGE_DEALT, _ctx_dmg_dealt, acteur);
            degats = max(0, _ctx_dmg_dealt.damage);
            if (degats != _av_dealt) {
                array_push(_etapes_an, "À l'impact : " + string(_av_dealt) + " → " + string(degats));
            }

            var _ctx_dmg_taken = {
                action: _action,
                attaquant: acteur,
                cible: cible,
                move: move,
                damage: degats
            };
            var _dmg_av3 = degats;
            emit_combat_hook(COMBAT_HOOK.ON_DAMAGE_TAKEN, cible, _ctx_dmg_taken);
            degats = max(0, _ctx_dmg_taken.damage);
            if (degats != _dmg_av3) {
                array_push(_etapes_an, "À la réception : " + string(_dmg_av3) + " → " + string(degats));
            }
            if (combat_debug_active() && degats != _dmg_av3) {
                combat_debug_log("Hooks ON_DAMAGE_TAKEN : " + string(_dmg_av3) + " → " + string(degats), COMBAT_DBG_CAT_TALENT);
            }

            var _av_oc = degats;
            degats = combat_terrain_modifie_degats(acteur, cible, _move_eff, degats);
            if (degats != _av_oc) {
                array_push(_etapes_an, "Terrain : " + string(_av_oc) + " → " + string(degats));
            }

            if (combat_statut_annule_degats(cible) && !combat_terrain_annule_immunites(cible)) {
                if (degats != 0) array_push(_etapes_an, "Intouchable → 0");
                degats = 0;
            }

            if (combat_debug_active()) {
                combat_debug_log("Dégâts finaux : " + string(degats)
                    + " | HP " + string(_hp_before) + " → " + string(max(0, _hp_before - degats))
                    + (max(0, _hp_before - degats) <= 0 ? " (KO)" : ""), COMBAT_DBG_CAT_DAMAGE);
            }

            combat_analyse_noter_coup(cible, combat_analyse_fiche_coup(
                acteur, _move_eff, _expr, _ctx_f, _ev, _etapes_an, degats, _hp_before
            ));
            
            cible.hp = max(0, cible.hp - degats);
            combat_acteur_apply_damage_vfx(cible, degats, combat_acteur_impact_hold_frames(acteur, _move_eff));

            combat_apply_vampirisme(move, acteur, degats);

            if (cible.hp > 0) combat_appliquer_contre(cible, acteur, degats, move);

            combat_statut_recoil_attaque(acteur, degats);

            var _ctx_hit = {
                action: _action,
                acteur: acteur,
                attaquant: acteur,
                cible: cible,
                move: move,
                damage: degats
            };
            emit_combat_hook(COMBAT_HOOK.ON_HIT_DEALT, acteur, _ctx_hit);
            effects_run_move(move, COMBAT_HOOK.ON_HIT_DEALT, _ctx_hit, acteur);

            if (cible.hp <= 0) {
                notify_death_hooks(cible, acteur, _action);
                var _ctx_ko = {
                    action: _action,
                    acteur: acteur,
                    attaquant: acteur,
                    cible: cible,
                    dead: cible,
                    move: move,
                    damage: degats
                };
                emit_combat_hook(COMBAT_HOOK.ON_KO_DEALT, acteur, _ctx_ko);
                effects_run_move(move, COMBAT_HOOK.ON_KO_DEALT, _ctx_ko, acteur);
                progression_gain_ko(acteur, cible);
            }

            combat_apply_move_status_effects(move, acteur, cible);
            combat_apply_move_stat_effects(move, acteur, cible);
            combat_apply_move_dispel_one(move, acteur, cible);
            if (cible.hp > 0) combat_forcage_appliquer(move, acteur, cible);
            combat_trigger_poser_apres_degats(move, acteur, cible);
            combat_combo_heroique_register_hit(acteur, _move_eff, cible);
        }
        
        combat_apply_move_self_effects(move, acteur);
        combat_move_poser_contre(move, acteur);
        
        // --- EFFETS DE MOVES SPÉCIAUX ---
        handle_custom_move_effects(move, acteur, cibles);
        combat_talent_roi_des_dieux_apres_attaque(acteur, cibles, _action);

        var _ctx_after = { action: _action, acteur: acteur, move: move, cibles: cibles };
        emit_combat_hook(COMBAT_HOOK.AFTER_ATTACK, acteur, _ctx_after);
        effects_run_move(move, COMBAT_HOOK.AFTER_ATTACK, _ctx_after, acteur);

    } else if (_action.type_action == "deplacement") {
        if (combat_debug_active()) {
            combat_debug_log("Déplacement vers case " + string(_action.data), COMBAT_DBG_CAT_ACTION);
        }
        execute_displacement_logic(_action);
    } else if (_action.type_action == "switch") {
        if (combat_debug_active()) {
            combat_debug_log("Switch sort #" + string(_action.data.out_index)
                + " → entre #" + string(_action.data.in_index), COMBAT_DBG_CAT_ACTION);
        }
        execute_switch_logic(_action);
    } else if (_action.type_action == "capture") {
        if (combat_debug_active()) combat_debug_log("Tentative de capture", COMBAT_DBG_CAT_ACTION);
        combat_tenter_capture(_action.acteur);
    }
}

function combat_acteur_action_en_attente(_acteur) {
    if (!instance_exists(obj_turnBasedController)) return false;
    var _queue = obj_turnBasedController.actions_queue;
    for (var i = 0; i < array_length(_queue); i++) {
        if (_queue[i].acteur == _acteur) return true;
    }
    return false;
}

function combat_marquer_action_annulee(_acteur, _raison) {
    if (!instance_exists(obj_turnBasedController)) return;
    var _queue = obj_turnBasedController.actions_queue;
    for (var i = 0; i < array_length(_queue); i++) {
        if (_queue[i].acteur == _acteur) {
            _queue[i].combat_skip_tour = true;
            _queue[i].combat_skip_raison = _raison;
        }
    }
    _acteur.combat_tour_skip_vis = 150;
}

/// @description Talent Zeus — annule le tour des cibles n'ayant pas encore agi.
function combat_talent_roi_des_dieux_apres_attaque(_attaquant, _cibles, _action) {
    if (!instance_exists(_attaquant) || !instance_exists(_attaquant.talent)) return;
    if (_attaquant.talent.talent_id != "roi_des_dieux") return;

    var _ctrl = instance_find(obj_turnBasedController, 0);
    if (_ctrl == noone) return;

    for (var i = 0; i < array_length(_cibles); i++) {
        var _cible = _cibles[i];
        if (!instance_exists(_cible) || _cible.hp <= 0) continue;
        if (_cible == _attaquant) continue;

        if (_ctrl.roi_des_dieux_derniere_cible == _cible) continue;
        if (!combat_acteur_action_en_attente(_cible)) continue;

        combat_marquer_action_annulee(_cible, "Roi des dieux");
        _ctrl.roi_des_dieux_derniere_cible = _cible;

        var _nom_c = instance_exists(obj_combat) ? obj_combat.langue_get(_cible.name) : string(_cible.name);
        var _msg = _nom_c + " — tour annulé ! (Roi des dieux)";
        queue_talent_action(_attaquant, _cible, spr_test_debuff, _msg, -1);
        combat_statut_popup(_cible, "Tour annulé !");
    }
}

function execute_switch_logic(_action) {
    var _combat = obj_turnBasedController.combat;
    var _eq = noone;
    
    // On détermine l'équipe de l'acteur de l'action pour éviter les erreurs de tour_actuel
    if (instance_exists(_combat)) {
        var _is_player = false;
        // Si l'acteur est le dresseur joueur ou dans l'équipe joueur
        if (_action.acteur == _combat.dresseur_joueur) _is_player = true;
        else {
            for(var i=0; i<array_length(_combat.equipe_joueur.creatures); i++) {
                if (_combat.equipe_joueur.creatures[i] == _action.acteur) { _is_player = true; break; }
            }
        }
        
        _eq = _is_player ? _combat.equipe_joueur : _combat.equipe_ennemi;
    }

    if (_eq != noone) {
        var out_idx = _action.data.out_index;
        var in_idx  = _action.data.in_index;

        var creature_out = combat_get_creature_equipe_index(_eq, out_idx);
        var creature_in  = combat_get_creature_equipe_index(_eq, in_idx);

        if (!instance_exists(creature_out) || !instance_exists(creature_in)) {
            show_debug_message("[SWITCH] Index invalide out=" + string(out_idx) + " in=" + string(in_idx));
            return;
        }
        if (!combat_acteur_est_vivant(creature_in)) return;
        
        var _cases_ref = (_eq == _combat.equipe_joueur) ? _combat.cases_joueur : _combat.cases_ennemi;
        var _case_slot = (out_idx < array_length(_cases_ref)) ? _cases_ref[out_idx] : 0;
        
        // --- REDIRECTION DES CIBLES ---
        // On parcourt les actions qui ne sont pas encore effectuées
        var _queue = obj_turnBasedController.actions_queue;
        for (var i = 0; i < array_length(_queue); i++) {
            var _next_act = _queue[i];
            if (_next_act.type_action == "capacite") {
                var _cibles = _next_act.data.cibles;
                for (var j = 0; j < array_length(_cibles); j++) {
                    if (_cibles[j] == creature_out) {
                        _cibles[j] = creature_in; // On tape la nouvelle créature à la place
                    }
                }
            }
        }

        // Swap technique dans le tableau
        _eq.creatures[out_idx] = creature_in;
        _eq.creatures[in_idx]  = creature_out;
        
        // Transfert de position logique
        creature_in.case_       = _case_slot;
        creature_in.slot_visual = (out_idx == 0) ? 0 : 2;
        
        // Orientation miroir si ennemi
        var is_ennemi = (_eq == _combat.equipe_ennemi);
        creature_in.image_xscale = is_ennemi ? -abs(creature_in.image_xscale) : abs(creature_in.image_xscale);

        // Reset visuel remplaçant
        creature_in.x_offset = 0;
        creature_in.y_offset = 0;
        creature_in.image_alpha = 1;
        combat_acteur_restore_idle(creature_in);
        creature_in.combat_sprite_idle_saved = false;
        creature_in.combat_hurt_active = false;
        creature_in.combat_hurt_timer = 0;

        var _nom_in = is_struct(creature_in.name) ? (creature_in.name[$ global.langue] ?? "?") : string(creature_in.name);
        show_debug_message("--- SWITCH : " + _nom_in + " entre en jeu (slot " + string(out_idx) + ", case " + string(_case_slot) + ")");

        var _ctx_switch = {
            action: _action,
            equipe: _eq,
            creature_out: creature_out,
            creature_in: creature_in
        };
        combat_trigger_on_acteur_retire(creature_out);

        emit_combat_hook(COMBAT_HOOK.ON_SWITCH, creature_out, _ctx_switch);
        emit_combat_hook(COMBAT_HOOK.ON_SWITCH, creature_in, _ctx_switch);
        combat_talent_environnement_marin_entree(creature_in);
        combat_terrain_poser_pour(creature_in);
    }
}

function execute_displacement_logic(_action) {
    var acteur = _action.acteur;

    if (!combat_acteur_peut_deplacer(acteur)) {
        if (combat_debug_active()) {
            combat_debug_log(combat_debug_actor_name(acteur) + " ne peut pas se déplacer (statut)", COMBAT_DBG_CAT_ACTION);
        }
        show_debug_message("!!! " + string(acteur.name) + " ne peut pas se déplacer !");
        if (variable_instance_exists(acteur, "image_blend")) acteur.image_blend = c_white;
        return;
    }
    
    // --- ENTRAVE (CHATIMENT) ---
    if (variable_instance_exists(acteur, "can_move") && !acteur.can_move) {
        if (combat_debug_active()) {
            combat_debug_log(combat_debug_actor_name(acteur) + " est entravé — déplacement annulé", COMBAT_DBG_CAT_ACTION);
        }
        show_debug_message("!!! " + string(acteur.name) + " est entravé et ne peut pas bouger !");
        acteur.image_blend = c_white; // Reset visuel
        acteur.can_move = true;      // On libère pour le prochain tour
        return;
    }
    
    var nouvelle_case = combat_deplacement_case_effective(acteur, _action.data);
    
    // On ne vérifie que sur la MÊME LIGNE
    var obstacle = get_acteur_sur_case_et_ligne(nouvelle_case, acteur.slot_visual);
    
    if (obstacle == noone || obstacle == acteur) {
        update_actor_case(acteur, nouvelle_case);
        if (combat_debug_active()) {
            combat_debug_log(combat_debug_actor_name(acteur) + " → case " + string(nouvelle_case), COMBAT_DBG_CAT_ACTION);
        }
    } else {
        // Sécurité poids par défaut
        var _poids_acteur = variable_instance_exists(acteur, "poids") ? acteur.poids : 10;
        var _poids_obstacle = variable_instance_exists(obstacle, "poids") ? obstacle.poids : 10;
        
        if (_poids_acteur > _poids_obstacle) {
            var dir = (nouvelle_case > acteur.case_) ? 1 : -1;
            var case_derriere = nouvelle_case + dir;
            // On vérifie si la case derrière l'obstacle est libre sur sa ligne
            if (case_derriere >= 0 && case_derriere <= 5 && get_acteur_sur_case_et_ligne(case_derriere, obstacle.slot_visual) == noone) {
                update_actor_case(obstacle, case_derriere);
                update_actor_case(acteur, nouvelle_case);
                if (combat_debug_active()) {
                    combat_debug_log(combat_debug_actor_name(acteur) + " pousse "
                        + combat_debug_actor_name(obstacle) + " vers case " + string(case_derriere), COMBAT_DBG_CAT_ACTION);
                }
                show_debug_message("--- POUSSÉE REUSSIE : " + string(acteur.name) + " pousse " + string(obstacle.name));
            } else {
                if (combat_debug_active()) combat_debug_log("Poussée échouée : pas de place derrière l'obstacle", COMBAT_DBG_CAT_ACTION);
                show_debug_message("--- DÉPLACEMENT ÉCHOUÉ : Obstacle immobile derrière");
            }
        } else {
            if (combat_debug_active()) combat_debug_log("Déplacement échoué : poids insuffisant", COMBAT_DBG_CAT_ACTION);
            show_debug_message("--- DÉPLACEMENT ÉCHOUÉ : Pas assez de poids");
        }
    }
}

function update_actor_case(_acteur, _nouvelle_case) {
    var _ctrl = instance_find(obj_turnBasedController, 0);
    if (_ctrl == noone) {
        show_debug_message("!!! ERREUR : obj_turnBasedController introuvable !!!");
        return;
    }
    var _combat = _ctrl.combat;
    if (!instance_exists(_combat)) return;

    var found = false;
    var _nom = is_struct(_acteur.name) ? (_acteur.name[$ global.langue] ?? "Inconnu") : string(_acteur.name);
    var _nb = _combat.nb_actives;

    // --- JOUEUR ---
    for (var i = 0; i < _nb; i++) {
        if (combat_get_creature("joueur", i) == _acteur) {
            _combat.cases_joueur[i] = _nouvelle_case;
            found = true;
            show_debug_message("--- POSITION MAJ : " + _nom + " (Creat." + string(i) + ") sur Case " + string(_nouvelle_case));
            break;
        }
    }
    if (!found && _combat.dresseur_joueur == _acteur) {
        _combat.cases_joueur[2] = _nouvelle_case;
        found = true;
        show_debug_message("--- POSITION MAJ : " + _nom + " (Dresseur J) sur Case " + string(_nouvelle_case));
    }

    // --- ENNEMI ---
    if (!found) {
        for (var j = 0; j < _nb; j++) {
            if (combat_get_creature("ennemi", j) == _acteur) {
                _combat.cases_ennemi[j] = _nouvelle_case;
                found = true;
                show_debug_message("--- POSITION MAJ : " + _nom + " (Creat. Enn." + string(j) + ") sur Case " + string(_nouvelle_case));
                break;
            }
        }
        if (!found && _combat.dresseur_ennemie == _acteur) {
            _combat.cases_ennemi[2] = _nouvelle_case;
            found = true;
            show_debug_message("--- POSITION MAJ : " + _nom + " (Dresseur E) sur Case " + string(_nouvelle_case));
        }
    }

    var _avant_case = variable_instance_exists(_acteur, "case_") ? _acteur.case_ : _nouvelle_case;
    _acteur.case_ = _nouvelle_case;
    if (_nouvelle_case != _avant_case) {
        // voir docs/14-effets.md — ON_MOVE (Vaudou)
        emit_combat_hook(COMBAT_HOOK.ON_MOVE, _acteur, {
            acteur: _acteur,
            avant: _avant_case,
            apres: _nouvelle_case,
            delta: _nouvelle_case - _avant_case
        });
    }
    combat_terrain_presence(_acteur);
}
