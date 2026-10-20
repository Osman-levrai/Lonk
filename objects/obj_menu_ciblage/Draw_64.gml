aventure_gui_ortho();
if (!actif) exit;

var gw = display_get_gui_width();
var gh = display_get_gui_height();
var move = move_ref;
if (move == noone) exit;

var _is_terrain = combat_move_is_terrain(move) || (mode_ciblage == "terrain_place");
var labels_cases = ["G Soi", "C Soi", "D Soi", "G Ennemi", "C Ennemi", "D Ennemi"];

// ---------------------------------------------------------------
//  Surlignage selon le range (sauf terrain — aperçu dédié)
// ---------------------------------------------------------------
var surlignage = [];
if (!_is_terrain) {
switch (move.range) {

    case "soi":
        var _soi_draw = noone;
        if (instance_exists(obj_combat)) _soi_draw = obj_combat.combat_get_acteur_planification();
        if (instance_exists(_soi_draw)) {
            array_push(surlignage, { acteur: _soi_draw, couleur: c_yellow });
        }
        break;

    case "all":
        var nb_j = min(obj_combat.nb_actives, array_length(obj_combat.equipe_joueur.creatures));
        var nb_e = min(obj_combat.nb_actives, array_length(obj_combat.equipe_ennemi.creatures));
        for (var i = 0; i < nb_j; i++)
            array_push(surlignage, { acteur: obj_combat.equipe_joueur.creatures[i], couleur: c_yellow });
        for (var i = 0; i < nb_e; i++)
            array_push(surlignage, { acteur: obj_combat.equipe_ennemi.creatures[i], couleur: c_yellow });
        array_push(surlignage, { acteur: obj_combat.dresseur_joueur,  couleur: c_yellow });
        array_push(surlignage, { acteur: obj_combat.dresseur_ennemie, couleur: c_yellow });
        break;

    case "ennemies":
        var eq_adv = (obj_combat.tour_actuel == "joueur") ? obj_combat.equipe_ennemi : obj_combat.equipe_joueur;
        var dr_adv = (obj_combat.tour_actuel == "joueur") ? obj_combat.dresseur_ennemie : obj_combat.dresseur_joueur;
        var nb_adv = min(obj_combat.nb_actives, array_length(eq_adv.creatures));
        for (var i = 0; i < nb_adv; i++)
            array_push(surlignage, { acteur: eq_adv.creatures[i], couleur: c_yellow });
        array_push(surlignage, { acteur: dr_adv, couleur: c_yellow });
        break;

    case "solo":
        var _solo = _acteur_du_curseur();
        if (instance_exists(_solo)) {
            array_push(surlignage, { acteur: _solo, couleur: c_yellow });
        }
        break;

    case "double":
        for (var i = 0; i < array_length(cibles_selectionnees); i++)
            array_push(surlignage, { acteur: cibles_selectionnees[i], couleur: c_lime });
        var _dbl = _acteur_du_curseur();
        if (instance_exists(_dbl)) {
            array_push(surlignage, { acteur: _dbl, couleur: c_yellow });
        }
        break;

    case "double_colle":
        // Surligne les acteurs dans le radius
		
        var acteurs_radius = get_acteurs_en_radius(curseur_zone, move.radius);
        for (var i = 0; i < array_length(acteurs_radius); i++)
            array_push(surlignage, { acteur: acteurs_radius[i], couleur: c_yellow });

        // Gros rectangle sur les 3 cases du radius
        draw_set_color(make_color_rgb(255, 200, 0));
        draw_set_alpha(0.25);
        var c_min = max(0, curseur_zone - 1);
        var c_max = min(5, curseur_zone + 1);
        var pos_gauche = combat_cam_transform_pos_struct(get_pos_terrain_case(c_min, 1, gw, gh));
        var pos_droite = combat_cam_transform_pos_struct(get_pos_terrain_case(c_max, 1, gw, gh));
        draw_rectangle(pos_gauche.x - 50, 0, pos_droite.x + 50, gh, false);
        draw_set_alpha(1);
        break;

    case "zone":
        // Surligne les acteurs sur la case
        var acteurs_zone = get_acteurs_en_case(curseur_zone);
        for (var i = 0; i < array_length(acteurs_zone); i++)
            array_push(surlignage, { acteur: acteurs_zone[i], couleur: c_yellow });

        // Gros rectangle sur la case entière (toute la hauteur)
        draw_set_color(make_color_rgb(255, 200, 0));
        draw_set_alpha(0.25);
        var pos_zone = combat_cam_transform_pos_struct(get_pos_terrain_case(curseur_zone, curseur.slot, gw, gh));
        draw_rectangle(pos_zone.x - 50, 0, pos_zone.x + 50, gh, false);
        draw_set_alpha(1);
        break;

    case "ligne":
        var _camp_adv_l = (obj_combat.tour_actuel == "joueur") ? "ennemi" : "joueur";
        var acteurs_ligne = get_acteurs_en_ligne(curseur.slot, _camp_adv_l);
        for (var li = 0; li < array_length(acteurs_ligne); li++)
            array_push(surlignage, { acteur: acteurs_ligne[li], couleur: c_yellow });

        draw_set_color(make_color_rgb(255, 200, 0));
        draw_set_alpha(0.25);
        var pos_l_g = combat_cam_transform_pos_struct(get_pos_terrain_case((_camp_adv_l == "joueur") ? 0 : 3, curseur.slot, gw, gh));
        var pos_l_d = combat_cam_transform_pos_struct(get_pos_terrain_case((_camp_adv_l == "joueur") ? 2 : 5, curseur.slot, gw, gh));
        var _ly = pos_l_g.y - 40;
        draw_rectangle(pos_l_g.x - 50, _ly, pos_l_d.x + 50, _ly + 80, false);
        draw_set_alpha(1);
        break;
}
}

