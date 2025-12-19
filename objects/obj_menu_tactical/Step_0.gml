// Inherit the parent event
event_inherited();

// Step Event de l'Objet Contrôleur de Menu

// --------------------------------------------------------
// 1. Déclaration des variables d'Input (Doit être dans le Step Event)
// --------------------------------------------------------
if(actif){

	var actionner = keyboard_check_pressed(vk_enter);

	if (actionner) {
	    // Passer le bouton à l'état "Cliqué"
	    if(index = 0){
			obj_menu_tactical_mode.is_active = true;
			obj_menu_tactical_mode.peut_bouger = true;
		}
		boutons[index].image_index = 2; 
	}
}