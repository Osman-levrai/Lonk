event_inherited();
// Distance actuelle
	var _keyleft = keyboard_check(vk_left);
	var _keyright = keyboard_check(vk_right);
	
	var _keyup = keyboard_check(vk_up);
	
	var _keydown = keyboard_check(vk_down);
	
	var keyShield = keyboard_check_pressed(shield);
	var keySwitch = keyboard_check(vk_tab);
	var dx = mere.x - x;
	var dy = mere.y - y;
	var dist = point_distance(x, y, mere.x, mere.y);
	// Si on dépasse la longueur max de la corde
	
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

	        // On vide la liste des anciens mouvements
	        ds_list_clear(mere.mouvements_enregistres); 
		
	    } 
	}
	if(!InputCheck(INPUT_VERB.GRAB) && (!mere.record && !mere.play)){
		actuel = true;
	}
	if(!switch_mode && InputCheck(INPUT_VERB.SWITCH) && switch_cooldown <=0){
		with (obj_lien) {
		    fusee_direction = 1;
		    fusee_progress = 0;
		    fusee_active = true;
			fusee_speed = fusee_speed_initial;
		}
		ds_list_clear(mouvements_enregistres);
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
		   sprite_index = obj_test_ennemie_attack;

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
	if(state ==  "ATTACK"){
		 // === Création de la hitbox ==
		scr_create_hitboxs(list_hitbox_attack, x+ last_dir_x * 10,  y+ last_dir_y *10);
		image_index_precedent = image_index;
		vitesse = 0;
		if(image_index >= image_number-1){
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
} else if (!record){
	cooldown_speed_switch_timer = cooldown_speed_switch;
}

if (record) {
	
	//Si le jeu est en ralentit alors il faut augementer la vitesse du lien et la rapidité auquel on compte
	// le cooldown, on augemente le vitesse que si ça fait augementer la vitesse pour eviter de revenir
	// en arrière quand on skip pour aller plus vite dans le switch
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
	// Facteur de temps (ex: room_speed = 30 → facteur = 2)
	var time_factor = DefaultRoomSpeed / room_speed;

	// Accumulation du temps logique
	record_time_accumulator += time_factor;

	// On enregistre autant de fois que nécessaire
	while (record_time_accumulator >= 1) {

	    ds_list_add(
	        mouvements_enregistres,
	        _dx,
	        _dy
	    );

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

        // Le fantôme avance plus vite
        
        x += _dx * vitesse_max;
        y += _dy * vitesse_max;
        

        // --- TEMPO LENT : on n'avance le temps que toutes les n frames ---
        play_step_counter++;

        if (play_step_counter >= n) {
            play_step_counter = 0;
            temps_ecoule++;   // On passe à la prochaine instruction DU RECORD
        }

    } else {
        play = false;
        temps_ecoule = 0;
        play_step_counter = 0;
    }
} else if (!actuel && hit_timer<=0 && objCombat_tactical.mob_peut_bouger) {
	coop_ally = mere;
    coop_target = scr_get_nearest_enemy(1000);
	coop_state = "FLEE";

    coop_repath_timer--;
    if (coop_repath_timer <= 0) {
        coop_following = false;
        coop_repath_timer = coop_repath_delay;
    }
    if (coop_state == "CHASE" && coop_target != noone) {

	    if (!coop_following) {
	        if (mp_grid_path(grid, coop_path, x, y, coop_target.x, coop_target.y, true)) {
	            path_start(coop_path, vitesse_max, path_action_stop, false);
	            coop_following = true;
	        }
	    }
	}
	if (coop_state == "FLEE" && coop_target != noone) {

    dist = point_distance(x, y, coop_target.x, coop_target.y);

    /// =========================
    /// SI ASSEZ LOIN → SE RAPPROCHER DU COOP
    /// =========================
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

        /// =========================
        /// FUITE AVEC BIAIS COOP
        /// =========================
        if (dist < 1) dist = 1;

        // Direction opposée ennemi
        var dir_enemy = point_direction(coop_target.x, coop_target.y, x, y);

        // Direction vers le coop
        var dir_coop = point_direction(x, y, mere.x, mere.y);

        // Mélange : fuite > coop
        var final_dir = lerp(dir_enemy, dir_coop, 0.01);

        // Point de fuite
        var flee_x = x + lengthdir_x(coop_spacing_defense, final_dir);
        var flee_y = y + lengthdir_y(coop_spacing_defense, final_dir);

        flee_x = clamp(flee_x, grid_left, grid_right);
        flee_y = clamp(flee_y, grid_top, grid_bottom);

        if (mp_grid_path(grid, coop_path, x, y, flee_x, flee_y, true)) {

            var px = path_get_point_x(coop_path, 1);
            var py = path_get_point_y(coop_path, 1);

            var dir = point_direction(x, y, px, py);

            // Plus l’ennemi est proche, plus on accélère
            var danger = clamp(1 - (dist / coop_spacing_defense), 0, 1);
            var spd = lerp(vitesse_max * 0.5, vitesse_max, danger);

            vx = lerp(vx, lengthdir_x(spd, dir), 0.25);
            vy = lerp(vy, lengthdir_y(spd, dir), 0.25);
        }
    }
}

	if (coop_state == "CONTROL" || coop_state == "GUARD") {
	    path_end();
	    coop_following = false;
	}
	if ( coop_target == noone) {

	}
	x += vx;
	y += vy;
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


	
	