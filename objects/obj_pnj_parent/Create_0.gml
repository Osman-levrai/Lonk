/// === CONFIG DEFAULT ===
nom_pnj = "";
sound_typing = snd_speach_text_test;
sound_pitch_min = 0.9;
sound_pitch_max = 1.1;

/// === VARIABLES ===
player = player_parent; // Ton objet joueur
save_id = ""; 
cooldown = 0;
parle_au_pnj = false; // Sera écrasé par la mémoire globale

// Tableaux vides (à remplir par les enfants)
sprites_dialogue = [];
dialogues = [];

/// === FONCTION CORRIGÉE ===
function get_dialogue_valide() {
    for (var i = 0; i < array_length(dialogues); i++) {
        // CORRECTION : On envoie "id" (moi-même) entre les parenthèses
        if (dialogues[i].condition(id)) { 
            return dialogues[i];
        }
    }
    return noone;
}