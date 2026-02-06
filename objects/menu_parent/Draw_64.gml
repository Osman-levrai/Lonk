// ===============================
// Draw GUI Event — obj_menu_parent
// ===============================

if (!actif && !tjrs_visible) exit;

draw_self(); // Fond du menu

var base_x = x; 
var base_y = y;

draw_set_halign(fa_center);
draw_set_valign(fa_middle);

for (var i = 0; i < array_length(boutons); i++) {
    var b = boutons[i];
    var pos_x = base_x + b.x_offset;
    var pos_y = base_y + b.y_offset;

    // --- 1. CALCUL DES DIMENSIONS CIBLES ---
    
    // Détection du texte
    var has_text = (variable_instance_exists(b, "texte") && b.texte != "");
    var w_target = 0;
    var h_target = 0;
    
    // Config Font
    if (variable_instance_exists(b, "font")) draw_set_font(b.font);
    else draw_set_font(-1);

    // -- LARGEUR --
    if (b.largeur_fixe != -1) {
        // Cas 1 : Largeur forcée
        w_target = b.largeur_fixe;
    } 
    else if (has_text) {
        // Cas 2 : Auto (Texte + Padding)
        var txt_w = string_width_ext(b.texte, b.sep_texte, b.largeur_max_texte);
        w_target = txt_w + (b.padding_x * 2);
    } 
    else {
        // Cas 3 : Pas de texte, pas de fix = Taille du Sprite originale
        w_target = sprite_get_width(b.sprite_index);
    }

    // -- HAUTEUR --
    if (b.hauteur_fixe != -1) {
        h_target = b.hauteur_fixe;
    } 
    else if (has_text) {
        var txt_h = string_height_ext(b.texte, b.sep_texte, b.largeur_max_texte);
        h_target = txt_h + (b.padding_y * 2);
    } 
    else {
        h_target = sprite_get_height(b.sprite_index);
    }

    // --- 2. CALCUL DU RATIO (SCALE) ---
    var spr_w = sprite_get_width(b.sprite_index);
    var spr_h = sprite_get_height(b.sprite_index);
    
    // Protection division par zéro
    var scale_x = (spr_w > 0) ? (w_target / spr_w) : 1;
    var scale_y = (spr_h > 0) ? (h_target / spr_h) : 1;

    // Effet de survol (Zoom léger optionnel)
    if (index == i) {
        scale_x *= 1.05;
        scale_y *= 1.05;
    }

    // --- 3. DESSIN DU BOUTON (SPRITE ÉTIRÉ) ---
    // N'oublie pas d'activer le NINE-SLICE sur le sprite pour que ça soit joli !
    draw_sprite_ext(
        b.sprite_index,
        b.image_index,
        pos_x,
        pos_y,
        scale_x,
        scale_y,
        0,
        c_white,
        1
    );

    // --- 4. DESSIN DU TEXTE (SI IL EXISTE) ---
    if (has_text) {
        var _col = variable_instance_exists(b, "text_color") ? b.text_color : c_white;
        
        draw_text_ext_color(
            pos_x, 
            pos_y, 
            b.texte, 
            b.sep_texte, 
            b.largeur_max_texte, 
            _col, _col, _col, _col, 
            1
        );
    }
}

// Reset
draw_set_halign(fa_left);
draw_set_valign(fa_top);
draw_set_color(c_white);