active = false;
dialogue_data = noone;
pnj_ref = noone;
global.langue = "fr";

actors_on_screen = []; 
current_speaker_index = 0;

current_box = { x: 50, y: 400, w: 700, h: 120, sprite: noone };

dialogue_complet = "";
dialogue_affiche = "";
char_index = 0;
char_timer = 0;
dialogue_vitesse = 1;
portrait_frame = 0;

sound_typing = noone;
sound_pitch_min = 0.9;
sound_pitch_max = 1.1;
audio_last_char = 0;
box_frame = 0;
actor_bg_frame = 0;

is_cinematic = false;
line_timer = 0;
line_duration = -1; 

/// === FONCTION CHARGER LIGNE (Blindée contre les crashs) ===
function charger_ligne(_idx) {
    // Sécurité 1 : On vérifie si les lignes existent
    if (!variable_struct_exists(dialogue_data, "lignes") || array_length(dialogue_data.lignes) <= _idx) {
        active = false;
        return;
    }

    var _l = dialogue_data.lignes[_idx];
    
    // 1. TEXTE MULTILINGUE
    var _txt = _l.texte;
    if (is_struct(_txt)) {
        dialogue_complet = variable_struct_exists(_txt, global.langue) ? _txt[$ global.langue] : _txt.fr;
    } else {
        dialogue_complet = _txt;
    }

    // 2. QUI PARLE ? (On force la lecture propre de l'ID)
    if (variable_struct_exists(_l, "id")) {
        current_speaker_index = real(_l[$ "id"]); 
    }

    // 3. MISE À JOUR SPRITE / FOND (C'est ça qui manquait !)
    if (current_speaker_index < array_length(actors_on_screen)) {
        if (variable_struct_exists(_l, "sprite")) actors_on_screen[current_speaker_index].sprite = _l.sprite;
        if (variable_struct_exists(_l, "bg_sprite")) actors_on_screen[current_speaker_index].bg_sprite = _l.bg_sprite;
    }

    // 4. MOUVEMENT DE BOX
    var _target_box = variable_struct_exists(_l, "box") ? _l.box : dialogue_data.box;
    if (_target_box != undefined) {
        current_box.x = _target_box.x;
        current_box.y = _target_box.y;
        current_box.w = _target_box.w;
        current_box.h = _target_box.h;
        if (variable_struct_exists(_target_box, "sprite")) current_box.sprite = _target_box.sprite;
    }

    line_timer = 0;
    line_duration = variable_struct_exists(_l, "duree") ? _l.duree : -1;
    
    // Reset technique
    dialogue_affiche = "";
    char_index = 0;
    char_timer = 0;
    audio_last_char = 0;
}
	
}

/// === FONCTION DEMARRER (Avec sécurité anti-vide) ===
function demarrer_dialogue(_dialogue, _pnj_ref) {
    // Sécurité 2 : Si le dialogue n'a pas de lignes, on ne lance rien
    if (!variable_struct_exists(_dialogue, "lignes") || array_length(_dialogue.lignes) == 0) {
        show_debug_message("ERREUR : Dialogue vide !");
        return;
    }

    active = true;
    dialogue_data = _dialogue;
    pnj_ref = _pnj_ref;
    sound_typing = _pnj_ref.sound_typing;
    
    // Reset du casting
    actors_on_screen = [];
    if (variable_struct_exists(_dialogue, "casting")) {
        // On copie le casting pour pouvoir modifier les sprites sans changer le PNJ d'origine
        for(var i=0; i<array_length(_dialogue.casting); i++) {
            var _orig = _dialogue.casting[i];
            var _copy = {
                nom: _orig.nom,
                sprite: _orig.sprite,
                bg_sprite: variable_struct_exists(_orig, "bg_sprite") ? _orig.bg_sprite : noone,
                x: _orig.x,
                y: _orig.y,
                scale_x: _orig.scale_x
            };
            array_push(actors_on_screen, _copy);
        }
    }

    dialogue_index = 0;
    charger_ligne(0);
}