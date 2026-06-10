// obj_turnBasedController — Step Event

// --- Combat terminé : on attend la validation du joueur pour quitter ---
if (etat_combat == "FIN") {
    if (InputPressed(INPUT_VERB.ACCEPT)) {
        global.combat_dernier_resultat = combat_resultat;

        // Marque le dresseur overworld comme vaincu (mémoire persistante)
        if (combat_resultat == "victoire"
        && variable_global_exists("combat_source_dresseur") && global.combat_source_dresseur != "") {
            if (!variable_global_exists("dresseurs_vaincus")) global.dresseurs_vaincus = {};
            global.dresseurs_vaincus[$ global.combat_source_dresseur] = true;
            ow_marquer_vaincu(global.combat_source_dresseur);
        }
        if (variable_global_exists("combat_source_dresseur")) global.combat_source_dresseur = "";

        // Retour : room d'origine (overworld) si définie, sinon menu Home
        var _retour = Home;
        if (variable_global_exists("combat_retour_room") && global.combat_retour_room != -1) {
            _retour = global.combat_retour_room;
            global.combat_retour_room = -1;
        }
        room_goto(_retour);
    }
    exit;
}

var _all_for_fx = get_tous_acteurs();
for (var _fx_i = 0; _fx_i < array_length(_all_for_fx); _fx_i++) {
    step_talent_fx_on_actor(_all_for_fx[_fx_i].acteur);
}

if (tours_fini) {
    show_debug_message("--- TOURS FINI : Lancement résolution ---");
    resolve_turn();
}

