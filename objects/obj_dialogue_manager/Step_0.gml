if (!active) exit;

// 1. CHECK DISTANCE (Seulement si ce n'est PAS une cinématique)
if (!is_cinematic && instance_exists(pnj_ref)) {
    if (point_distance(obj_player.x, obj_player.y, pnj_ref.x, pnj_ref.y) > 100) {
        active = false; exit;
    }
}

// 2. INPUT & AUTO-SKIP
var _skip = keyboard_check_pressed(vk_space);

// Si la ligne a une durée et que le texte est fini d'écrire
if (line_duration > 0 && char_index >= string_length(dialogue_complet)) {
    line_timer++;
    if (line_timer >= line_duration) _skip = true; // On force le passage
}

if (_skip) {
    if (char_index < string_length(dialogue_complet)) {
        char_index = string_length(dialogue_complet);
        dialogue_affiche = dialogue_complet;
    } else {
        dialogue_index++;
        if (dialogue_index < array_length(dialogue_data.lignes)) {
            charger_ligne(dialogue_index);
        } else {
            active = false;
            if (instance_exists(pnj_ref)) pnj_ref.parle_au_pnj = true;
            keyboard_clear(vk_space);
        }
    }
}

// === 1. PROGRESSION (ESPACE) ===
if (keyboard_check_pressed(vk_space)) {
    
    // Si le texte est encore en train de défiler -> On SKIP (on affiche tout d'un coup)
    if (char_index < string_length(dialogue_complet)) {
        char_index = string_length(dialogue_complet);
        dialogue_affiche = dialogue_complet;
    } 
    // Sinon, si le texte était déjà fini -> On passe à la ligne SUIVANTE
    else {
        dialogue_index++;
        
        // Reste-t-il des lignes dans le struct ?
        if (dialogue_index < array_length(dialogue_data.lignes)) {
            charger_ligne(dialogue_index); // Appel de ta fonction du Create
        } else {
            // Plus de lignes : on ferme tout
            active = false;
            if (instance_exists(pnj_ref)) pnj_ref.parle_au_pnj = true;
            pnj_ref = noone;
            // On nettoie la touche pour éviter que le PNJ ne capte l'input direct
            keyboard_clear(vk_space);
        }
    }
}

// === 2. ANIMATION TYPEWRITER & SON ===
if (char_index < string_length(dialogue_complet)) {
    char_timer++;
    
    if (char_timer >= dialogue_vitesse) {
        char_timer = 0;
        char_index++;
        
        // On met à jour ce qui est affiché
        dialogue_affiche = string_copy(dialogue_complet, 1, char_index);
        
        // === LOGIQUE SONORE (Une seule fois par lettre) ===
        var _char = string_char_at(dialogue_complet, char_index);
        
        // On vérifie si sound_typing n'est pas "noone"
        // Et on compare char_index avec audio_last_char pour ne pas rejouer le son
        if (sound_typing != noone && _char != " " && char_index != audio_last_char) {
            
            var _pitch = random_range(sound_pitch_min, sound_pitch_max);
            audio_play_sound(sound_typing, 1, false, 1, 0, _pitch);
            
            // On marque cette lettre comme "jouée"
            audio_last_char = char_index; 
        }
    }
    // Animation de la bouche (portrait)
    portrait_frame += 12 / 60; 
} else {
    // Texte fini : on ferme la bouche
    portrait_frame = 0;
}
// === ANIMATIONS DES SPRITES ===
// On anime la boîte (ajuste 10 par la vitesse souhaitée)
box_frame += 10 / 60;

// On anime les fonds de portraits
actor_bg_frame += 8 / 60;

// Ton animation de portrait existante
if (char_index < string_length(dialogue_complet)) {
    portrait_frame += 12 / 60;
} else {
    portrait_frame = 0;
}