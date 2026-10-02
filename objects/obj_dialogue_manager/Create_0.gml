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
char_delay = 1;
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

function __act_appliquer_ligne(_act, _l, _idx_str) {
  if (!variable_struct_exists(_l, "acteurs")) return;
  if (!variable_struct_exists(_l.acteurs, _idx_str)) return;
  var _ov = _l.acteurs[$ _idx_str];
  if (variable_struct_exists(_ov, "x")) _act.x = _ov.x;
  if (variable_struct_exists(_ov, "y")) _act.y = _ov.y;
  if (variable_struct_exists(_ov, "vitesse_parole")) _act.vitesse_parole = real(_ov.vitesse_parole);
  if (variable_struct_exists(_ov, "vitesse_attente")) _act.vitesse_attente = real(_ov.vitesse_attente);
  if (variable_struct_exists(_ov, "parole")) {
      _act.ref_parole = _ov.parole;
      _act.vitesse_parole = dialogue_vitesse_etiquette(_act.acteur_def, _ov.parole, _act.vitesse_parole);
  } else _act.ref_parole = undefined;
  if (variable_struct_exists(_ov, "attente")) {
      _act.ref_attente = _ov.attente;
      _act.vitesse_attente = dialogue_vitesse_etiquette(_act.acteur_def, _ov.attente, _act.vitesse_attente);
  } else _act.ref_attente = undefined;
  if (variable_struct_exists(_ov, "son")) _act.son_ligne = _ov.son;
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

    line_timer = 0;
    line_duration = get_var(_l, "duree", -1);
    char_delay = max(1, real(get_var(_l, "vitesse_texte", 1)));

    // Overrides visuels legacy (ligne entière)
    if (current_speaker_index < array_length(actors_on_screen)) {
        var _spk = actors_on_screen[current_speaker_index];
        if (variable_struct_exists(_l, "idle_spr")) _spk.idle_spr = _l.idle_spr;
        if (variable_struct_exists(_l, "speak_spr")) _spk.speak_spr = _l.speak_spr;
        if (variable_struct_exists(_l, "bg_sprite")) _spk.bg_sprite = _l.bg_sprite;
    }

    // Overrides par acteur (position, anim, son)
    for (var i = 0; i < array_length(actors_on_screen); i++) {
        var _act = actors_on_screen[i];
        if (variable_struct_exists(_act, "ref_parole")) variable_struct_remove(_act, "ref_parole");
        if (variable_struct_exists(_act, "ref_attente")) variable_struct_remove(_act, "ref_attente");
        _act.son_ligne = "";
        _act.vitesse_parole = 0.2;
        _act.vitesse_attente = 0.05;
        if (i < array_length(dialogue_data.casting)) {
            var _cast = dialogue_data.casting[i];
            _act.x = get_var(_cast, "x", 320);
            _act.y = get_var(_cast, "y", 300);
        }
        __act_appliquer_ligne(_act, _l, string(i));
    }

    // Son de la ligne (premier acteur parlant avec son défini)
    sound_typing = snd_speach_text_test;
    if (instance_exists(pnj_ref) && variable_instance_exists(pnj_ref, "sound_typing"))
        sound_typing = pnj_ref.sound_typing;
    if (current_speaker_index < array_length(actors_on_screen)) {
        var _sp = actors_on_screen[current_speaker_index];
        var _son_id = _sp.son_ligne;
        if (_son_id == "" || _son_id == undefined)
            _son_id = get_var(_sp, "son_parole", get_var(_sp.acteur_def, "son_defaut", ""));
        var _snd = dialogue_son_id_vers_asset(_sp.acteur_def, _son_id);
        if (_snd != -1) sound_typing = _snd;
    }

    var _b = get_var(_l, "box", dialogue_data.box);
    current_box.x = _b.x; current_box.y = _b.y;
    current_box.w = _b.w; current_box.h = _b.h;
    current_box.sprite = get_var(_b, "sprite", noone);

    dialogue_affiche = "";
    char_index = 0;
    char_timer = 0;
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
    
    sound_typing = snd_speach_text_test;
    if (_pnj != noone && instance_exists(_pnj) && variable_instance_exists(_pnj, "sound_typing")) {
        sound_typing = _pnj.sound_typing;
    }

    actors_on_screen = [];
    var _cast = get_var(_diag, "casting", []);
    for (var i=0; i<array_length(_cast); i++) {
        var _c = _cast[i];
        var _adef = __dialogue_acteur_def(get_var(_c, "acteur_id", ""));
        var _idle_nom = get_var(_c, "idle_spr", "");
        var _speak_nom = get_var(_c, "speak_spr", "");
        if (_idle_nom == "" && is_struct(_adef)) _idle_nom = get_var(_adef, "sprite_idle", "");
        if (_speak_nom == "" && is_struct(_adef)) _speak_nom = get_var(_adef, "sprite_dialogue", "");
        var _idle = is_string(_idle_nom) ? asset_get_index(_idle_nom) : _idle_nom;
        var _speak = is_string(_speak_nom) ? asset_get_index(_speak_nom) : _speak_nom;
        if (_idle == -1) _idle = noone;
        if (_speak == -1) _speak = noone;
        var _bg = get_var(_c, "bg_sprite", noone);
        if (is_string(_bg)) { var _bi = asset_get_index(_bg); _bg = (_bi != -1) ? _bi : noone; }
        array_push(actors_on_screen, {
            nom: get_var(_c, "nom", is_struct(_adef) ? get_var(_adef, "nom", "") : ""),
            idle_spr: _idle,
            speak_spr: _speak,
            bg_sprite: _bg,
            x: get_var(_c, "x", 320), y: get_var(_c, "y", 300),
            scale_x: get_var(_c, "scale_x", 1),
            acteur_def: _adef,
            son_parole: get_var(_c, "son_parole", is_struct(_adef) ? get_var(_adef, "son_defaut", "") : ""),
            son_ligne: "",
            vitesse_parole: 0.2,
            vitesse_attente: 0.05,
            anim_frame: 0,
            ref_parole: undefined,
            ref_attente: undefined,
        });
    }
    dialogue_index = 0;
    charger_ligne(0);
}
