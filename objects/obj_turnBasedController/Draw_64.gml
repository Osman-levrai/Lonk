// obj_turnBasedController — Draw 64 Event

// --- Écran de fin de combat ---
if (etat_combat == "FIN") {
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();

    draw_set_alpha(0.8);
    draw_set_color(c_black);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1.0);

    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    var _titre = "DÉFAITE...";
    var _col = c_red;
    if (combat_resultat == "victoire")     { _titre = "VICTOIRE !";  _col = c_yellow; }
    else if (combat_resultat == "capture") { _titre = "CAPTURÉ !";   _col = c_aqua; }
    draw_set_color(_col);
    draw_text(_gw / 2, _gh * 0.42, _titre);

    draw_set_color(c_white);
    draw_text(_gw / 2, _gh * 0.55, "Appuyez sur ACCEPTER pour continuer");
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    exit;
}

if (etat_combat != "PLANNING" && current_text != "") {
    var gw = display_get_gui_width();
    var gh = display_get_gui_height();
    
    // Bandeau noir semi-transparent
    draw_set_alpha(0.7);
    draw_set_color(c_black);
    draw_rectangle(0, gh * 0.4, gw, gh * 0.5, false);
    draw_set_alpha(1.0);
    
    // Texte de l'action
    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_color(c_white);
    draw_text(gw / 2, gh * 0.45, current_text);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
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
    draw_sprite_ext(_spr, _frame, _p.x + _off_x, _p.y + _off_y - 42, 1, 1, 0, c_white, 1);
}

combat_debug_draw();
