event_inherited();

if (actif && timer_reset <= 0) {
    if (action_validee) {
        var nb_moves = array_length(creature.move_pool_act);

        if (index != nb_moves) {
		    var move = creature.move_pool_act[index];
			desactiver_boutons();
		        obj_combat.menu_ciblage.ouvrir(move);
		} else {
            retour_arriere();
        }
    }
}