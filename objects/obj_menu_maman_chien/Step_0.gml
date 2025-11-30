// Inherit the parent event
event_inherited();

// Step Event de l'Objet Contrôleur de Menu

// --------------------------------------------------------
// 1. Déclaration des variables d'Input (Doit être dans le Step Event)
// --------------------------------------------------------
if(actif && timer_reset <=0){
	objCombat_tactical.menu_deja_activer = true;
	var actionner = keyboard_check_pressed(vk_enter);

	// --------------------------------------------------------
	// 4. Déclenchement de l'Action (Entrée)
	// --------------------------------------------------------
	var new_x = fils.x - marge_x;
	var new_y = fils.y - marge_y;
	if(x != new_x && y != fils.y){
		set_boutons_position(new_x, new_y);
		x = new_x;
		y = new_y;
		
	}
	if (actionner) {
	    // Passer le bouton à l'état "Cliqué"
	    if(index = 0){
			show_debug_message("Fahh");
		}
		boutons[index].image_index = 2; 
	}
}else{objCombat_tactical.menu_deja_activer = false;}