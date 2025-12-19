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
	if (dist > distanceMax && !InputCheck(INPUT_VERB.GRAB)) {

	    // Détermination de l'état de tirage
	    var _etait_en_train_tirer = entrain_tirer; // Sauvegarde l'état précédent
	    entrain_tirer = keyboard_check(tirage);

	    // Si on vient de relâcher la touche 'tirage'
	    if (_etait_en_train_tirer && !entrain_tirer) {
	        tirage_relache = true;
		
	    } else {
	        tirage_relache = false; // Réinitialise après la première frame
	    }
    
	    // Direction du lien
	    var dir = point_direction(x, y, mere.x, mere.y);
    
	    // --- Calcul de l'Élongation ---
	    var depassement;
	    if (entrain_tirer) {
	    // On ne tire que si on dépasse vraiment la limite + tolérance
		    depassement = max(0, dist - (distanceMax + distanceTirage));
			// Plus on tire, plus on perd de vitesse (freinage proportionnel au dépassement)
			vitesse = max(0, vitesse_max -(dist - distanceMax)/20 )
		} else {
			// Quand on ne tire pas, vitesse normale
			depassement = max(0, dist - distanceMax);
			vitesse = vitesse_max;
		}
    
	    // --- Application de la Force ---
    
	    // Force de rappel normale (proportionnelle à la rigidité et à l’élongation)
	    var force = depassement * rigidite;
    
	    // SI on vient de relâcher la touche (catapulte !)
	    if (tirage_relache) {
	        // 1. Augmente la force de rappel instantanément
	        // On multiplie l'élongation par la puissance du ressort
	        force = depassement * rigidite * puissanceRessort; 
        
	        // 2. On applique la force comme une impulsion, 
	        // ce qui va créer le 'jet' intense
	        vx += lengthdir_x(force, dir);
	        vy += lengthdir_y(force, dir);
        
	        // OPTIONNEL : Vous pourriez aussi ajouter une petite vibration ou un son ici
	    } 
	    // SINON, si on est juste en rappel normal (ou si on tire mais sans le relâcher)
	    else {
	        // Application de la force de rappel normale
	        vx += lengthdir_x(force, dir);
	        vy += lengthdir_y(force, dir);
	    }
	} else if (dist > distanceMax && InputCheck(INPUT_VERB.GRAB)) {
	    // Direction du lien
	    var dir = point_direction(mere.x, mere.y, x, y );

	    // Élongation (à quel point on dépasse la distance max)
	    var depassement = dist - distanceMax;

	    // Force de rappel proportionnelle à la rigidité et à l’élongation
	    var force = depassement * rigidite;

	    // Application de la force (on tire vers la mère)
	    mere.vx += lengthdir_x(force, dir);
	    mere.vy += lengthdir_y(force, dir);
	}

	// Friction pour stabiliser le mouvement
	vx *= 0.9;
	vy *= 0.9;

	x += vx;
	y += vy;
if(actuel){
	if(attrape){
		state = "THROW";
		attrape.x = x;
		attrape.y = y;
		vitesse = 0;
	}
	if(keyboard_check_pressed(change)&& point_distance(x, y, mere.x, mere.y) < 20 ){
		mere.actuel = ! mere.actuel;
	} 
	


	// (Optionnel) Si tu veux limiter la distance stricte :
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
	if(!switch_mode && InputCheck(INPUT_VERB.SWITCH)){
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
		if(image_index >= image_number-1){
			state="IDLE";
			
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
			show_debug_message("Zeub");
			obj_lien.fusee_speed *= RALENTISSEMENT; 
		} else{obj_lien.fusee_speed = 0.6;}
		
		cooldown_speed_switch_timer = cooldown_speed_switch;
		
	}
	// Déplace le personnage et stocke la nouvelle position
	ombre.visible = true;
	ombre.x += (_keyright - _keyleft) * ombre_vitesse;
	ombre.y += (_keydown - _keyup) * ombre_vitesse;
	// 2. Enregistrer la position actuelle
	ds_list_add(mouvements_enregistres,(_keyright - _keyleft), (_keydown - _keyup)); // Ajoute x et y séparément à la liste

	// 3. Compter le temps
	temps_ecoule++;

}

// --- PARTIE RELECTURE ---
else if (play) {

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
}

if(switch_mode && !obj_lien.fusee_active){
	room_speed = DefaultRoomSpeed;
	mere.actuel = true;
	switch_mode = false;
	record = false;
	play = true;
	temps_ecoule = 0;
	obj_lien.fusee_speed = obj_lien.fusee_speed_initial;
		
}
	
	