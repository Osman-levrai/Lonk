// Inherit the parent event
event_inherited();
if (global.game_paused) exit;
	
var keyShield = InputCheck(INPUT_VERB.SHIELD)
var keySwitch = keyboard_check(vk_tab);
var dx = mere.x - x;
var dy = mere.y - y;
var dist = point_distance(x, y, mere.x, mere.y);

// === GESTION DES ÉTATS SPÉCIAUX (GRAB / THROW) ===
if(state ==  "GRAB"){
		 // === Création de la hitbox ==
		scr_create_grab(list_grab, x+ last_dir_x * 10,  y+ last_dir_y *10);
		image_index_precedent = image_index;
		if(image_index >= image_number-1){
			state="IDLE";
			sprite_index = sprite_inital;
		}
	}
	if(state ==  "THROW"){
	    var _h_input = InputCheck(INPUT_VERB.RIGHT) - InputCheck(INPUT_VERB.LEFT);
	    var _v_input = InputCheck(INPUT_VERB.DOWN)  - InputCheck(INPUT_VERB.UP);
		sprite_index = sprite_choix_throw;
	    if (_h_input != 0 || _v_input != 0) {
        
	        var _throw_dir = point_direction(0, 0, _h_input, _v_input);
			if(InputReleased(INPUT_VERB.GRAB)){
		        scr_throw(3, 10, 5, _throw_dir,40, attrape);
				attrape = noone;
				vitesse = vitesse_max;
				sprite_index = sprite_initial;
				state = "IDLE";
				alarm[0] = cooldown_grab
				peut_grab = false
			}
	    }
	}

	if(attack_timer>0){attack_timer --;}

