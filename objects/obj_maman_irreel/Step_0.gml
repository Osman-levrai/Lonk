event_inherited();
// Distance actuelle

	
	var keyShield = keyboard_check_pressed(shield);
	var keySwitch = keyboard_check(vk_tab);
	var dx = mere.x - x;
	var dy = mere.y - y;
	var dist = point_distance(x, y, mere.x, mere.y);
	// Si on dépasse la longueur max de la corde

if(state ==  "ATTACK"){
	if(arme == "attaque"){
		combo.auto_combo()
	}
	else if(arme == "pinceau"){
		obj_paint_controller.scr_create_paint_hitboxs(id)
		state="IDLE";
		vitesse = vitesse_max;
		sprite_index = sprite_inital;
	}
	
}
if(state ==  "GRAB"){
		 // === Création de la hitbox ==
		scr_create_grab(list_grab, x+ last_dir_x * 10,  y+ last_dir_y *10);
		image_index_precedent = image_index;
		if(image_index >= image_number-1){
			state="IDLE";
			
			sprite_index = sprite_inital;
		}
	}
	if(state ==  "THROW"){
	    var _h_input = InputCheck(INPUT_VERB.RIGHT) - InputCheck(INPUT_VERB.LEFT);
	    var _v_input = InputCheck(INPUT_VERB.DOWN)  - InputCheck(INPUT_VERB.UP);
		sprite_index = sprite_choix_throw;
	    if (_h_input != 0 || _v_input != 0) {
        
	        var _throw_dir = point_direction(0, 0, _h_input, _v_input);
			if(InputCheck(INPUT_VERB.GRAB)){
		        scr_throw(3, 10, 5, _throw_dir,40, attrape);
				attrape = noone;
				vitesse = vitesse_max;
				sprite_index = sprite_initial;
				state = "IDLE";
				
			}
	    }
	}

	if(attack_timer>0){attack_timer --;}
if(actuel){
	path_end();

	if(attrape){
		state = "THROW";
		attrape.x = x;
		attrape.y = y;
		vitesse = 0;
	}
	if(keyboard_check_pressed(change)&& point_distance(x, y, mere.x, mere.y) < 20 ){
		//mere.actuel = ! mere.actuel;
	} 
	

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
			ds_list_clear(mere.actions_enregistrees); // Ajouté
		
	    } 
	}
	if(!InputCheck(INPUT_VERB.GRAB) && (!mere.record && !mere.play)){
		actuel = true;
	}
	if(!switch_mode && InputCheck(INPUT_VERB.SWITCH) && switch_cooldown <=0){
		with (obj_lien) {
		    fusee_direction = -1;
		    fusee_progress = nb_segments;
		    fusee_active = true;
			fusee_speed = fusee_speed_initial;
		}
		ds_list_clear(mouvements_enregistres);
		ds_list_clear(actions_enregistrees); // Ajouté
		keySwitch = false;
		switch_mode = true;
		initier_ombre();
		record = true;
		actuel = false;
		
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
		if (InputCheck(INPUT_VERB.GRAB)) {
			state = "GRAB";
			array_push(historique_option, state);
			image_index = 0;
		    sprite_index = sprite_grab;

		}
		if(keyShield ){
			shield_obj.activer_shield();
			if(shield_obj.visible){
				array_push(historique_option, state);
			}
		}
		
		// === DASH SYSTEM ===
		if (!is_dashing) {
			if (dash_cooldown_timer > 0) dash_cooldown_timer--;

			// Déclenchement du dash
			if (keyboard_check_pressed(vk_shift) && dash_cooldown_timer <= 0) {
			    is_dashing = true;
			    dash_timer = dash_time;
			    dash_cooldown_timer = dash_cooldown;
			
			    // Direction du dash
			    var dash_dir;
        
			    dash_dir = point_direction(0, 0, last_dir_x, last_dir_y);

			    // Application instantanée de la vitesse du dash
			    vx = lengthdir_x(dash_speed, dash_dir);
			    vy = lengthdir_y(dash_speed, dash_dir);
				array_push(historique_option, "DASH");
			}
		} else {
			// Tant que le dash est actif
			dash_timer--;
    
			// On garde la vitesse, pas de friction
			if (dash_timer <= 0) {
			    is_dashing = false;
			}
		}
	}
	
	
} else if (!record){
	cooldown_speed_switch_timer = cooldown_speed_switch;
}

