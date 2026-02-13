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
    
    // On choisit le sprite, mais on utilise TOUJOURS portrait_frame pour l'animation
    var _spr = (_is_speaker && is_speaking) ? _act.speak_spr : _act.idle_spr;

    if (sprite_exists(_spr)) {
        // Dessin du Fond (9-slice)
        if (sprite_exists(_act.bg_sprite)) {
            var _p = 15;
            var _bgw = sprite_get_width(_spr) + (_p * 2);
            var _bgh = sprite_get_height(_spr) + (_p * 2);
            draw_sprite_stretched_ext(_act.bg_sprite, actor_bg_frame, _act.x - (_bgw/2), _act.y - _bgh + _p, _bgw, _bgh, _col, 1);
        }
        
        // Dessin du Perso (Animation continue pour tous !)
        draw_sprite_ext(_spr, portrait_frame, _act.x, _act.y, _act.scale_x, 1, 0, _col, 1);
    }
}

// --- DESSIN DE LA BOX ---
if (sprite_exists(current_box.sprite)) {
    draw_sprite_stretched(current_box.sprite, box_frame, _bx, _by, _bw, _bh);
}

// --- DESSIN DU TEXTE (FITTING PARFAIT) ---
var _padding_x = 40; // Marge à gauche et à droite
var _padding_y = 30; // Marge en haut et en bas
var _sep = 28;       // Espace entre les lignes

draw_set_font(fnt_base);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
draw_set_color(c_white);

// La largeur max est la largeur de la box MOINS les deux marges
var _max_w = _bw - (_padding_x * 2);

// On dessine le texte à l'intérieur de ces limites
draw_text_ext(_bx + _padding_x, _by + _padding_y, dialogue_affiche, _sep, _max_w);
