// Inherit the parent event
event_inherited();

// Step Event de l'Objet Contrôleur de Menu

// --------------------------------------------------------
// 1. Déclaration des variables d'Input (Doit être dans le Step Event)
// --------------------------------------------------------
if (actif && timer_reset <= 0) {
    
    // ON UTILISE LA VARIABLE DU PARENT
    if (action_validee) {
        
        if (index == 0) {
            var menu_config = instance_create_layer(300, 200, "Instances", obj_menu_caractere_config);
			menu_config.activer();
			menu_config.caractere = fils;
			menu_config.parent = id;
			actif = false;
			tjrs_visible = true;
        }
        else if (index == 1) {
           var menu_config = instance_create_layer(300, 200, "Instances", obj_menu_caractere_config);
			menu_config.activer();
			menu_config.caractere = fils;
			menu_config.parent = id;
			actif = false;
			tjrs_visible = true;
        }
    }
}