// ============================================================
// 1. JOUEUR ACTUEL
// ============================================================
if(actuel){
	path_end();
	obj_lien.speed_factor = 1
	if(attrape){
		state = "THROW";
		attrape.x = x;
		attrape.y = y;
		vitesse = 0;
	}
	//Instruction
	if(InputCheck(INPUT_VERB.INSTRUCTION)){
		path_end();
		mere.instruction.actif = true;
		exit;
	} else{mere.instruction.actif = false;}
	
	// Affichage Viseur / Arme
	if(viseur_activer){
		mon_viseur.update_position();
		mon_viseur.shoot_arme.visible = false;
	} else{mon_viseur.visible = false;mon_viseur.shoot_arme.visible = false;}

	if (dist > distanceMax * 5&& !keyboard_check(change)&& !InputCheck(INPUT_VERB.GRAB)) {
	    x = mere.x - lengthdir_x(distanceMax, point_direction(mere.x, mere.y, x, y));
	    y = mere.y - lengthdir_y(distanceMax, point_direction(mere.x, mere.y, x, y));
	    vx = 0;
	    vy = 0;
	} 
	
	if (keyboard_check_pressed(maman_moov)) {
	    // Si on n'enregistre ni ne rejoue
	    if (!mere.record && !mere.play) {
	        // Commence l'enregistrement
			actuel = false;
	        mere.record = true;
	        mere.temps_ecoule = 0;
			mere.initier_ombre();

	        // On vide les listes
	        ds_list_clear(mere.mouvements_enregistres); 
			ds_list_clear(mere.actions_enregistrees); 
	    } 
	}
	if(!InputReleased(INPUT_VERB.GRAB) && (!mere.record && !mere.play)){
		actuel = true;
	}
	// ============================================================
// 2. MASTER SWITCH (Gère Normal ET Spécial)
// ============================================================
if (!switch_mode && InputCheck(INPUT_VERB.SWITCH) && switch_cooldown <= 0) {
    
    // On regarde si la Mère (qui est inactive) est en combo mode
    // (Note: Si ce code est dans obj_fils, on check 'mere'. Si c'est un code parent, adapte 'mere' par 'other_player')
    var _is_special = false;
    
    if (instance_exists(mere)) {
        if (mere.combo_mode == true) {
            _is_special = true;
        }
    }

    // --- LANCEMENT DE LA FUSÉE ---
    with (obj_lien) {
        if (other.au_debut) {
            fusee_direction = 1;
            fusee_progress = 0;
        } else {
            fusee_direction = -1;
            fusee_progress = nb_segments;
        }
        
        fusee_active = true;
        
        if (_is_special) {
            fusee_speed = fusee_speed_initial *4; 
            is_special_switch = true;    
			show_debug_message("SWITCH SPECIAL")
			
        } else {
			show_debug_message("Pas switch")
            fusee_speed = fusee_speed_initial;       
            is_special_switch = false;
        }
    }
    
    
    ds_list_clear(mouvements_enregistres);
    ds_list_clear(actions_enregistrees);
    keySwitch = false;
    switch_mode = true;
    
    // On passe en mode Record
    initier_ombre();
    record = true;
    mon_viseur.visible = false;
    combo.index = 0;
    actuel = false;
    
    record_start_x = x;
    record_start_y = y;
    record_origin_x = x;
    record_origin_y = y;
    ds_list_clear(positions_ombre);
}

if (switch_cooldown > 0) { switch_cooldown--; }
	
	//Action faisable si iddle
	if(state == "IDLE"){
		if (InputCheck(INPUT_VERB.ATTACK) && attack_timer <= 0 ) {
		    attack_timer = attack_cooldown;
			state = "ATTACK";
			array_push(historique_option, state);
			image_index = 0;
			
		}
		if (InputCheck(INPUT_VERB.SPECIAL) && attack_timer <= 0 ) {
		    attack_timer = attack_cooldown;
			state = "SPECIAL";
			array_push(historique_option, state);
			image_index = 0;
			
		}
		if (InputReleased(INPUT_VERB.GRAB) && peut_grab) {
			state = "GRAB";
			array_push(historique_option, state);
			image_index = 0;
		    sprite_index = sprite_grab;

		}
		if(keyShield ){
			if(viseur_activer){
				entrain_viser = true;
				mon_viseur.deplacement_viseur()
			}else{
				entrain_viser = false;
				shield_obj.activer_shield();
				if(shield_obj.visible){
					array_push(historique_option, state);
				}
			}
		}else if(viseur_activer){mon_viseur.revenir_position_base(); vitesse = vitesse_max; entrain_viser = false; }
		
		// === DASH SYSTEM ===
		if (!is_dashing) {
			if (dash_cooldown_timer > 0) dash_cooldown_timer--;

			if (InputCheck(INPUT_VERB.DASH)&& dash_cooldown_timer <= 0) {
				show_debug_message("test")
			    is_dashing = true;
			    dash_timer = dash_time;
			    dash_cooldown_timer = dash_cooldown;
			    var dash_dir;
			    dash_dir = point_direction(0, 0, last_dir_x, last_dir_y);
			    vx = lengthdir_x(dash_speed, dash_dir);
			    vy = lengthdir_y(dash_speed, dash_dir);
				array_push(historique_option, "DASH");
			}
		} else {
			dash_timer--;
			move_with_collision(vx, vy)
			if (dash_timer <= 0) {
			    is_dashing = false;
			}
		}
	}
	
	
} else if (!record){
	cooldown_speed_switch_timer = cooldown_speed_switch;
}

