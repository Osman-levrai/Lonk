event_inherited();
if(actuel){
	if(!switch_mode && keyboard_check(choix)){
		with (obj_lien) {
		    fusee_direction = -1;
		    fusee_progress = nb_segments;
		    fusee_active = true;
		}
		room_speed = room_speed /3;
		switch_mode = true;
		tactical_mode = false;
		record = true;
		actuel = false;
		initier_ombre();
		ds_list_clear(mouvements_enregistres);
	} 
	
}
if(!pause){
	if(switch_mode && !obj_lien.fusee_active){
		room_speed = DefaultRoomSpeed;
		fils.actuel = true;
		actuel = false;
		switch_mode = false;
		record = false;
		play = true;
		temps_ecoule = 0;
		
	}
	// --- PARTIE ENREGISTREMENT ---
	if (record && !tactical_mode) {
	    // 1. Gérer le mouvement normal (basé sur les inputs)
		var _keyleft = keyboard_check(vk_left);
		var _keyright = keyboard_check(vk_right);
	
		var _keyup = keyboard_check(vk_up);
		var _keydown = keyboard_check(vk_down);
    
		// Déplace le personnage et stocke la nouvelle position
		ombre.visible = true;
		ombre.x += (_keyright - _keyleft) * speedOmbre;
		ombre.y += (_keydown - _keyup) * speedOmbre;
		// 2. Enregistrer la position actuelle
		ds_list_add(mouvements_enregistres,(_keyright - _keyleft), (_keydown - _keyup)); // Ajoute x et y séparément à la liste

		// 3. Compter le temps
		temps_ecoule++;

	}

	// --- PARTIE RELECTURE ---
	else if (play && !tactical_mode) {
	
		ombre.visible = false;

    var n = max(1, round(speedOmbre / vitesse));

    // Tant qu'il reste des mouvements
    if ((temps_ecoule * 2) < ds_list_size(mouvements_enregistres)) {

        // Lire dx dy
        var _dx = ds_list_find_value(mouvements_enregistres, temps_ecoule * 2);
        var _dy = ds_list_find_value(mouvements_enregistres, temps_ecoule * 2 + 1);

        // Le fantôme avance plus vite
        
        x += _dx * vitesse;
        y += _dy * vitesse;
        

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

	// Friction pour stabiliser le mouvement
	vx *= 0.9;
	vy *= 0.9;

	x += vx;
	y += vy;
	
	
	// --- PARTIE ENREGISTREMENT TACTIQUE (Limitée par les cases) ---
    if (record && tactical_mode) {
        
        // 1. Initialisation de la position de départ
        if (ds_list_size(directions_enregistrees) == 0) {
            // S'assurer que l'ombre est alignée sur la grille
            ombre.x = round(ombre.x / case_taille) * case_taille;
            ombre.y = round(ombre.y / case_taille) * case_taille;
				// --- NOUVEAU : CRÉER UNE INSTANCE POUR LA NOUVELLE CASE ---
	        var _new_selection = instance_create_layer(
	            ombre.x, 
	            ombre.y, 
	            "Instances",
	            obj_case_selectionne
	        );
			if(!obj_menu_tactical_mode.visible){_new_selection.visible = false;}
			array_push(selection_instances_ids, _new_selection);
            init_x = ombre.x;
            init_y = ombre.y;
        }

        ombre.visible = true;
        
        var _dir = -1;
        var _dir_inverse = -1;
        
        // 2. Détection des Inputs PRESSÉS (mouvement par case)
        if (keyboard_check_pressed(vk_right)) { _dir = 0; _dir_inverse = 180; }
        else if (keyboard_check_pressed(vk_left)) { _dir = 180; _dir_inverse = 0; }
        else if (keyboard_check_pressed(vk_up)) { _dir = 90; _dir_inverse = 270; }
        else if (keyboard_check_pressed(vk_down)) { _dir = 270; _dir_inverse = 90; }

        // --- GESTION DES MOUVEMENTS ---
        if (_dir != -1) {
            
            // 3. Vérification de l'Annulation
            var _last_dir_index = ds_list_size(directions_enregistrees) - 1;
            
            // Si la liste n'est pas vide ET que la direction pressée annule la dernière
            if (_last_dir_index >= 0 && ds_list_find_value(directions_enregistrees, _last_dir_index) == _dir_inverse) {
                
                // Annulation : retire le dernier mouvement
                ds_list_delete(directions_enregistrees, _last_dir_index);

				instance_destroy(array_pop(selection_instances_ids));
                
                // Ramener l'ombre à la case précédente
                ombre.x += lengthdir_x(case_taille, _dir);
				ombre.y += lengthdir_y(case_taille, _dir);
            } 
            // 4. Mouvement Valide (Enregistrement et Déplacement)
            else if (ds_list_size(directions_enregistrees) < mouvements_max) { // 👈 LIMITÉ PAR LE NOMBRE DE CASES
                
                // Enregistrer la direction
                ds_list_add(directions_enregistrees, _dir);
                
                // Déplacer l'ombre sur la grille (prévisualisation)
                ombre.x += lengthdir_x(case_taille, _dir);
                ombre.y += lengthdir_y(case_taille, _dir);
				var _new_selection = instance_create_layer(
		            ombre.x, 
		            ombre.y, 
		            "Instances",
		            obj_case_selectionne
		        );
				array_push(selection_instances_ids, _new_selection);
            }
			
        }

        // 5. Vérification de la Fin de l'enregistrement par limite de cases
        // CETTE CONDITION EST LA SEULE QUI ARRÊTE L'ENREGISTREMENT.
        if (ds_list_size(directions_enregistrees) >= mouvements_max && keyboard_check_pressed(ord("F"))) {
            record = false;
            // Préparation de la relecture
            play = true;
            temps_ecoule = 0; 
            step_deplacement = 0;
            x_cible = x; 
            y_cible = y;
            fils.actuel = true;
        }

    }
	
    // -----------------------------------------------------------------

    // --- PARTIE RELECTURE TACTIQUE ---
    else if (play && tactical_mode) {
        
        ombre.visible = false;
		clear_ombre();
        // 1. Vérifier qu'il reste des directions à rejouer
        if (temps_ecoule < ds_list_size(directions_enregistrees)) { // 👈 `temps_ecoule` sert ici d'index de relecture, pas de limite.
            
            // 2. Début du mouvement vers la prochaine case
            if (step_deplacement == 0) {
                var _dir_mouvement = ds_list_find_value(directions_enregistrees, temps_ecoule);
                
                // Définir la position CIBLE
                x_cible = x + lengthdir_x(case_taille, _dir_mouvement);
                y_cible = y + lengthdir_y(case_taille, _dir_mouvement);
            }
            
            // 3. Déplacement progressif vers la cible
            x = lerp(x, x_cible, 1 / (temps_relecture_par_case - step_deplacement));
            y = lerp(y, y_cible, 1 / (temps_relecture_par_case - step_deplacement));
            
            // 4. Avancer dans l'étape de déplacement
            step_deplacement++;

            // 5. Fin du mouvement vers cette case
            if (step_deplacement >= temps_relecture_par_case) {
                // S'assurer que la position est exacte
                x = x_cible; 
                y = y_cible;
                
                // Passer au mouvement suivant
                temps_ecoule++;
                step_deplacement = 0;
            }
            
        } else {
            // 6. Fin de la relecture
            play = false;
            temps_ecoule = 0;
			ds_list_clear(directions_enregistrees);
        }

	}
}
