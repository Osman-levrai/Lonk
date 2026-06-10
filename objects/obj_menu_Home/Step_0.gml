// Inherit the parent event
event_inherited();
if(InputCheck(INPUT_VERB.PAUSE)){
	activer();
}
// Step Event de l'Objet Contrôleur de Menu

// --------------------------------------------------------
// 1. Déclaration des variables d'Input (Doit être dans le Step Event)
// --------------------------------------------------------
if (actif && timer_reset <= 0) {
    
    // ON UTILISE LA VARIABLE DU PARENT
    if (action_validee) {
        
        if (index == 0) {
            room_goto_next()
        }
        else if (index == 1) {
           var menu_config = instance_create_layer(0, 0, "Instances", obj_remap_menu);
			menu_config.parent = id;
			actif = false;
			tjrs_visible = false;
        }
		else if (index == 2) {
           room_goto(rm_test_tbRPG)
        }
    }
}