// ============================================================
// 2. RECORD MODE
// ============================================================
if (record) {
    
    var px = ombre.x;
    var py = ombre.y;

    // --- Gestion de la vitesse (Ralenti/Accéléré) ---
    if(room_speed != DefaultRoomSpeed){
        if(obj_lien.fusee_speed < obj_lien.fusee_speed_initial * RALENTISSEMENT){
            obj_lien.fusee_speed = obj_lien.fusee_speed_initial * RALENTISSEMENT;
        }
        cooldown_speed_switch_timer -= 1 * RALENTISSEMENT;
        var ombre_vitesse = speedOmbre * RALENTISSEMENT;
        
    } else {
        cooldown_speed_switch_timer --;
        var ombre_vitesse = speedOmbre;
        if(obj_lien.fusee_speed < obj_lien.fusee_speed_initial){
            obj_lien.fusee_speed = obj_lien.fusee_speed_initial;
        }
    }

    if(InputCheck(INPUT_VERB.SWITCH) && cooldown_speed_switch_timer <= 0){
        if(room_speed < 60){
            obj_lien.fusee_speed *= RALENTISSEMENT; 
        } else {
            obj_lien.fusee_speed *= 1.5;
        }
        cooldown_speed_switch_timer = cooldown_speed_switch;
    }

    // --- Inputs de mouvement ---
    ombre.visible = true;
    var _dx = 0;
    var _dy = 0;
    obj_lien.speed_factor = ombre_vitesse / vitesse_max;
	ombre.image_speed = ombre_vitesse/vitesse_max
    
    // --- DETECTION DE L'ACTION EN COURS ---
    _current_action = "NONE";
    if (keyboard_check_pressed(vk_shift)) _current_action = "DASH";
    else if (InputCheck(INPUT_VERB.ATTACK)) _current_action = "ATTACK";
	else if (InputCheck(INPUT_VERB.SPECIAL)) _current_action = "SPECIAL";
    else if (InputReleased(INPUT_VERB.GRAB)&& peut_grab) _current_action = "GRAB";
    if (keyShield){
		if(viseur_activer){
				mon_viseur.deplacement_viseur()
		}else{
			_current_action = "SHIELD"
		}
	}else if(viseur_activer){mon_viseur.revenir_position_base(); vitesse = vitesse_max; entrain_viser = false; }
	

    if(_current_action == "ATTACK" && arme == "attaque"){
        // Logique d'attaque spécifique si besoin
    } else {
        // ============================================================
        // FIX: APPLICATION DE LA TENSION SUR L'OMBRE
        // ============================================================
        var move_x = ombre._dx * ombre_vitesse;
        var move_y = ombre._dy * ombre_vitesse;

        var anchor = (id == obj_lien.fils) ? obj_lien.mere : obj_lien.fils;
        var dist_ombre = point_distance(ombre.x, ombre.y, anchor.x, anchor.y);
        var dist_max = obj_lien.longueur_max_lien; // Récupère la variable du lien
        var dist_activation = dist_max * 0.9;      // Zone de tension (90%)

        if (dist_ombre > dist_activation) {
            var dir_vers_anchor = point_direction(ombre.x, ombre.y, anchor.x, anchor.y);
            var depassement = dist_ombre - dist_activation;
            var force_pull = depassement * 0.2; 
            move_x += lengthdir_x(force_pull, dir_vers_anchor);
            move_y += lengthdir_y(force_pull, dir_vers_anchor);
        }

        move_object_with_collision(ombre, move_x, move_y);
    }

    // --- Enregistrement des données ---
    var rx = ombre.x - record_start_x;
    var ry = ombre.y - record_start_y;
    
    var time_factor = DefaultRoomSpeed / room_speed;
    record_time_accumulator += time_factor;

    while (record_time_accumulator >= 1) {
        ds_list_add(positions_ombre, rx, ry);
        ds_list_add(mouvements_enregistres, ombre._dx, ombre._dy);
        ds_list_add(actions_enregistrees, _current_action);

        temps_ecoule++;
        record_time_accumulator -= 1;
    }
}