combat_hud_fond_terrain();
scr_draw_terrain(surlignage);

if (_is_terrain) {
    var _dims = combat_terrain_move_dims(move);
    combat_terrain_draw_preview(terrain_preview.case0, terrain_preview.slot0, _dims.w, _dims.h, _dims.id);
}

combat_hud_banniere_tour_actuelle();

// ---------------------------------------------------------------
//  HUD — bandeau + instructions
// ---------------------------------------------------------------
draw_set_font(fnt_base);
var _sous = "";
if (_is_terrain) {
    _sous = ciblage_terrain_label();
} else if (move.range != "all" && move.range != "ennemies") {
    _sous = labels_cases[curseur_zone];

    if (move.range == "zone") {
        var acteurs_survol = get_acteurs_en_case(curseur_zone);
        var nb = array_length(acteurs_survol);
        if (nb > 0) {
            var noms = "";
            for (var i = 0; i < nb; i++) {
                if (i > 0) noms += ", ";
                noms += acteurs_survol[i].name[$ global.langue];
            }
            _sous += "  ·  " + noms;
        } else {
            _sous += "  ·  Case vide";
        }
    } else if (move.range == "double_colle") {
        _sous += "  ·  Cibles : " + string(array_length(get_acteurs_en_radius(curseur_zone, move.radius)));
    } else if (move.range == "ligne") {
        var _camp_adv_l = (obj_combat.tour_actuel == "joueur") ? "ennemi" : "joueur";
        var _ligne = get_acteurs_en_ligne(curseur.slot, _camp_adv_l);
        _sous = "Ligne " + _slot_label(curseur.slot) + "  ·  " + string(array_length(_ligne)) + " cible(s)";
    } else {
        var _cur = _acteur_du_curseur();
        if (instance_exists(_cur)) {
            _sous += "  ·  " + _cur.name[$ global.langue]
                + "  HP:" + string(_cur.hp) + "/" + string(_cur.hp_max);
        } else {
            _sous += "  ·  Ligne " + _slot_label(curseur.slot) + " vide";
        }
    }
}

combat_hud_bandeau_haut(move.nom[$ global.langue], _sous);

var _desc_cible = "";
if (variable_instance_exists(move, "description")) _desc_cible = combat_menu_texte(move.description);
if (_desc_cible != "" && mode_ciblage != "retarget") {
    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_color(make_color_rgb(210, 215, 230));
    draw_text_ext(gw / 2, 52, _desc_cible, 18, min(780, gw - 80));
    draw_set_halign(fa_left);
    draw_set_color(c_white);
}

if (mode_ciblage == "retarget") {
    var _bw = min(gw - 40, 520);
    var _bx1 = gw / 2 - _bw / 2;
    combat_hud_panel(_bx1, 62, _bx1 + _bw, 118, make_color_rgb(200, 50, 50));
    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_color(c_red);
    draw_text(gw / 2, 72, "⚠ Cible KO !");
    draw_set_color(make_color_rgb(255, 200, 200));
    draw_text(gw / 2, 94, "Choisissez une autre cible pour continuer l'attaque");
    draw_set_halign(fa_left);
    draw_set_color(c_white);
}

var _bas = "";
if (_is_terrain) {
    _bas = "Déplace le terrain  |  ←→ ↑↓ ou souris  |  CLIC ou ENTRÉE placer  |  PAUSE retour";
} else if (mode_ciblage == "retarget") {
    _bas = "←→ ↑↓ naviguer  |  ENTRÉE confirmer  |  ÉCHAP annuler l'attaque";
} else if (move.range == "double") {
    _bas = "Sélectionne " + string(2 - array_length(cibles_selectionnees)) + " cible(s)";
} else if (move.range == "double_colle") {
    _bas = "Survol = viser  |  ←→ colonnes  ↑↓ lignes  |  CLIC ou ENTRÉE confirmer";
} else if (move.range == "zone") {
    _bas = "Survol = viser  |  ←→ colonnes  ↑↓ lignes  |  CLIC ou ENTRÉE confirmer";
} else if (move.range == "ligne") {
    _bas = "Survol = viser la ligne  |  ↑↓ ou souris  |  CLIC ou ENTRÉE confirmer";
} else if (move.range == "all") {
    _bas = "Toute la scène  |  CLIC ou ENTRÉE confirmer  |  PAUSE retour";
} else if (move.range == "ennemies") {
    _bas = "Tout le camp adverse  |  CLIC ou ENTRÉE confirmer  |  PAUSE retour";
} else if (move.range == "soi") {
    _bas = "Sur vous  |  CLIC ou ENTRÉE confirmer  |  PAUSE retour";
} else {
    _bas = "←→ équipe adverse (même ligne)  |  ↑↓ ordre équipe  |  PAUSE = Retour";
}
combat_hud_panel(16, gh - 36, gw - 16, gh - 8, make_color_rgb(70, 80, 110));
draw_set_halign(fa_center);
draw_set_color(make_color_rgb(180, 185, 210));
draw_text(gw / 2, gh - 28, _bas);
draw_set_halign(fa_left);
draw_set_color(c_white);