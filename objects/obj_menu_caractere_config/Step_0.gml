// Inherit the parent event
event_inherited();

// Step Event de l'Objet Contrôleur de Menu

// --------------------------------------------------------
// 1. Déclaration des variables d'Input (Doit être dans le Step Event)
// --------------------------------------------------------
if(actif && timer_reset <=0){


	if (InputCheck(INPUT_VERB.ACCEPT)) {
	    // Passer le bouton à l'état "Cliqué"
	    if(index = 0){
			obj_enfant_irreel.arme = "pinceau"
			obj_maman_irreel.arme = "pinceau"
		}
		if(index = 1){
			obj_enfant_irreel.arme = "attaque"
			obj_maman_irreel.arme = "attaque"
		}
		boutons[index].image_index = 2; 
	}
	if (InputCheck(INPUT_VERB.PAUSE)){
		parent.boutons[index].image_index = 1;
		parent.activer();
		parent.tjrs_visible = false
		actif = false;
		
	}
}