// ============================================================
// 3. PARTIE RELECTURE (PLAY) - CORRIGÉE
// ============================================================
else if (play && !actuel ) {
	obj_lien.speed_factor = 1;
	
	// On ne calcule plus 'n' ici. On utilise traj_speed si besoin pour autre chose,
	// mais la synchro se fera avec l'accumulateur.
	traj_speed = vitesse_max / speedOmbre;

    // Tant qu'il reste des mouvements
    if ((temps_ecoule * 2) < ds_list_size(mouvements_enregistres)) {

        // Lire dx dy
        mx = ds_list_find_value(mouvements_enregistres, temps_ecoule * 2) * vitesse_max;
        my = ds_list_find_value(mouvements_enregistres, temps_ecoule * 2 + 1) * vitesse_max;
		
		// Lire l'action
		_action_lue = ds_list_find_value(actions_enregistrees, temps_ecoule);
			
		// --- EXECUTION DE L'ACTION LUE ---
		if(state == "IDLE"){
			if(_action_lue == "ATTACK"){
				attack_timer = attack_cooldown;
				state = "ATTACK";
				image_index = 0;
			}
			else if(_action_lue == "SPECIAL"){
				attack_timer = attack_cooldown;
				state = "SPECIAL";
				image_index = 0;
			}
			else if(_action_lue == "SHIELD"){
				shield_obj.activer_shield();
			}
			else if(_action_lue == "GRAB"){
				state = "GRAB";
				image_index = 0;
				sprite_index = sprite_grab;
			}
			else if(_action_lue == "DASH" && !is_dashing){
				is_dashing = true;
				dash_timer = dash_time;
				var dash_dir = point_direction(0, 0, last_dir_x, last_dir_y);
				vx = lengthdir_x(dash_speed, dash_dir);
				vy = lengthdir_y(dash_speed, dash_dir);
			}
			else{
				// Le fantôme avance
				move_with_collision(mx, my)
				if(mx != 0){
					last_dir_x = mx
				}
				if(my != 0){
					last_dir_y = my
				}
			}
		} else if(arme == "pinceau"){
			move_with_collision(mx, my)
			if(mx != 0){
				last_dir_x = mx
			}
			if(my != 0){
				last_dir_y = my
			}
		}

		// --- NOUVELLE LOGIQUE DE TEMPS (ACCUMULATEUR) ---
		// On ajoute notre vitesse actuelle à l'accumulateur
		play_step_accumulator += vitesse_max;
		
		// Tant qu'on a parcouru assez de "distance" pour valider un enregistrement de l'ombre
		while (play_step_accumulator >= speedOmbre) {
			// On consomme la distance équivalente à une frame de l'ombre
			play_step_accumulator -= speedOmbre;
			// On passe à l'instruction suivante
			temps_ecoule++;
		}

    } else {
		state = "IDLE"
        play = false;
        temps_ecoule = 0;
        play_step_counter = 0;
    }
} 
else if (!actuel && state != "ATTACK" && hit_timer<=0 && objCombat_tactical.mob_peut_bouger && !play && !record && mode_ia) {
    
    // 1. DÉFINITION DES CIBLES
    coop_ally = mere;
    coop_target = scr_get_nearest_enemy(250);

    // 2. LOGIQUE DE RECALCUL INTELLIGENT
    // On détermine quelle est la cible prioritaire du mouvement actuel pour vérifier si elle a bougé
    var _dest_x = x;
    var _dest_y = y;
    
    // On devine où l'IA veut aller selon son état
    if (coop_state == "CHASE" || coop_state == "OFFENSIVE") && (coop_target != noone) {
        _dest_x = coop_target.x; _dest_y = coop_target.y;
    } 
    else if (coop_state == "CONTROL" && coop_target != noone) {
        // Pour le control, la cible bouge tout le temps, on force la mise à jour souvent
        _dest_x = coop_target.x; _dest_y = coop_target.y;
    }
    else {
        _dest_x = coop_ally.x; _dest_y = coop_ally.y;
    }

    var _dist_moved = point_distance(last_target_x, last_target_y, _dest_x, _dest_y);
    if (_dist_moved > 32) {
        force_repath = true;
    }


    coop_repath_timer--;
    
    // 3. MISE À JOUR DU CHEMIN (Seulement si nécessaire ou Timer écoulé)
    if (coop_repath_timer <= 0 || force_repath) {
        
        // Reset des triggers
        coop_repath_timer = 10; // On garde un timer court (10 frames = 0.16s)
        force_repath = false;
        
        // Sauvegarde de la position pour la prochaine fois
        last_target_x = _dest_x;
        last_target_y = _dest_y;

        // On ne met à jour la grille QUE quand on calcule le chemin (Gros gain de performance)
        mp_grid_clear_all(grid);
        for(var i = 0; i < array_length(obj_collision_parent); i++){
            mp_grid_add_instances(grid, obj_collision_parent[i], false);
        }
        
        // On indique qu'on est prêt à chercher un chemin
        coop_following = false; 
    }


    // ============================================================
    // A. ÉTAT OFFENSIF (AGRESSIF & RÉACTIF)
    // ============================================================
    if (coop_state == "OFFENSIVE" && coop_target != noone) {
        var dist_enemy = point_distance(x, y, coop_target.x, coop_target.y);
        var range_attack = 40; 

        if (dist_enemy <= range_attack) {
            path_end(); 
            var _dir = point_direction(x, y, coop_target.x, coop_target.y);
            last_dir_x = lengthdir_x(1, _dir);
            last_dir_y = lengthdir_y(1, _dir);

            if (attack_timer <= 0) {
                state = "ATTACK";
                image_index = 0;
                attack_timer = attack_cooldown;
                array_push(historique_option, "ATTACK_AI");
            }
        } 
        else {
            // Si le chemin n'existe pas ou doit être mis à jour
            if (!coop_following || coop_repath_timer == 10) {
                if (mp_grid_path(grid, path, x, bbox_bottom - 1, coop_target.x, coop_target.y, true)) {
                    path_start(path, vitesse_max, path_action_stop, false);
                    coop_following = true;
                }
            }
        }
    }

    // ============================================================
    // B. ÉTAT CONTRÔLÉ (RÉACTIF)
    // ============================================================
    else if (coop_state == "CONTROL" && coop_target != noone) {
        var dist_enemy = point_distance(x, y, coop_target.x, coop_target.y);
        var ideal_dist = 120; 
        var margin = 20;

        // Calcul de la destination idéale une seule fois
        var target_x = x; 
        var target_y = y;
        var need_move = false;

        if (dist_enemy < ideal_dist - margin) {
            // Trop près : On recule
            var _dir_away = point_direction(coop_target.x, coop_target.y, x, y);
            target_x = x + lengthdir_x(60, _dir_away); // On vise un point plus loin pour éviter les micro-pas
            target_y = y + lengthdir_y(60, _dir_away);
            need_move = true;
        }
        else if (dist_enemy > ideal_dist + margin) {
            // Trop loin : On avance
            target_x = coop_target.x;
            target_y = coop_target.y;
            need_move = true;
        }

        if (need_move) {
            // Utilisation de mp_potential_step pour les petits ajustements (PLUS FLUIDE QUE LA GRID)
            // Si on est proche de la zone voulue, on évite le pathfinding lourd
            if (point_distance(x, y, target_x, target_y) < 60) {
                 mp_potential_step(target_x, target_y, vitesse_max, false);
            } else {
                // Sinon on utilise le pathfinding classique
                if (!coop_following || coop_repath_timer == 10) {
                    if (mp_grid_path(grid, path, x, bbox_bottom - 1, target_x, target_y, true)) {
                        path_start(path, vitesse_max, path_action_stop, false);
                        coop_following = true;
                    }
                }
            }
        } else {
            path_end();
            var _dir = point_direction(x, y, coop_target.x, coop_target.y);
            last_dir_x = lengthdir_x(1, _dir);
            last_dir_y = lengthdir_y(1, _dir);
        }
    }

    // ============================================================
    // C. ÉTAT FUITE (FLEE) - COMPROMIS
    // ============================================================
    else if (coop_state == "FLEE" && coop_target != noone) {
         // Même logique de pondération que vu précédemment...
         // [Insérer ici le code du bloc FLEE de la réponse précédente]
         // La logique "force_repath" au début du script va aussi corriger la latence ici.
         
         // Exemple simplifié pour intégration :
        var weight_flee = 1.5; 
        var dist_enemy = point_distance(x, y, coop_target.x, coop_target.y);
        
        // Recalcul du point de fuite
        var dir_flee_to_ally = point_direction(coop_target.x, coop_target.y, coop_ally.x, coop_ally.y);
        var tx = coop_ally.x + lengthdir_x(coop_zone_autour, dir_flee_to_ally);
        var ty = coop_ally.y + lengthdir_y(coop_zone_autour, dir_flee_to_ally);
        
        if (!coop_following || coop_repath_timer == 10) {
            if (mp_grid_path(grid, path, x, bbox_bottom - 1, tx, ty, true)) {
                path_start(path, vitesse_max, path_action_stop, false);
                coop_following = true;
            }
        }
    }
    
    // ============================================================
    // D. SUIVI PAR DÉFAUT
    // ============================================================
    else { 
        var dist_ally = point_distance(x, y, coop_ally.x, coop_ally.y);
        if(dist_ally > coop_zone_autour){
             if (!coop_following || coop_repath_timer == 10) {
                if (mp_grid_path(grid, path, x, bbox_bottom - 1, coop_ally.x, coop_ally.y, true)) {
                    path_start(path, vitesse_max, path_action_stop, false);
                    coop_following = true;
                }
             }
        } else {
            path_end();
        }
    }
} else if(!mode_ia){
	path_end();
	if(temps_instruction > 0){
		temps_instruction --;
		switch(choix){
			case "GAUCHE":
				if(deplacement_x == 0 && deplacement_y == 0){
					deplacement_x = mere.last_dir_x;
					deplacement_y = mere.last_dir_y
				}
				move_with_collision(deplacement_x * vitesse_max/1.5, deplacement_y * vitesse_max/1.5);				break;
			case "HAUT":
				coop_state = "FLEE";
				mode_ia = true;
				break;
			case "DROITE":
				attack_timer = attack_cooldown;
				if(state != "ATTACK"){
					state = "ATTACK";
					image_index = 0;
				}
				var target = scr_get_nearest_enemy(100);
				if(target){
					dir = point_direction(x, y, target.x, target.y);
				    last_dir_x = lengthdir_x(1, dir);
				    last_dir_y = lengthdir_y(1, dir);
				}
				choix = "";
				break;
		}
	} else{mode_ia = true;deplacement_x =0;deplacement_y = 0; state="IDLE";}
}

