/// @function get_type_multiplier(_att, _def)
function get_type_multiplier(_att, _def) {
    if (_att == TYPE.NOTHING || _def == TYPE.NOTHING) return 1.0;
    
    // Matrice d'affinité (Attaquant en ligne, Défenseur en colonne)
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

/// @function get_final_stat(_acteur, _stat_base_name)
function get_final_stat(_acteur, _stat_base_name) {
    if (!variable_instance_exists(_acteur, _stat_base_name)) return 1.0; 
    
    var val = variable_instance_get(_acteur, _stat_base_name);
    var boost_var_name = "boost_" + _stat_base_name;
    if (variable_instance_exists(_acteur, boost_var_name)) {
        var b = variable_instance_get(_acteur, boost_var_name);
        val *= (1.0 + b * 0.1);
    }
    
    if (instance_exists(_acteur.talent) && variable_instance_exists(_acteur.talent, "modificatrice_stat")) {
        val = _acteur.talent.modificatrice_stat(_stat_base_name, val);
    }

    var _ctx_stat = {
        acteur: _acteur,
        stat_name: _stat_base_name,
        value: val
    };
    emit_combat_hook(COMBAT_HOOK.ON_STAT_QUERY, _acteur, _ctx_stat);
    val = _ctx_stat.value;
    
    return val;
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
    var acteurs_combat = get_tous_acteurs();
    for (var i = 0; i < array_length(acteurs_combat); i++) {
        var a = acteurs_combat[i];
        if (instance_exists(a.acteur)) {
            a.acteur.case_ = a.case_;
            a.acteur.slot_visual = a.slot; 
            if (!variable_instance_exists(a.acteur, "x_offset")) a.acteur.x_offset = 0;
            if (!variable_instance_exists(a.acteur, "y_offset")) a.acteur.y_offset = 0;
        }
    }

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
            base_priority = act.data.move.priorite;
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
                    _swap = (random(1) < 0.5);    // Égalité totale → aléatoire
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
    
    // On passe en mode résolution pas-à-pas
    obj_turnBasedController.actions_queue = all_actions;
    obj_turnBasedController.etat_combat = "RESOLVING";
    obj_turnBasedController.tours_fini = false;
    
    // reset du tour pour le prochain cycle
    _combat.tour_actuel = "joueur";
    _combat.init_sequence();
    
    // Nettoyage immédiat des listes pour éviter les doubles exécutions
    _combat.actions_joueur = [];
    _combat.actions_ennemi = [];
}

/// @function apply_action_logic(_action) — Applique réellement les effets
function apply_action_logic(_action) {
    if (!instance_exists(_action.acteur) || _action.acteur.hp <= 0) return;
    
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
        var boosts_acteur = get_zone_boost(acteur, acteur.case_);

        if (move.categorie == TYPE_MOOV.STATS) {
            for (var s = 0; s < array_length(cibles); s++) {
                var _ts = cibles[s];
                if (!instance_exists(_ts) || _ts.hp <= 0) continue;

                if (variable_instance_exists(move, "boost_attaque") && move.boost_attaque != 0) {
                    apply_combat_boost(_ts, "boost_attaque", move.boost_attaque, acteur, "ATK");
                }
                if (variable_instance_exists(move, "boost_defense") && move.boost_defense != 0) {
                    apply_combat_boost(_ts, "boost_defense", move.boost_defense, acteur, "DEF");
                }
                if (variable_instance_exists(move, "boost_attaque_spe") && move.boost_attaque_spe != 0) {
                    apply_combat_boost(_ts, "boost_attaque_spe", move.boost_attaque_spe, acteur, "ATK SPE");
                }
                if (variable_instance_exists(move, "boost_defense_spe") && move.boost_defense_spe != 0) {
                    apply_combat_boost(_ts, "boost_defense_spe", move.boost_defense_spe, acteur, "DEF SPE");
                }
                if (variable_instance_exists(move, "boost_vitesse") && move.boost_vitesse != 0) {
                    apply_combat_boost(_ts, "boost_vitesse", move.boost_vitesse, acteur, "VIT");
                }
            }
            return;
        }
        
        for (var i = 0; i < array_length(cibles); i++) {
            var cible = cibles[i];
            if (!instance_exists(cible) || cible.hp <= 0) continue;
            
            var boosts_cible = get_zone_boost(cible, cible.case_);
            var atk_val = 0; var def_val = 0; var bz_atk = 1.0; var bz_def = 1.0;
            
            if (move.categorie == TYPE_MOOV.PHYSIQUE) {
                atk_val = get_final_stat(acteur, "attaque");
                def_val = get_final_stat(cible, "defense");
                bz_atk = boosts_acteur.atk; bz_def = boosts_cible.def;
            } else {
                atk_val = get_final_stat(acteur, "attaque_spe");
                def_val = get_final_stat(cible, "defense_spe");
                bz_atk = boosts_acteur.atk_spe; bz_def = boosts_cible.def_spe;
            }
            
            var affinite = get_type_multiplier(move.type, cible.type);
            var degats = ceil((atk_val * move.attaque * bz_atk * affinite) / (3 * def_val * bz_def));
            
            if (instance_exists(cible.talent) && variable_instance_exists(cible.talent, "recevoir_degats")) {
                degats = cible.talent.recevoir_degats(degats, acteur, move);
            }
            
            // --- NOUVEAU : TALENT SACRIFICIEL (HADÈS) ---
            degats = check_sacrifice_talent(cible, degats);

            var _ctx_dmg_taken = {
                action: _action,
                attaquant: acteur,
                cible: cible,
                move: move,
                damage: degats
            };
            emit_combat_hook(COMBAT_HOOK.ON_DAMAGE_TAKEN, cible, _ctx_dmg_taken);
            degats = max(0, _ctx_dmg_taken.damage);
            
            cible.hp = max(0, cible.hp - degats);
            cible.vfx_damage_pop = degats;
            cible.vfx_damage_timer = 40;

            if (cible.hp <= 0) {
                notify_death_hooks(cible, acteur, _action);
            }
        }
        
        // --- NOUVEAU : EFFETS DE MOVES SPÉCIAUX ---
        handle_custom_move_effects(move, acteur, cibles);

    } else if (_action.type_action == "deplacement") {
        execute_displacement_logic(_action);
    } else if (_action.type_action == "switch") {
        execute_switch_logic(_action);
    } else if (_action.type_action == "capture") {
        combat_tenter_capture(_action.acteur);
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
        
        var creature_out = _eq.creatures[out_idx];
        var creature_in  = _eq.creatures[in_idx];
        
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
        creature_in.case_        = creature_out.case_;
        creature_in.slot_visual  = creature_out.slot_visual;
        
        // Orientation miroir si ennemi
        var is_ennemi = (_eq == _combat.equipe_ennemi);
        creature_in.image_xscale = is_ennemi ? -abs(creature_in.image_xscale) : abs(creature_in.image_xscale);

        // Reset offsets pour la nouvelle
        creature_in.x_offset = 0;
        creature_in.y_offset = 0;
        creature_in.image_alpha = 1; // Assurer la visibilité complète

        var _ctx_switch = {
            action: _action,
            equipe: _eq,
            creature_out: creature_out,
            creature_in: creature_in
        };
        emit_combat_hook(COMBAT_HOOK.ON_SWITCH, creature_out, _ctx_switch);
        emit_combat_hook(COMBAT_HOOK.ON_SWITCH, creature_in, _ctx_switch);
    }
}

