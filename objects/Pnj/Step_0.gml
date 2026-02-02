if (point_distance(x, y, player.x, player.y) < 50) {

    if (InputPressed(INPUT_VERB.ACCEPT)) {
		global.pnj = id;
        // Lancer dialogue
        if (!visible_dialogue) {

            dialogue_actif = get_dialogue_actif();
            if (dialogue_actif == noone) exit;

            visible_dialogue = true;
            dialogue_index = 0;

            var ligne = dialogue_actif.lignes[dialogue_index];
            dialogue_complet = ligne.texte;
            dialogue_affiche = "";
            char_index = 0;
            char_timer = 0;
            sprite_dialogue_index = ligne.sprite;
        }
        else {
            // Skip animation
            if (char_index < string_length(dialogue_complet)) {
                char_index = string_length(dialogue_complet);
                dialogue_affiche = dialogue_complet;
            }
            else {
                // Ligne suivante
                dialogue_index++;

                if (dialogue_index < array_length(dialogue_actif.lignes)) {
                    var ligne = dialogue_actif.lignes[dialogue_index];
                    dialogue_complet = ligne.texte;
                    dialogue_affiche = "";
                    char_index = 0;
                    char_timer = 0;
                    sprite_dialogue_index = ligne.sprite;
                }
                else {
                    // FIN DIALOGUE
                    visible_dialogue = false;
					
                    parle_au_pnj = true;
                }
            }
        }
    }

    // Animation lettre par lettre (SANS recalcul layout)
    if (visible_dialogue && char_index < string_length(dialogue_complet)) {
        char_timer++;
        if (char_timer >= dialogue_vitesse) {
            char_timer = 0;
            char_index++;
            dialogue_affiche = string_copy(dialogue_complet, 1, char_index);
        }
    }
}
else {
    visible_dialogue = false;
}
