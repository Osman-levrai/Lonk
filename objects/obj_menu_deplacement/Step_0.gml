event_inherited();

if (actif && timer_reset <= 0) {
    if (action_validee) {

        var acteur_info = get_acteur_actuel();
        var possibles   = get_cases_deplacements_possibles(acteur_info.case_) ;

        // Dernier bouton = retour
        if (index == array_length(possibles)) {
            retour_arriere();
        } else {
            // Case choisie → stocke l'intention de déplacement
            var case_cible = possibles[index];
            obj_combat.confirmer_action("deplacement", case_cible, false, id);
            if (!combat_avertissement_ouvert()) {
                desactiver_boutons();
            }
        }
    }
}