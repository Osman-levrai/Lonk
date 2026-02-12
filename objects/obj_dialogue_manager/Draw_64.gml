if (!active) exit;

var _bx = current_box.x;
var _by = current_box.y;
var _bw = current_box.w;
var _bh = current_box.h;
var _pad = 15;

// 1. FONDS + PORTRAITS (Dynamiques)
for (var i = 0; i < array_length(actors_on_screen); i++) {
    var _act = actors_on_screen[i];
    var _col = (i == current_speaker_index) ? c_white : c_gray;
    var _img = (i == current_speaker_index) ? portrait_frame : 0;

    // Fond 9-slice
    if (sprite_exists(_act.bg_sprite)) {
        var _bg_w = sprite_get_width(_act.sprite) + (_pad * 2);
        var _bg_h = sprite_get_height(_act.sprite) + (_pad * 2);
        draw_sprite_stretched_ext(_act.bg_sprite, actor_bg_frame, _act.x - (_bg_w/2), _act.y - _bg_h + _pad, _bg_w, _bg_h, _col, 1);
    }

    // Perso (Le sprite change ici !)
    if (sprite_exists(_act.sprite)) {
        draw_sprite_ext(_act.sprite, _img, _act.x, _act.y, _act.scale_x, 1, 0, _col, 1);
    }
}

// 2. LA BOX
var _box_spr = sprite_exists(current_box.sprite) ? current_box.sprite : spr_rpg_proto_menu;
draw_sprite_stretched(_box_spr, box_frame, _bx, _by, _bw, _bh);

// 3. LE TEXTE
draw_set_color(c_white);
draw_text_ext(_bx + 25, _by + 25, dialogue_affiche, 28, _bw - 50);