// Step Event de l'Objet Contrôleur de Menu

// --------------------------------------------------------
// 1. Déclaration des variables d'Input (Doit être dans le Step Event)
// --------------------------------------------------------
if(actif && timer_reset <= 0){
	
	// Utilisez 'var' pour que ces variables soient lues à chaque frame
	var avancer = keyboard_check_pressed(vk_right) || keyboard_check_pressed(vk_up);
	var reculer = keyboard_check_pressed(vk_left) || keyboard_check_pressed(vk_down);
	var actionner = keyboard_check_pressed(vk_enter);
	var taille = array_length(boutons);

	if (taille == 0) exit; 
	
	if (InputCheck(INPUT_VERB.PAUSE)){
		if(parent){
			parent.boutons[index].image_index = 1;
			parent.activer();
			parent.tjrs_visible = false
			actif = false;
		} else{
			desactiver_boutons()
		}
		
	}
	
	if(temporaire && cooldown_timer < cooldown){
		if(room_speed == roomSpeedDefault){
			room_speed = roomSpeedDefault / RALENTISSEMENT_CHOIX;
		}
		cooldown_timer ++;
	}
	else if(temporaire && cooldown_timer >= cooldown){
		visible = false;
		cooldown_timer = 0;
		timer_reset = cooldown_reset;
		room_speed = roomSpeedDefault;
		desactiver_boutons();
		actif = false;
	}
	
	// Sauvegarder l'index actuel (celui qui est HOVER) AVANT de le changer
	var ancien_index = index;

	// --------------------------------------------------------
	// 2. Gestion de l'Index de Sélection
	// --------------------------------------------------------
	
	if (avancer) {
	    // Désactiver l'état visuel du bouton actuellement sélectionné
	    boutons[ancien_index].image_index = 0; 
    
	    // Aller à l'index suivant, en bouclant à 0 si on dépasse
	    index = (index + 1) % taille; 
	} 
	else if (reculer) {
	    // Désactiver l'état visuel du bouton actuellement sélectionné
	    boutons[ancien_index].image_index = 0; 
    
	    // Aller à l'index précédent, en bouclant au dernier élément si on passe sous 0
	    // L'ajout de 'taille' avant le modulo garantit un résultat positif
	    index = (index - 1 + taille) % taille;
	}


	// --------------------------------------------------------
	// 3. Mise à Jour Visuelle du Bouton SÉLECTIONNÉ
	// --------------------------------------------------------

	// On ne met à jour l'image_index que si l'index a réellement changé
	if (ancien_index != index || initier) {
    
	    // S'assurer que le nouvel index est en état "Visionner"
	    boutons[index].image_index = 1; 
    
	    // Réinitialiser la variable initier après le premier passage
	    if (initier) {
	        initier = false;
	    }
	}


	// --------------------------------------------------------
	// 4. Déclenchement de l'Action (Entrée)
	// --------------------------------------------------------

} else if (timer_reset >0){timer_reset --;}