if (!visible_dialogue) exit;

/// === BOX ===
draw_set_alpha(0.85);
draw_set_color(c_black);
draw_roundrect(box_x1, box_y1, box_x2, box_y2, false);
draw_set_alpha(1);

/// === SPRITE ===
if (sprite_dialogue_index != -1) {
    draw_sprite(
        sprites_dialogue[sprite_dialogue_index],
        image_index,
        box_x1 - 64,
        box_y2 - 64
    );
}

/// === TEXTE ===
draw_set_color(c_white);
draw_text_ext(
    box_x1 + 20,
    box_y1 + 20,
    dialogue_affiche,
    -1,
    max_width
);
