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
    return _mult;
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

function apply_combat_boost(_target, _boost_var, _delta, _source, _reason_text) {
    if (!instance_exists(_target) || _delta == 0) return 0;
    if (!variable_instance_exists(_target, _boost_var)) return 0;

    var _old = variable_instance_get(_target, _boost_var);
    var _next = clamp(_old + _delta, -6, 6);
    variable_instance_set(_target, _boost_var, _next);

    var _applied = _next - _old;
    if (_applied == 0) return 0;

    combat_debug_log_boost(_target, _boost_var, _applied, _reason_text);

    var _spr = (_applied > 0) ? spr_test_buff : spr_test_debuff;
    var _label = (_applied > 0) ? "Boost" : "Malus";
    var _nom = obj_combat.langue_get(_target.name);
    var _msg = _nom + " : " + _label;
    if (is_string(_reason_text) && _reason_text != "") {
        _msg += " (" + _reason_text + ")";
    }
    queue_talent_action(_source, _target, _spr, _msg, -1);

    return _applied;
}

/// @function resolve_turn() — Prépare la file d'attente
function resolve_turn() {
    var _combat = obj_turnBasedController.combat;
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
    
    if (array_length(all_actions) == 0) {
        show_debug_message("!!! ERREUR : Aucune action trouvée dans la file d'attente !!!");
    }
    
    // 1. Calcul de priorité et vitesse pour chaque action
    for (var i = 0; i < array_length(all_actions); i++) {
        var act = all_actions[i];
        var _ctx_turn_start = {
            action: act
        };
        emit_combat_hook(COMBAT_HOOK.ON_TURN_START, act.acteur, _ctx_turn_start);

        var base_priority = 0;
        if (act.type_action == "capture") {
            base_priority = 4; // La capture se joue avant tout le reste
        } else if (act.type_action == "switch") {
            base_priority = 3;
        } else if (act.type_action == "deplacement") {
            base_priority = 2;
        } else if (act.type_action == "capacite" && variable_instance_exists(act.data.move, "priorite")) {
            base_priority = act.data.move.priorite + combat_trigger_get_priority_for_action(act);
        }
        act.priority = base_priority;
        act.vitesse  = get_final_stat(act.acteur, "vitesse");
    }
    
    // 2. Tri : Priorité > Vitesse > Aléatoire
    //    (Bubble sort car GML array_sort exige -1/0/1 strict et ne gère pas le random)
    var _n = array_length(all_actions);
    for (var i = 0; i < _n - 1; i++) {
        for (var j = 0; j < _n - i - 1; j++) {
            var _a = all_actions[j];
            var _b = all_actions[j + 1];
            
            var _swap = false;
            if (_a.priority < _b.priority) {
                _swap = true;                     // B est plus prioritaire
            } else if (_a.priority == _b.priority) {
                if (_a.vitesse < _b.vitesse) {
                    _swap = true;                 // B est plus rapide
                } else if (_a.vitesse == _b.vitesse) {
                    _swap = (random(1) < 0.5);
                    if (_swap) {
                        _b.debug_tie_random = "gagne le tirage aléatoire (50%)";
                        _a.debug_tie_random = "perd le tirage aléatoire (50%)";
                    } else {
                        _a.debug_tie_random = "gagne le tirage aléatoire (50%)";
                        _b.debug_tie_random = "perd le tirage aléatoire (50%)";
                    }
                }
            }
            
            if (_swap) {
                all_actions[j]     = _b;
                all_actions[j + 1] = _a;
            }
        }
    }
    
    // 3. Log de l'ordre final pour debug
    show_debug_message("--- ORDRE DE RÉSOLUTION ---");
    for (var i = 0; i < _n; i++) {
        var _act = all_actions[i];
        show_debug_message("  [" + string(i) + "] " + string(_act.acteur.name)
            + "  type=" + _act.type_action
            + "  prio=" + string(_act.priority)
            + "  vit="  + string(_act.vitesse));
    }
    
    combat_debug_log_turn_order(all_actions);

    // On passe en mode résolution pas-à-pas
    obj_turnBasedController.actions_queue = all_actions;
    obj_turnBasedController.etat_combat = "RESOLVING";
    obj_turnBasedController.tours_fini = false;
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
        cibles = combat_appliquer_taunt_cibles(move, cibles);
        cibles = combat_appliquer_redirection_cibles(move, cibles);
        cibles = combat_appliquer_reprise_volee(move, cibles, acteur);
        var boosts_acteur = get_zone_boost(acteur, acteur.case_);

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
            handle_custom_move_effects(move, acteur, cibles);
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
            var boosts_cible = get_zone_boost(cible, cible.case_);
            var atk_val = 0; var def_val = 0; var bz_atk = 1.0; var bz_def = 1.0;
            
            if (_move_eff.categorie == TYPE_MOOV.PHYSIQUE) {
                atk_val = get_final_stat(acteur, "attaque");
                def_val = get_final_stat(cible, "defense");
                bz_atk = boosts_acteur.atk; bz_def = boosts_cible.def;
            } else {
                atk_val = get_final_stat(acteur, "attaque_spe");
                def_val = get_final_stat(cible, "defense_spe");
                bz_atk = boosts_acteur.atk_spe; bz_def = boosts_cible.def_spe;
            }
            
            var affinite = get_type_multiplier_vs_defender(_move_eff.type, cible);
            var degats = ceil((atk_val * combat_move_puissance_effective(_move_eff, acteur) * bz_atk * affinite) / (3 * def_val * bz_def));

            var _mult_stab = combat_talent_maitrise_type_mult(acteur, _move_eff);
            if (_mult_stab != 1) {
                degats = max(0, ceil(degats * _mult_stab));
                if (combat_debug_active()) {
                    combat_debug_log("STAB (Maîtrise du type) ×" + string(_mult_stab), COMBAT_DBG_CAT_DAMAGE);
                }
            }

            var _mult_combo = combat_combo_heroique_mult(acteur, _move_eff, cible);
            if (_mult_combo != 1) {
                degats = max(0, ceil(degats * _mult_combo));
                if (combat_debug_active()) {
                    combat_debug_log("Combo héroïque ×" + string(_mult_combo), COMBAT_DBG_CAT_DAMAGE);
                }
                combat_statut_popup(acteur, "Combo ×" + string(_mult_combo));
            }

            var _hits_avant = (variable_instance_exists(cible, "combat_hits_resolution"))
                ? cible.combat_hits_resolution : 0;
            var _mult_multi = power(0.5, _hits_avant);
            if (_mult_multi < 1) {
                degats = max(0, ceil(degats * _mult_multi));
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
                if (combat_debug_active() && degats != _dmg_av) {
                    combat_debug_log("Talent recevoir_degats : " + string(_dmg_av) + " → " + string(degats), COMBAT_DBG_CAT_TALENT);
                }
            }
            
            var _dmg_av2 = degats;
            degats = check_sacrifice_talent(cible, degats);
            if (combat_debug_active() && degats != _dmg_av2) {
                combat_debug_log("Talent Pion sacrificiel : " + string(_dmg_av2) + " → " + string(degats), COMBAT_DBG_CAT_TALENT);
            }

            var _ctx_dmg_taken = {
                action: _action,
                attaquant: acteur,
                cible: cible,
                move: move,
                damage: degats
            };
            emit_combat_hook(COMBAT_HOOK.ON_DAMAGE_TAKEN, cible, _ctx_dmg_taken);
            var _dmg_av3 = degats;
            degats = max(0, _ctx_dmg_taken.damage);
            if (combat_debug_active() && degats != _dmg_av3) {
                combat_debug_log("Hooks ON_DAMAGE_TAKEN : " + string(_dmg_av3) + " → " + string(degats), COMBAT_DBG_CAT_TALENT);
            }

            degats = combat_terrain_modifie_degats_ocean(acteur, cible, _move_eff, degats);

            if (combat_debug_active()) {
                combat_debug_log("Dégâts finaux : " + string(degats)
                    + " | HP " + string(_hp_before) + " → " + string(max(0, _hp_before - degats))
                    + (max(0, _hp_before - degats) <= 0 ? " (KO)" : ""), COMBAT_DBG_CAT_DAMAGE);
            }
            
            cible.hp = max(0, cible.hp - degats);
            combat_acteur_apply_damage_vfx(cible, degats);

            combat_apply_vampirisme(move, acteur, degats);

            combat_statut_recoil_attaque(acteur, degats);

            if (cible.hp <= 0) {
                notify_death_hooks(cible, acteur, _action);
            }

            combat_apply_move_status_effects(move, acteur, cible);
            combat_apply_move_stat_effects(move, acteur, cible);
            combat_apply_move_dispel_one(move, acteur, cible);
            combat_trigger_poser_apres_degats(move, acteur, cible);
            combat_combo_heroique_register_hit(acteur, _move_eff, cible);
        }
        
        combat_apply_move_self_effects(move, acteur);
        
        // --- EFFETS DE MOVES SPÉCIAUX ---
        handle_custom_move_effects(move, acteur, cibles);
        combat_talent_roi_des_dieux_apres_attaque(acteur, cibles, _action);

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

    _acteur.case_ = _nouvelle_case;
}
