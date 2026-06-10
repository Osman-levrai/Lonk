// ===============================
// Draw GUI Event — obj_menu_parent
// ===============================
if (!actif && !tjrs_visible) exit;

draw_self();

var base_x = gui_x;
var base_y = gui_y;

draw_set_halign(fa_center);
draw_set_valign(fa_middle);

for (var i = 0; i < array_length(boutons); i++) {
    var b = boutons[i];

    var pos_x = base_x + b.x_offset;
    var pos_y = base_y + b.y_offset;

    // Résolution multilingue — struct ou string directe
    var texte_resolu = resoudre_texte(b);
    var has_text     = (texte_resolu != "");

    if (variable_instance_exists(b, "font")) draw_set_font(b.font);
    else draw_set_font(-1);

    // -- Dimensions --
    var w_target = 0;
    var h_target = 0;

    if (b.largeur_fixe != -1) {
        w_target = b.largeur_fixe;
    } else if (has_text) {
        w_target = string_width_ext(texte_resolu, b.sep_texte, b.largeur_max_texte) + (b.padding_x * 2);
    } else {
        w_target = sprite_get_width(b.sprite_index);
    }

    if (b.hauteur_fixe != -1) {
        h_target = b.hauteur_fixe;
    } else if (has_text) {
        h_target = string_height_ext(texte_resolu, b.sep_texte, b.largeur_max_texte) + (b.padding_y * 2);
    } else {
        h_target = sprite_get_height(b.sprite_index);
    }

    // -- Scale --
    var spr_w   = sprite_get_width(b.sprite_index);
    var spr_h   = sprite_get_height(b.sprite_index);
    var scale_x = (spr_w > 0) ? (w_target / spr_w) : 1;
    var scale_y = (spr_h > 0) ? (h_target / spr_h) : 1;

    if (index == i) {
        scale_x *= 1.05;
        scale_y *= 1.05;
    }

    // -- Sprite --
    draw_sprite_ext(b.sprite_index, b.image_index, pos_x, pos_y, scale_x, scale_y, 0, c_white, 1);

    // -- Texte --
    if (has_text) {
        var _col = variable_instance_exists(b, "text_color") ? b.text_color : c_white;
        draw_text_ext_color(
            pos_x, pos_y,
            texte_resolu,
            b.sep_texte, b.largeur_max_texte,
            _col, _col, _col, _col, 1
        );
    }
}

draw_set_halign(fa_left);
draw_set_valign(fa_top);
draw_set_color(c_white);