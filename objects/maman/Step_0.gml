if(!pause){
	// --- PARTIE ENREGISTREMENT ---
	if (record && !tactical_mode) {
	    // 1. Gérer le mouvement normal (basé sur les inputs)
	    var _keyleft = keyboard_check(vk_left);
	    var _keyright = keyboard_check(vk_right);
	
		var _keyup = keyboard_check(vk_up);
	    var _keydown = keyboard_check(vk_down);
    
	    // Déplace le personnage et stocke la nouvelle position
		ombre.visible = true;
	     ombre.x += (_keyright - _keyleft) * vitesse
		 ombre.y += (_keydown - _keyup) * vitesse
	    // 2. Enregistrer la position actuelle
	    ds_list_add(mouvements_enregistres,ombre.x, ombre.y); // Ajoute x et y séparément à la liste

	    // 3. Compter le temps
	    temps_ecoule++;

	    // 4. Vérifier la fin de l'enregistrement
	    if (temps_ecoule >= temps_record_max) {
	        record = false;
	        play = true; // Commence la relecture immédiatement
	        temps_ecoule = 0; // Réinitialiser le compteur pour la relecture
			//l'enfant doit pouvoir jouer
			enfant.actuel = true;
	    }
	}

	// --- PARTIE RELECTURE ---
	else if (play && !tactical_mode) {
	
		ombre.visible = false;
	    // 1. Vérifier qu'il reste des mouvements à rejouer
	    // On avance de 2 en 2 car on a stocké x et y séparément (index 0=x1, 1=y1, 2=x2, 3=y2...)
	    if (temps_ecoule * 2 < ds_list_size(mouvements_enregistres)) {
	        // 2. Lire la nouvelle position
	        var _new_x = ds_list_find_value(mouvements_enregistres, temps_ecoule * 2);
	        var _new_y = ds_list_find_value(mouvements_enregistres, temps_ecoule * 2 + 1);
        
	        // 3. Appliquer la nouvelle position
	        x = _new_x;
	        y = _new_y;

	        // 4. Passer à l'étape suivante de la relecture
	        temps_ecoule++;
	    } else {
	        // 5. Fin de la relecture
	        play = false;
		
	        temps_ecoule = 0;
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
            enfant.actuel = true;
        }

    }
	
    // -----------------------------------------------------------------

    // --- PARTIE RELECTURE TACTIQUE ---
    else if (play && tactical_mode) {
        
        ombre.visible = false;
		var bloc = array_pop(selection_instances_ids)
		while(bloc){
			instance_destroy(bloc);
			bloc = array_pop(selection_instances_ids);
		}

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