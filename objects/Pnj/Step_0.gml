// Vérifie si le joueur est proche
if (point_distance(x, y, player.x, player.y) < 50) {

    // Interaction
    if (keyboard_check_pressed(interact_key)) {

        var liste = dialogues[? langue];

        // Démarre ou passe au texte suivant
        if (!visible_dialogue) {
            visible_dialogue = true;
            dialogue_index = 0;
            char_index = 0;
            dialogue_affiche = "";
            dialogue_complet = liste[dialogue_index].texte;
        } else {
            // Si le texte est en cours d'affichage → le montrer directement
            if (char_index < string_length(dialogue_complet)) {
                char_index = string_length(dialogue_complet);
                dialogue_affiche = dialogue_complet;
            } else {
                // Sinon passer à la ligne suivante
                dialogue_index += 1;
                if (dialogue_index < array_length(liste)) {
                    dialogue_complet = liste[dialogue_index].texte;
                    dialogue_affiche = "";
                    char_index = 0;
                    char_timer = 0;
                } else {
                    visible_dialogue = false; // Fin du dialogue
                }
            }
        }
    }

    // Animation lettre par lettre
    if (visible_dialogue) {
        char_timer += 1;
        if (char_timer >= dialogue_vitesse && char_index < string_length(dialogue_complet)) {
            char_timer = 0;
            char_index += 1;
            dialogue_affiche = string_copy(dialogue_complet, 1, char_index);
        }
    }

} else {
    visible_dialogue = false;
}
