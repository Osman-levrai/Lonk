event_inherited();

if (actif && timer_reset <= 0) {
    if (action_validee) {

        var nb_moves = array_length(creature_ref.move_pool_act);

        if (index == nb_moves) {
            quitter()
        }
        else {
            // Clic sur un move → affiche le détail dans Draw GUI de obj_combat
            obj_combat.capacite_select     = index;
            obj_combat.creature_resume_ref = creature_ref;
            obj_combat.etat_ui             = ETAT_UI.DETAIL;
            desactiver_boutons();
        }
    }
}