active = false;
dialogue_data = noone;
pnj_ref = noone;
global.langue = "fr";
is_cinematic = false;


// Paramètres de distance
distance_max = 100; // Si le joueur dépasse 100px, ça ferme
// Casting et Focus
actors_on_screen = []; 
current_speaker_index = 0;
is_speaking = false;

// Layout
current_box = { x: 50, y: 400, w: 700, h: 120, sprite: noone };

// Texte & Animation
dialogue_complet = "";
dialogue_affiche = "";
char_index = 0;
char_timer = 0;
portrait_frame = 0;
box_frame = 0;       
actor_bg_frame = 0; 
line_timer = 0;
line_duration = -1;

// Choix en fin de dialogue
choix_mode  = false;
choix_index = 0;
choix_list  = [];

// Sons
sound_typing = snd_speach_text_test;
audio_last_char = 0;

// Utilitaire de sécurité
function get_var(_struct, _key, _default) {
    if (_struct == undefined || !variable_struct_exists(_struct, _key)) return _default;
    return _struct[$ _key];
}

function charger_ligne(_idx) {
    if (dialogue_data == noone || _idx >= array_length(dialogue_data.lignes)) {
        active = false; return;
    }
    var _l = dialogue_data.lignes[_idx];
    
    // Texte
    var _txt = _l.texte;
    dialogue_complet = is_struct(_txt) ? get_var(_txt, global.langue, _txt.fr) : _txt;

    // Speaker
    current_speaker_index = real(get_var(_l, "id", 0));

    // --- CORRECTION TIMER ---
    line_timer = 0; // On remet le chrono à 0
    line_duration = get_var(_l, "duree", -1); // On récupère la durée (en frames)
    
    // Updates visuels (Sprites, Box...)
    if (current_speaker_index < array_length(actors_on_screen)) {
        var _act = actors_on_screen[current_speaker_index];
        if (variable_struct_exists(_l, "idle_spr")) _act.idle_spr = _l.idle_spr;
        if (variable_struct_exists(_l, "speak_spr")) _act.speak_spr = _l.speak_spr;
        if (variable_struct_exists(_l, "bg_sprite")) _act.bg_sprite = _l.bg_sprite;
    }
    var _b = get_var(_l, "box", dialogue_data.box);
    current_box.x = _b.x; current_box.y = _b.y;
    current_box.w = _b.w; current_box.h = _b.h;
    current_box.sprite = get_var(_b, "sprite", noone);

    dialogue_affiche = "";
    char_index = 0;
}

function terminer_dialogue() {
    active = false;
    choix_mode = false;
    choix_list = [];
    if (current_dialogue_pauses) global.game_paused = false;
    if (instance_exists(pnj_ref)) {
        pnj_ref.cooldown = 20;
        if (variable_instance_exists(pnj_ref, "save_id")) save_npc_state(pnj_ref.save_id);
    }
}

function demarrer_dialogue(_diag, _pnj) {
    if (!is_struct(_diag) || array_length(_diag.lignes) == 0) return;
    
    active = true;
    dialogue_data = _diag;
    pnj_ref = _pnj;
    choix_mode = false;
    choix_list = [];
    choix_index = 0;
    

    current_dialogue_pauses = get_var(_diag, "should_pause", true);
    is_cinematic = get_var(_diag, "is_cinematic", false);
    
    // Son
    sound_typing = snd_speach_text_test;
    if (_pnj != noone && instance_exists(_pnj) && variable_instance_exists(_pnj, "sound_typing")) {
        sound_typing = _pnj.sound_typing;
    }

    // Build Casting
    actors_on_screen = [];
    var _cast = get_var(_diag, "casting", []);
    for (var i=0; i<array_length(_cast); i++) {
        var _c = _cast[i];
        array_push(actors_on_screen, {
            nom: get_var(_c, "nom", ""),
            idle_spr: get_var(_c, "idle_spr", noone),
            speak_spr: get_var(_c, "speak_spr", noone),
            bg_sprite: get_var(_c, "bg_sprite", noone),
            x: _c.x, y: _c.y, scale_x: get_var(_c, "scale_x", 1)
        });
    }
    dialogue_index = 0;
    charger_ligne(0);
}