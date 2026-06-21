// ============================================================
// scr_combat_hud — Helpers visuels pour le combat tactique
// ============================================================

/// @description Fond HUD fixe (écran) — ne subit jamais le zoom combat.
function combat_hud_fond_terrain() {
    var gw = display_get_gui_width();
    var gh = display_get_gui_height();
    var _zoom_actif = combat_cam_is_active();

    draw_set_alpha(1);
    draw_set_color(make_color_rgb(10, 12, 22));
    draw_rectangle(0, 0, gw, gh, false);

    if (!_zoom_actif) {
        draw_set_color(make_color_rgb(16, 22, 38));
        draw_rectangle(0, 0, gw * 0.5, gh, false);
        draw_set_color(make_color_rgb(32, 14, 18));
        draw_rectangle(gw * 0.5, 0, gw, gh, false);

        draw_set_color(make_color_rgb(35, 40, 60));
        draw_rectangle(gw * 0.5 - 1, 20, gw * 0.5 + 1, gh - 20, false);
        draw_set_color(make_color_rgb(70, 78, 110));
        draw_line(gw * 0.5, 28, gw * 0.5, gh - 28);

        var labels = ["G", "C", "D", "G", "C", "D"];
        var _cols_x = [gw * 0.08, gw * 0.21, gw * 0.34, gw * 0.66, gw * 0.79, gw * 0.92];
        draw_set_font(fnt_base);
        draw_set_halign(fa_center);
        draw_set_valign(fa_top);
        for (var c = 0; c <= 5; c++) {
            var _camp_joueur = (c <= 2);
            draw_set_color(_camp_joueur ? make_color_rgb(80, 130, 200) : make_color_rgb(200, 90, 90));
            draw_text(_cols_x[c], 10, labels[c]);
        }
    } else {
        // Pendant le zoom : fond uni + séparateur fixe (taille écran constante)
        draw_set_color(make_color_rgb(14, 16, 26));
        draw_rectangle(0, 0, gw, gh, false);
        draw_set_color(make_color_rgb(45, 52, 78));
        draw_rectangle(gw * 0.5 - 1, 0, gw * 0.5 + 1, gh, false);
    }

    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(c_white);
    draw_set_alpha(1);
}

/// @description Panneau opaque avec bordure (fond UI, ne masque pas les boutons par-dessus).
function combat_hud_panel(_x1, _y1, _x2, _y2, _border = make_color_rgb(70, 90, 140)) {
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(14, 18, 32));
    draw_rectangle(_x1, _y1, _x2, _y2, false);
    draw_set_color(_border);
    draw_rectangle(_x1, _y1, _x2, _y2, true);
    draw_set_color(make_color_rgb(45, 55, 85));
    draw_rectangle(_x1 + 1, _y1 + 1, _x2 - 1, _y2 - 1, true);
    draw_set_color(c_white);
}

/// @description Barre de PV centrée.
function combat_hud_barre_hp(_cx, _y, _hp, _hp_max, _w = 84) {
    if (_hp_max <= 0) return;
    var bh = 8;
    var ratio = clamp(_hp / _hp_max, 0, 1);
    var x1 = _cx - _w / 2;
    var x2 = _cx + _w / 2;
    var col = merge_color(c_red, c_lime, ratio);

    draw_set_color(c_black);
    draw_rectangle(x1 - 2, _y - 2, x2 + 2, _y + bh + 2, false);
    draw_set_color(make_color_rgb(24, 28, 42));
    draw_rectangle(x1, _y, x2, _y + bh, false);
    draw_set_color(col);
    draw_rectangle(x1, _y, x1 + _w * ratio, _y + bh, false);
    draw_set_alpha(0.3);
    draw_set_color(c_white);
    draw_rectangle(x1, _y, x2, _y + 2, false);
    draw_set_alpha(1);
    draw_set_color(c_white);
}

/// @description Bannière de tour en bas de l'écran.
function combat_hud_banniere_tour(_titre, _sous_titre = "") {
    var gw = display_get_gui_width();
    var gh = display_get_gui_height();
    var bw = min(gw - 80, 520);
    var bh = (_sous_titre != "") ? 54 : 38;
    var by = gh - 28;
    combat_hud_panel(gw / 2 - bw / 2, by - bh / 2, gw / 2 + bw / 2, by + bh / 2, make_color_rgb(170, 150, 55));
    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_color(make_color_rgb(255, 225, 100));
    draw_text(gw / 2, by - (_sous_titre != "" ? 9 : 0), _titre);
    if (_sous_titre != "") {
        draw_set_color(c_white);
        draw_text(gw / 2, by + 11, _sous_titre);
    }
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(c_white);
}

/// @description Bandeau d'info en haut (ciblage, etc.).
function combat_hud_bandeau_haut(_titre, _sous = "") {
    var gw = display_get_gui_width();
    combat_hud_panel(16, 8, gw - 16, (_sous != "") ? 58 : 36, make_color_rgb(90, 110, 170));
    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_color(c_white);
    draw_text(gw / 2, 14, _titre);
    if (_sous != "") {
        draw_set_color(make_color_rgb(200, 200, 220));
        draw_text(gw / 2, 34, _sous);
    }
    draw_set_halign(fa_left);
}

/// @description Titre de section dans un panneau latéral.
function combat_hud_titre_section(_x, _y, _texte) {
    draw_set_color(make_color_rgb(130, 150, 210));
    draw_text(_x, _y, "— " + _texte + " —");
}

/// @description Bannière de tour courante (lit obj_combat).
function combat_hud_banniere_tour_actuelle() {
    if (!instance_exists(obj_combat)) return;
    var oc = obj_combat;
    if (array_length(oc.sequence) == 0) return;

    var etape        = oc.sequence[oc.sequence_index];
    var est_dresseur = (etape == "dresseur");
    var dresseur_actif = (oc.tour_actuel == "joueur") ? oc.dresseur_joueur : oc.dresseur_ennemie;
    var nom_acteur = "";
    if (est_dresseur) {
        nom_acteur = oc.langue_get(dresseur_actif.name);
    } else {
        var idx = get_creature_index(etape);
        var _c = combat_get_creature(oc.tour_actuel, idx);
        nom_acteur = instance_exists(_c) ? oc.langue_get(_c.name) : "?";
    }
    var _titre;
    if (variable_global_exists("combat_pvp") && global.combat_pvp) {
        _titre = (oc.tour_actuel == "joueur") ? "Joueur 1" : "Joueur 2";
    } else if (combat_camp_est_humain(oc.tour_actuel)) {
        _titre = "Votre tour";
    } else {
        _titre = "Tour IA";
    }
    combat_hud_banniere_tour(
        _titre,
        nom_acteur + " agit"
    );
}

/// @description Terrain + bannière (couche arrière des sous-menus combat).
function combat_hud_dessiner_scene(_surlignage = []) {
    scr_draw_terrain(_surlignage);
    combat_hud_banniere_tour_actuelle();
    draw_set_alpha(1);
    draw_set_color(c_white);
}

function combat_avertissement_ouvert() {
    return instance_exists(obj_combat)
        && instance_exists(obj_combat.menu_avertissement)
        && obj_combat.menu_avertissement.actif;
}