if (record) {
	
	if(room_speed != DefaultRoomSpeed){
		if(obj_lien.fusee_speed < obj_lien.fusee_speed_initial* RALENTISSEMENT){
			obj_lien.fusee_speed = obj_lien.fusee_speed_initial * RALENTISSEMENT;
		}
		cooldown_speed_switch_timer -= 1 * RALENTISSEMENT;
		var ombre_vitesse = speedOmbre * RALENTISSEMENT;
		
	} else{
		cooldown_speed_switch_timer --;
		var ombre_vitesse = speedOmbre;
		if(obj_lien.fusee_speed < obj_lien.fusee_speed_initial){
			obj_lien.fusee_speed = obj_lien.fusee_speed_initial;
		}
		
	}
	if(InputCheck(INPUT_VERB.SWITCH) && cooldown_speed_switch_timer <=0){
		
		if(room_speed < 60){
			obj_lien.fusee_speed *= RALENTISSEMENT; 
		} else{obj_lien.fusee_speed = 0.6;}
		
		cooldown_speed_switch_timer = cooldown_speed_switch;
		
	}
	// Déplace le personnage et stocke la nouvelle position
	ombre.visible = true;
	var _dx = 0;
	var _dy = 0;
	if (InputCheck(INPUT_VERB.LEFT))  _dx -= 1;
	if (InputCheck(INPUT_VERB.RIGHT)) _dx += 1;
	if (InputCheck(INPUT_VERB.UP))    _dy -= 1;
	if (InputCheck(INPUT_VERB.DOWN))  _dy += 1;
	ombre.x += _dx * ombre_vitesse;
	ombre.y += _dy* ombre_vitesse;
	
	// --- DETECTION DE L'ACTION EN COURS ---
	var _current_action = "NONE";
	if (keyboard_check_pressed(vk_shift)) _current_action = "DASH";
	else if (InputCheck(INPUT_VERB.ATTACK)) _current_action = "ATTACK";
	else if (InputCheck(INPUT_VERB.GRAB)) _current_action = "GRAB";
	else if (keyShield) _current_action = "SHIELD";

	var time_factor = DefaultRoomSpeed / room_speed;
	record_time_accumulator += time_factor;

	while (record_time_accumulator >= 1) {
	    ds_list_add(mouvements_enregistres, _dx, _dy);
		ds_list_add(actions_enregistrees, _current_action); // On enregistre le string

	    temps_ecoule++;
	    record_time_accumulator -= 1;
	}

}

// --- PARTIE RELECTURE ---
else if (play && !actuel) {

    ombre.visible = false;
    var n = max(1, round(speedOmbre / vitesse_max));

    // Tant qu'il reste des mouvements
    if ((temps_ecoule * 2) < ds_list_size(mouvements_enregistres)) {

        // Lire dx dy
        var _dx = ds_list_find_value(mouvements_enregistres, temps_ecoule * 2);
        var _dy = ds_list_find_value(mouvements_enregistres, temps_ecoule * 2 + 1);
		
		// Lire l'action (1 string par temps_ecoule)
		var _action_lue = ds_list_find_value(actions_enregistrees, temps_ecoule);

        // Le fantôme avance
        move_with_collision(_dx * vitesse_max, _dy * vitesse_max)
        
		// --- EXECUTION DE L'ACTION LUE ---
		if(state == "IDLE"){
			if(_action_lue == "ATTACK"){
				attack_timer = attack_cooldown;
				state = "ATTACK";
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
		}

        play_step_counter++;

        if (play_step_counter >= n) {
            play_step_counter = 0;
            temps_ecoule++; 
        }

    } else {
        play = false;
        temps_ecoule = 0;
        play_step_counter = 0;
    }
} else if (!actuel && hit_timer<=0 && objCombat_tactical.mob_peut_bouger && !play && !record) {
	coop_ally = mere;
    coop_target = scr_get_nearest_enemy(1000);


    coop_repath_timer--;
    if (coop_repath_timer <= 0) {
        coop_following = false;
        coop_repath_timer = coop_repath_delay;
    }
    if (coop_state == "CHASE" && coop_target != noone) {

	    if (!coop_following) {
	        if (mp_grid_path(grid, coop_path, x, y, coop_target.x, coop_target.y, true)) {
	            var px = path_get_point_x(coop_path, 1);
			var py = path_get_point_y(coop_path, 1);

			var dir = point_direction(x, y, px, py);

			vx = lerp(vx, lengthdir_x(vitesse_max, dir), 0.3);
			vy = lerp(vy, lengthdir_y(vitesse_max, dir), 0.3);
	        }
	    }
	}
	if (coop_state == "FLEE" && coop_target != noone) {
	    dist = point_distance(x, y, coop_target.x, coop_target.y);

	    if (dist > coop_spacing_defense) {

	        if (mp_grid_path(grid, coop_path, x, y, mere.x, mere.y, true)) {

	            var px = path_get_point_x(coop_path, 1);
	            var py = path_get_point_y(coop_path, 1);

	            var dir = point_direction(x, y, px, py);

	            vx = lerp(vx, lengthdir_x(vitesse_max * 0.8, dir), 0.2);
	            vy = lerp(vy, lengthdir_y(vitesse_max * 0.8, dir), 0.2);
	        }

	    }
	    else {
			var flee = scr_find_best_flee_point(coop_target, mere, coop_spacing_defense);

			if (mp_grid_path(grid, coop_path, x, y, flee[0], flee[1], true)) {

				var px = path_get_point_x(coop_path, 1);
				var py = path_get_point_y(coop_path, 1);

				var dir = point_direction(x, y, px, py);

				vx = lerp(vx, lengthdir_x(vitesse_max, dir), 0.3);
				vy = lerp(vy, lengthdir_y(vitesse_max, dir), 0.3);
			}
	    }
	}

	if (coop_state == "CONTROL" || coop_state == "GUARD") {
	    path_end();
	    coop_following = false;
	}
	move_with_collision(vx, vy)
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
	temps_ecoule = 0;
	obj_lien.fusee_speed = obj_lien.fusee_speed_initial;
		
}