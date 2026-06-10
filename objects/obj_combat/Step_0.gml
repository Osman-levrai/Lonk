event_inherited();

if (actif && timer_reset <= 0) {
    if (action_validee) {

        var etape = sequence[sequence_index];
        var est_dresseur = (etape == "dresseur");

        if (index == 0) {
            // Capacités — dispo pour créature ET dresseur
            actif = false;
            menu_capacites.refresh_boutons();
            menu_capacites.activer();
        }
        else if (index == 1) {
		    actif = false;
		    menu_deplacement.refresh_deplacement();
		}
        else if (index == 2 && !est_dresseur) {
            // Changer — uniquement pour les créatures, pas le dresseur
            actif = false;
            menu_creatures.refresh_boutons();
            menu_creatures.activer();
        }
        else if (index == 3 && type_combat == "sauvage") {
            // Capturer — tente d'attraper la créature sauvage
            confirmer_action("capture", {});
        }
    }
}