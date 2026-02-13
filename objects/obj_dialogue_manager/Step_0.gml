if (!active) {
    exit;
}

// 1. MISE EN PAUSE GLOBALE
global.pause = true;

// 2. CHECK DISTANCE (Sauf si c'est une cinématique)
if (!is_cinematic && instance_exists(pnj_ref) && instance_exists(player_parent)) {
    var _dist = point_distance(player_parent.x, player_parent.y, pnj_ref.x, pnj_ref.y);
    if (_dist > distance_max) {
        active = false;
        global.pause = false;
        exit;
    }
}

// 1. ANIMATION CONTINUE (Idle vs Speak)
is_speaking = (char_index < string_length(dialogue_complet));
portrait_frame += (is_speaking ? 0.25 : 0.08); // Bouche bouge ou respiration idle
box_frame += 0.1;
actor_bg_frame += 0.1;

// 2. INPUT & TIMING
var _l_data = dialogue_data.lignes[dialogue_index];
var _manual = get_var(_l_data, "manual_skip", true);
var _input = (_manual && (keyboard_check_pressed(vk_space) || mouse_check_button_pressed(mb_left)));

// Auto-skip quand le texte est fini
if (!is_speaking && line_duration > 0) {
    line_timer++;
    if (line_timer >= line_duration) _input = true;
}

if (_input) {
    if (is_speaking) {
        char_index = string_length(dialogue_complet);
        dialogue_affiche = dialogue_complet;
    } else {
        dialogue_index++;
        if (dialogue_index < array_length(dialogue_data.lignes)) {
            charger_ligne(dialogue_index);
        } else {
            // FIN DU DIALOGUE
            active = false;
            
            // 1. On dit au PNJ qu'il a déjà parlé
            if (instance_exists(pnj_ref)) {
                pnj_ref.parle_au_pnj = true;
                pnj_ref.cooldown = 20; // On lui donne un petit délai (frames)
            }
            
            // 2. CRUCIAL : On vide la touche Espace pour que le PNJ ne la voit pas
            keyboard_clear(vk_space);
            io_clear(); 
        }
    }
}

// 3. TYPEWRITER
if (is_speaking) {
    char_timer++;
    if (char_timer >= 2) { // Vitesse du texte
        char_timer = 0;
        char_index++;
        dialogue_affiche = string_copy(dialogue_complet, 1, char_index);
        
        // Son
        if (sound_typing != noone && char_index != audio_last_char) {
            audio_play_sound(sound_typing, 1, false, 0.8, 0, random_range(0.9, 1.1));
            audio_last_char = char_index;
        }
    }
}