switch (etat_combat) {
    
    case "RESOLVING":
        if (array_length(talent_actions_queue) > 0) {
            current_action = array_shift(talent_actions_queue);
            current_text = current_action.text;

            var _target = current_action.target;
            if (instance_exists(_target)) {
                start_talent_fx_on_actor(_target, current_action.sprite_index, current_action.fx_timer);
                var _shake = variable_instance_exists(_target, "vfx_shake") ? _target.vfx_shake : 0;
                _target.vfx_shake = min(24, _shake + 6);
            }

            etat_combat = "ANIM_TALENT";
            timer_resolution = current_action.pause_frames / global.animation_speed;
            break;
        }

        if (array_length(actions_queue) == 0) {
            // --- FIN DE TOUR : Mort des ressuscités ---
            var _tous = get_tous_acteurs();
            for (var i = 0; i < array_length(_tous); i++) {
                var _c = _tous[i].acteur;
                if (instance_exists(_c) && variable_instance_exists(_c, "is_temp_revive") && _c.is_temp_revive) {
                    _c.hp = 0;
                    _c.is_temp_revive = false;
                    show_debug_message("--- BALLADE DES MORTS : Fin de l'effet pour " + string(_c.name));
                }
            }

            current_action = noone;
            current_text = "";

            // --- Condition de victoire / défaite (KO d'un dresseur) ---
            // (on préserve un résultat déjà posé, ex: "capture")
            if (combat_resultat == "") combat_resultat = combat_check_fin();
            if (combat_resultat != "") {
                etat_combat = "FIN";
                break;
            }

            // --- Remplace les créatures actives KO par des réservistes vivantes ---
            combat_remplacer_ko();

            etat_combat = "PLANNING";
            combat.activer();
            break;
        }
        
        current_action = array_shift(actions_queue);
        show_debug_message("Action en cours : " + current_action.type_action + " (Reste " + string(array_length(actions_queue)) + ")");

        if (!instance_exists(current_action.acteur) || current_action.acteur.hp <= 0) {
            break; 
        }
        
        // Reset offsets visuels pour le nouvel acteur
        current_action.acteur.x_offset = 0;
        current_action.acteur.y_offset = 0;
        
        var _nom = obj_combat.langue_get(current_action.acteur.name);
        if (current_action.type_action == "capacite") {
            current_text = _nom + " utilise [" + obj_combat.langue_get(current_action.data.move.nom) + "] !";
            etat_combat = "ANIM_START";
            timer_resolution = 45 / global.animation_speed;
        } else if (current_action.type_action == "deplacement") {
            current_text = _nom + " se déplace...";
            etat_combat = "ANIM_MOVE_SIMPLE";
            timer_resolution = 45 / global.animation_speed;
            
            // Calcul cible pour déplacement simple
            var _p_orig = get_pos_terrain_case(current_action.acteur.case_, current_action.acteur.slot_visual, display_get_gui_width(), display_get_gui_height());
            var _p_dest = get_pos_terrain_case(current_action.data, current_action.acteur.slot_visual, display_get_gui_width(), display_get_gui_height());
            target_x_offset = _p_dest.x - _p_orig.x;
            target_y_offset = _p_dest.y - _p_orig.y;
        } else if (current_action.type_action == "switch") {
            var _eq = (obj_combat.tour_actuel == "joueur") ? obj_combat.equipe_joueur : obj_combat.equipe_ennemi;
            var _in_creature = _eq.creatures[current_action.data.in_index];
            var _in_name = is_struct(_in_creature.name) ? (_in_creature.name[$ global.langue] ?? "???") : string(_in_creature.name);
            
            current_text = _nom + " se retire ! " + _in_name + " entre !";
            etat_combat = "ANIM_MOVE_SIMPLE"; 
            timer_resolution = 60 / global.animation_speed; // Un peu plus long pour laisser lire
            target_x_offset = 0; target_y_offset = 0;
        } else if (current_action.type_action == "capture") {
            current_text = _nom + " tente une capture !";
            etat_combat = "ANIM_MOVE_SIMPLE"; // pas de déplacement, juste la bannière + pause
            timer_resolution = 60 / global.animation_speed;
            target_x_offset = 0; target_y_offset = 0;
        }
        break;

    case "ANIM_START":
        timer_resolution -= 1;
        if (timer_resolution <= 0) {
            var _acteur = current_action.acteur;
            var _cibles = current_action.data.cibles;
            
            var _tx = 0; var _ty = 0;
            var _found = 0;
            for (var i = 0; i < array_length(_cibles); i++) {
                if (instance_exists(_cibles[i])) {
                    var _p = get_pos_terrain_case(_cibles[i].case_, _cibles[i].slot_visual, display_get_gui_width(), display_get_gui_height());
                    _tx += _p.x; _ty += _p.y; _found++;
                }
            }
            if (_found > 0) { _tx /= _found; _ty /= _found; }
            else { _tx = display_get_gui_width()/2; _ty = display_get_gui_height()/2; }
            
            var _p_orig = get_pos_terrain_case(_acteur.case_, _acteur.slot_visual, display_get_gui_width(), display_get_gui_height());
            var _dist_stop = (array_length(_cibles) == 1) ? 80 : 0;
            var _dir = (_tx > _p_orig.x) ? -1 : 1; 
            
            target_x_offset = (_tx + (_dir * _dist_stop)) - _p_orig.x;
            target_y_offset = _ty - _p_orig.y;
            
            etat_combat = "ANIM_DASH";
            timer_resolution = 12 / global.animation_speed;
        }
        break;

    case "ANIM_DASH":
        var _acteur = current_action.acteur;
        _acteur.x_offset = lerp(_acteur.x_offset, target_x_offset, 0.25 * global.animation_speed);
        _acteur.y_offset = lerp(_acteur.y_offset, target_y_offset, 0.25 * global.animation_speed);
        
        timer_resolution -= 1;
        if (timer_resolution <= 0) {
            _acteur.x_offset = target_x_offset;
            _acteur.y_offset = target_y_offset;
            apply_action_logic(current_action);
            
            if (current_action.type_action == "capacite") {
                var _cbs = current_action.data.cibles;
                for(var i=0; i<array_length(_cbs); i++) { if (instance_exists(_cbs[i])) _cbs[i].vfx_shake = 12; }
            }
            
            etat_combat = "ANIM_HIT";
            timer_resolution = 25 / global.animation_speed;
        }
        break;

    case "ANIM_HIT":
        timer_resolution -= 1;
        if (timer_resolution <= 0) {
            etat_combat = "ANIM_RETURN";
        }
        break;

    case "ANIM_RETURN":
        var _acteur = current_action.acteur;
        _acteur.x_offset = lerp(_acteur.x_offset, 0, 0.15 * global.animation_speed);
        _acteur.y_offset = lerp(_acteur.y_offset, 0, 0.15 * global.animation_speed);
        
        if (point_distance(_acteur.x_offset, _acteur.y_offset, 0, 0) < 3) {
            _acteur.x_offset = 0; _acteur.y_offset = 0;
            etat_combat = "RESOLVING";
        }
        break;

    case "ANIM_MOVE_SIMPLE":
        var _acteur = current_action.acteur;
        _acteur.x_offset = lerp(_acteur.x_offset, target_x_offset, 0.1 * global.animation_speed);
        _acteur.y_offset = lerp(_acteur.y_offset, target_y_offset, 0.1 * global.animation_speed);
        
        timer_resolution -= 1;
        if (timer_resolution <= 0) {
            apply_action_logic(current_action);
            // On téléporte physiquement l'acteur mais on reset l'offset pour qu'il reste là où il a glissé
            _acteur.x_offset = 0; _acteur.y_offset = 0;
            etat_combat = "RESOLVING";
        }
        break;

    case "ANIM_TALENT":
        timer_resolution -= 1;
        if (timer_resolution <= 0) {
            etat_combat = "RESOLVING";
        }
        break;
}