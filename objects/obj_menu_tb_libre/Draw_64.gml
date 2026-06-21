if (!actif) exit;

var gw = display_get_gui_width();
var gh = display_get_gui_height();

combat_hud_fond_terrain();
combat_hud_bandeau_haut("TOUR PAR TOUR LIBRE", "Composez vos équipes et choisissez le mode");

var _phases = ["Équipe Joueur", "Équipe Ennemi", "Mode de jeu"];
var _phase_col = (phase == 0) ? make_color_rgb(120, 200, 255) : make_color_rgb(90, 100, 130);
var _phase_col2 = (phase == 1) ? make_color_rgb(255, 140, 120) : make_color_rgb(90, 100, 130);
var _phase_col3 = (phase == 2) ? make_color_rgb(200, 255, 140) : make_color_rgb(90, 100, 130);

draw_set_font(fnt_base);
draw_set_halign(fa_center);
draw_set_color(_phase_col);
draw_text(gw * 0.5 - 180, 72, "① " + _phases[0]);
draw_set_color(_phase_col2);
draw_text(gw * 0.5, 72, "② " + _phases[1]);
draw_set_color(_phase_col3);
draw_text(gw * 0.5 + 180, 72, "③ " + _phases[2]);

if (phase < 2) {
    var _camp = camp_edit();
    var _titre = (_camp == "joueur") ? "CAMP JOUEUR" : "CAMP ENNEMI";
    var _border = (_camp == "joueur")
        ? make_color_rgb(70, 130, 200)
        : make_color_rgb(200, 90, 80);

    combat_hud_panel(24, 100, gw / 2 - 16, gh - 100, _border);
    combat_hud_panel(gw / 2 + 16, 100, gw - 24, gh - 100, make_color_rgb(60, 80, 120));

    draw_set_halign(fa_center);
    draw_set_color(make_color_rgb(255, 230, 140));
    draw_text(gw * 0.25, 112, _titre);
    draw_text(gw * 0.75, 112, (liste_type() == "dresseur") ? "DRESSEURS" : "CRÉATURES");

    // Aperçu sprite
    var _ptype = liste_type();
    var _pid = (preview_id != "") ? preview_id : slot_id_actuel();
    var _spr = combat_libre_sprite(_ptype, _pid);
    if (_spr != -1 && sprite_exists(_spr)) {
        var _px = gw * 0.25;
        var _py = gh - 200;
        draw_sprite_ext(_spr, 0, _px, _py, 2.5, 2.5, 0, c_white, 1);
        draw_set_color(c_white);
        draw_set_halign(fa_center);
        draw_text(_px, _py + 56, combat_libre_nom(_ptype, _pid));
        if (_ptype == "creature") {
            draw_set_color(make_color_rgb(180, 200, 255));
            draw_text(_px, _py + 76, combat_libre_type_aff(_pid));
        }
    }

    draw_set_halign(fa_left);
    draw_set_color(make_color_rgb(160, 170, 200));
    draw_text(36, gh - 72, "Shift + ↑↓ : défiler la liste");

    // Surbrillance du slot actif
    if (phase < 2) {
        var _sx = gui_x - 220;
        var _sy = gui_y - 200 + slot_focus * 52;
        draw_set_alpha(0.25);
        draw_set_color(make_color_rgb(255, 220, 100));
        draw_rectangle(_sx - 140, _sy - 22, _sx + 140, _sy + 22, false);
        draw_set_alpha(1);
    }
} else {
    combat_hud_panel(gw / 2 - 220, 100, gw / 2 + 220, gh - 100, make_color_rgb(90, 110, 160));
    draw_set_halign(fa_center);
    draw_set_color(make_color_rgb(255, 230, 140));
    draw_text(gw / 2, 118, "MODE & INTELLIGENCE ARTIFICIELLE");

    if (global.combat_libre.mode != "p1_p2") {
        var _chl = combat_libre_libelle_camp(global.combat_libre.camp_humain);
        draw_set_color(make_color_rgb(180, 220, 255));
        draw_text(gw / 2, 148, "Vous contrôlez : " + string(variable_struct_get(_chl, global.langue)));
    }

    var _ml = combat_libre_libelle_mode(global.combat_libre.mode);
    draw_set_color(c_white);
    draw_text(gw / 2, gh - 120, "Mode : " + string(variable_struct_get(_ml, global.langue)));
    if (global.combat_libre.mode != "p1_p2") {
        var _il = combat_libre_libelle_ia(global.combat_libre.ia_type);
        draw_text(gw / 2, gh - 92, "IA : " + string(variable_struct_get(_il, global.langue)));
    }
}

event_inherited();
