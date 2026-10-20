// obj_turnBasedController — Draw 64 Event
aventure_gui_ortho();

// --- Écran de fin (voir docs/03-combat.md) ---
if (etat_combat == "FIN") {
    combat_fin_draw(combat_fin_modele_combat());
    exit;
}

if (etat_combat != "PLANNING" && current_text != "") {
    var gw = display_get_gui_width();
    var gh = display_get_gui_height();
    var _stats = variable_instance_exists(id, "current_stats") ? current_stats : "";
    var _y1 = (_stats != "") ? gh * 0.36 : gh * 0.4;
    var _y2 = (_stats != "") ? gh * 0.56 : gh * 0.5;

    draw_set_alpha(0.7);
    draw_set_color(c_black);
    draw_rectangle(0, _y1, gw, _y2, false);
    draw_set_alpha(1.0);

    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_color(c_white);
    draw_text(gw / 2, (_stats != "") ? gh * 0.41 : gh * 0.45, current_text);
    if (_stats != "") {
        draw_set_color(make_color_rgb(255, 220, 140));
        draw_text_ext(gw / 2, gh * 0.48, _stats, 18, gw * 0.86);
    }
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(c_white);
}

var _all_fx = get_tous_acteurs();
for (var i = 0; i < array_length(_all_fx); i++) {
    var _info = _all_fx[i];
    var _a = _info.acteur;
    if (!instance_exists(_a)) continue;
    if (!variable_instance_exists(_a, "talent_fx_timer") || _a.talent_fx_timer <= 0) continue;

    if (!variable_instance_exists(_a, "talent_fx_sprite") || _a.talent_fx_sprite < 0) continue;
    var _spr = _a.talent_fx_sprite;
    var _frame = get_talent_fx_draw_frame(_a, _spr);

    var _p = get_pos_terrain_case(_info.case_, _info.slot, display_get_gui_width(), display_get_gui_height());
    var _off_x = variable_instance_exists(_a, "x_offset") ? _a.x_offset : 0;
    var _off_y = variable_instance_exists(_a, "y_offset") ? _a.y_offset : 0;
    var _tf = combat_cam_transform_pos(_p.x + _off_x, _p.y + _off_y);
    var _sc = variable_struct_exists(_tf, "scale") ? _tf.scale : 1;
    draw_sprite_ext(_spr, _frame, _tf.x, _tf.y - 42 * _sc, _sc, _sc, 0, c_white, 1);
}

combat_ordre_egalite_draw(id);
combat_ordre_hud_draw();
combat_planning_ui_draw();
combat_debug_draw();
combat_debug_draw_hud_badge();
data_toast_draw();
