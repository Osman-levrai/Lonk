if (!active) exit;

var _bx = current_box.x;
var _by = current_box.y;
var _bw = current_box.w;
var _bh = current_box.h;

// --- 1. DESSIN DES ACTEURS ---
for (var i = 0; i < array_length(actors_on_screen); i++) {
    var _act = actors_on_screen[i];
    var _is_speaker = (i == current_speaker_index);
    var _col = _is_speaker ? c_white : c_gray;
    
    var _idle = _act.idle_spr;
    var _speak = _act.speak_spr;
    if (variable_struct_exists(_act, "ref_attente") && is_struct(_act.ref_attente))
        _idle = dialogue_resoudre_sprite_ref(_act.acteur_def, _act.ref_attente, _idle);
    if (variable_struct_exists(_act, "ref_parole") && is_struct(_act.ref_parole))
        _speak = dialogue_resoudre_sprite_ref(_act.acteur_def, _act.ref_parole, _speak);

    var _spr = (_is_speaker && is_speaking) ? _speak : _idle;
    var _frm = floor(_act.anim_frame);

    if (sprite_exists(_spr)) {
        if (sprite_exists(_act.bg_sprite)) {
            var _p = 15;
            var _bgw = sprite_get_width(_spr) + (_p * 2);
            var _bgh = sprite_get_height(_spr) + (_p * 2);
            draw_sprite_stretched_ext(_act.bg_sprite, actor_bg_frame, _act.x - (_bgw/2), _act.y - _bgh + _p, _bgw, _bgh, _col, 1);
        }
        
        draw_sprite_ext(_spr, _frm, _act.x, _act.y, _act.scale_x, 1, 0, _col, 1);
    }
}

// --- DESSIN DE LA BOX ---
if (sprite_exists(current_box.sprite)) {
    draw_sprite_stretched(current_box.sprite, box_frame, _bx, _by, _bw, _bh);
}


// --- DESSIN DU TEXTE RICHE ---
var _margin = 35;
var _max_w = _bw - (_margin * 2);

draw_text_rich(_bx + _margin, _by + _margin, dialogue_complet, _max_w, char_index);

// Choix en fin de dialogue
if (choix_mode && array_length(choix_list) > 0) {
    draw_set_font(fnt_base);
    draw_set_halign(fa_left);
    var _cy = _by + _bh + 12;
    for (var _ci = 0; _ci < array_length(choix_list); _ci++) {
        var _lbl = choix_list[_ci].label;
        var _txt = is_struct(_lbl) ? (variable_struct_get(_lbl, global.langue) ?? _lbl.fr) : string(_lbl);
        draw_set_color(_ci == choix_index ? c_yellow : c_white);
        draw_text(_bx + _margin, _cy + (_ci * 28), (_ci == choix_index ? "> " : "  ") + _txt);
    }
    draw_set_color(c_white);
}