if(switch_mode && !obj_lien.fusee_active){
	room_speed = DefaultRoomSpeed;
	mere.actuel = true;
	mere.switch_cooldown = 20;
	mere.attack_cooldown = 0;
	mere.vitesse = mere.vitesse_max;
	mere.state = "IDLE";
	switch_mode = false;
	record = false;
	play = true;
	combo.index = 0
	traj_index = 0;
    ombre.visible = false;
	temps_ecoule = 0;
	obj_lien.fusee_speed = obj_lien.fusee_speed_initial;
	
	// --- INITIALISATION DE L'ACCUMULATEUR ---
	play_step_accumulator = 0; // Nouveau : Reset de l'accumulateur précis
}
if(!actuel && mere.actuel){
	var distance = point_direction(x, y, mere.x, mere.y)
	if(distance >= distance_combo_zone){
		var _margin = 10; 
		var _liste = ds_list_create();
		var _nb = collision_rectangle_list(bbox_left-_margin, bbox_top-_margin, bbox_right+_margin, bbox_bottom+_margin, obj_ennemie, false, true, _liste, false);
		if(_nb > 0){
			for(var i = 0; i < ds_list_size(_liste); i ++){
				var ennemie = _liste[| i];
				if(ennemie.hit_timer >0){
					combo_mode = true;
				}
				else{
					combo_mode = false;
				}
			}
		}else{
			combo_mode = false;
		}
		ds_list_destroy(_liste);
	
	}else{
		combo_mode = false;
	}
	
	
} else{
	combo_mode = false
}