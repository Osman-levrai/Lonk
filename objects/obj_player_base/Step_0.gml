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
	if(!switch_mode && InputCheck(INPUT_VERB.SWITCH) && switch_cooldown <=0){

		with (obj_lien) {
			if(other.au_debut){
				fusee_direction = 1;
				fusee_progress = 0;
			} else{
				fusee_direction = -1;
				fusee_progress = nb_segments;
			}
		    
		    fusee_active = true;
			fusee_speed = fusee_speed_initial;
		}
		ds_list_clear(mouvements_enregistres);
		ds_list_clear(actions_enregistrees);
		keySwitch = false;
		switch_mode = true;
		initier_ombre();
		record = true;
		mon_viseur.visible = false;
		combo.index = 0
		actuel = false;
		record_start_x = x;
		record_start_y = y;
		record_origin_x = x;
		record_origin_y = y;
		ds_list_clear(positions_ombre);
	} 
	if(switch_cooldown >0){switch_cooldown --;}
	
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
				mon_viseur.deplacement_viseur()
			}else{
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
        play_step_counter = 0; // Reset (bien que non utilisé avec cette méthode, c'est propre)
    }
} 
else if (!actuel && state != "ATTACK" && hit_timer<=0 && objCombat_tactical.mob_peut_bouger && !play && !record && mode_ia) {
	// ... (Code IA inchangé) ...
	coop_ally = mere;
    coop_target = scr_get_nearest_enemy(1000);
	mp_grid_clear_all(grid);

    for(var i =0; i < array_length(obj_collision_parent); i++){
		mp_grid_add_instances(grid, obj_collision_parent[i], false);
	}

    coop_repath_timer--;
    if (coop_repath_timer <= 0) {
        coop_following = false;
        coop_repath_timer = coop_repath_delay;
    }
    if (coop_state == "CHASE" && coop_target != noone) {
		dist = point_distance(x, y, coop_target.x, coop_target.y);
		if(dist > coop_spacing_attack){
		    if (mp_grid_path(grid, path, x, bbox_bottom - 1, coop_target.x, coop_target.y, true)) {
		        path_start(path, vitesse_max, path_action_stop, false);
		        following_path = true;
		    }
		} else{path_end();}
	}

	if (coop_state == "FLEE" && coop_target != noone) {

	    dist = point_distance(x, y, coop_target.x, coop_target.y);

	    if (path_index == -1) {

	        if (dist > coop_spacing_defense) {
				dist = point_distance(x, y, coop_ally.x, coop_ally.y);
				if(dist > coop_zone_autour){
		            if (mp_grid_path(grid, path, x, bbox_bottom - 1, coop_ally.x, coop_ally.y, true)) {
		                path_start(path, vitesse_max / 1.2, path_action_stop, false);
		            }
				}else{path_end()}

	        } else {

	            var flee = scr_find_best_flee_point(coop_target, mere, coop_spacing_defense);

	            if (mp_grid_path(grid, path, x, bbox_bottom - 1, flee[0], flee[1], true)) {
	                path_start(path, vitesse_max, path_action_stop, false);
	            }
	        }
	    }
	} else{
		if(dist > coop_zone_autour){
			if (mp_grid_path(grid, path, x, bbox_bottom - 1, coop_ally.x, coop_ally.y, true)) {
			    path_start(path, vitesse_max / 1.2, path_action_stop, false);
			}
		}else{path_end()}
	}


	if (coop_state == "CONTROL" || coop_state == "GUARD") {
	    path_end();
	    coop_following = false;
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