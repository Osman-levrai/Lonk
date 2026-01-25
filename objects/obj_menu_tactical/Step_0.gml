// Inherit the parent event
event_inherited();

// Step Event de l'Objet Contrôleur de Menu

// --------------------------------------------------------
// 1. Déclaration des variables d'Input (Doit être dans le Step Event)
// --------------------------------------------------------
if(actif && timer_reset <=0){

	if(InputCheck(INPUT_VERB.PAUSE)){
		mere.play = true;
		mere.pause = false;
		mere.record = false;
		desactiver_boutons()
	}
	if (InputCheck(INPUT_VERB.ACCEPT)) {
	    // Passer le bouton à l'état "Cliqué"
		
		if(index == 0){
			var menu_config = instance_create_layer(300, 200, "Instances", obj_menu_caractere_config);
			menu_config.activer();
			menu_config.caractere = fils;
			
			actif = false;
			tjrs_visible = true;
		}
		if(index == 1){
			var menu_config = instance_create_layer(300, 600, "Instances", obj_menu_caractere_config);
			menu_config.activer();
			menu_config.caractere = mere;
			
			actif = false;
			tjrs_visible = true;
		}
		boutons[index].image_index = 2; 
	}
}