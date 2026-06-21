// obj_combat — Step Event

if (!combat_placement_terrain_en_attente()) {
    event_inherited();
}

if (actif && timer_reset <= 0 && !obj_combat.mode_switch_ko) {
    if (action_validee) {
        action_validee = false;

        var etape = sequence[sequence_index];
        var est_dresseur = (etape == "dresseur");

        if (index == 0) {
            cacher_menu_principal();
            menu_capacites.refresh_boutons();
        }
        else if (index == 1) {
		    cacher_menu_principal();
		    menu_deplacement.refresh_deplacement();
		}
        else if (index == 2 && !est_dresseur) {
            cacher_menu_principal();
            menu_creatures.refresh_boutons();
        }
        else if (index == 3 && type_combat == "sauvage") {
            // Capturer — tente d'attraper la créature sauvage
            confirmer_action("capture", {});
        }
    }
}