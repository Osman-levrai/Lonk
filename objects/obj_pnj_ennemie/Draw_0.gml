// obj_pnj_ennemie — dessin (sans prompt combat)

draw_self();

if (!vaincu && max_hp > 0) {
    ow_draw_barre_hp(x, y, sprite_index, hp, max_hp, image_yscale);
}

if (vaincu) {
    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_color(c_gray);
    draw_text(x, bbox_top - 4, "Vaincu");
    draw_set_halign(fa_left);
}
