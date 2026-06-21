event_inherited();

if (actif && timer_reset <= 0) {
    if (action_validee && index != -1) {
        var b_choisi = boutons[index];
        var role = variable_instance_exists(b_choisi, "action_role") ? b_choisi.action_role : "";

        if (role == "switch") {
            // Switch — remplace l'acteur actuel par la créature sélectionnée
            desactiver_boutons();
            var etape = obj_combat.sequence[obj_combat.sequence_index];
            var out_idx = real(string_delete(etape, 1, string_pos(":", etape)));
            obj_combat.confirmer_action("switch", { out_index: out_idx, in_index: creature_index });
            quitter();
            parent.quitter();
        }
        else if (role == "resume") {
            // Résumé → ouvre le menu résumé pour cette créature
            desactiver_boutons();
            var creatures = obj_combat.equipe_joueur.creatures;
            menu_resume.ouvrir(creatures[creature_index]);
        }
        else if (role == "back") {
            retour_arriere();
        }
    }
}