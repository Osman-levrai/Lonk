event_inherited();

if (actif && timer_reset <= 0) {
    if (action_validee && index != -1) {
        var b_choisi = boutons[index];
        
        // Bouton Retour
        if (variable_instance_exists(b_choisi, "is_back") && b_choisi.is_back) {
            retour_arriere();
        }
        else if (variable_instance_exists(b_choisi, "switch_ko_slot")) {
            var _out = b_choisi.switch_ko_slot;
            var _in  = b_choisi.creature_index;
            desactiver_boutons();
            obj_combat.combat_switch_ko_immediat(_out, _in);
        }
        else if (variable_instance_exists(b_choisi, "creature_index")) {
            // Mémorise l'index réel de la créature et ouvre ses actions
            creature_cible_index = b_choisi.creature_index;
            desactiver_boutons();
            menu_actions.ouvrir(creature_cible_index);
        }
    }
}
