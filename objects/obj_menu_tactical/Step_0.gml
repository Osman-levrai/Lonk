// Inherit the parent event
event_inherited();

// Step Event de l'Objet Contrôleur de Menu

// --------------------------------------------------------
// 1. Déclaration des variables d'Input (Doit être dans le Step Event)
// --------------------------------------------------------
if(actif){


	if (InputCheck(INPUT_VERB.ACCEPT)) {
	    // Passer le bouton à l'état "Cliqué"

	    if(index = 0){
			obj_menu_tactical_mode.is_active = true;
			obj_menu_tactical_mode.peut_bouger = true;
		}
		if(index == 1){
			var menu_config = instance_create_layer(300, 200, "Instances", obj_menu_caractere_config);
			menu_config.activer();
			menu_config.caractere = fils;
			
			actif = false;
			tjrs_visible = true;
		}
		if(index == 2){
			var menu_config = instance_create_layer(300, 600, "Instances", obj_menu_caractere_config);
			menu_config.activer();
			menu_config.caractere = mere;
			
			actif = false;
			tjrs_visible = true;
		}
		boutons[index].image_index = 2; 
	}
}