function execute_displacement_logic(_action) {
    var acteur = _action.acteur;
    
    // --- NOUVEAU : ENTRAVE (CHATIMENT) ---
    if (variable_instance_exists(acteur, "can_move") && !acteur.can_move) {
        show_debug_message("!!! " + string(acteur.name) + " est entravé et ne peut pas bouger !");
        acteur.image_blend = c_white; // Reset visuel
        acteur.can_move = true;      // On libère pour le prochain tour
        return;
    }
    
    var nouvelle_case = _action.data;
    
    // On ne vérifie que sur la MÊME LIGNE
    var obstacle = get_acteur_sur_case_et_ligne(nouvelle_case, acteur.slot_visual);
    
    if (obstacle == noone || obstacle == acteur) {
        update_actor_case(acteur, nouvelle_case);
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
                show_debug_message("--- POUSSÉE REUSSIE : " + string(acteur.name) + " pousse " + string(obstacle.name));
            } else {
                show_debug_message("--- DÉPLACEMENT ÉCHOUÉ : Obstacle immobile derrière");
            }
        } else {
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
    if (instance_exists(_combat)) {
        var found = false;
        var _nom = is_struct(_acteur.name) ? (_acteur.name[$ global.langue] ?? "Inconnu") : string(_acteur.name);
        
        // --- JOUEUR ---
        for (var i = 0; i < 2; i++) {
            if (_combat.equipe_joueur.creatures[i] == _acteur) { 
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
            for (var i = 0; i < 2; i++) {
                if (_combat.equipe_ennemi.creatures[i] == _acteur) { 
                    _combat.cases_ennemi[i] = _nouvelle_case; 
                    found = true; 
                    show_debug_message("--- POSITION MAJ : " + _nom + " (Creat. Enn." + string(i) + ") sur Case " + string(_nouvelle_case));
                    break; 
                }
            }
            if (!found && _combat.dresseur_ennemie == _acteur) { 
                _combat.cases_ennemi[2] = _nouvelle_case; 
                found = true; 
                show_debug_message("--- POSITION MAJ : " + _nom + " (Dresseur E) sur Case " + string(_nouvelle_case));
            }
        }
    }
    _acteur.case_ = _nouvelle_case;
}
