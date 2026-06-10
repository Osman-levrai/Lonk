event_inherited();
if (!actif) exit;

var gw = display_get_gui_width();
var gh = display_get_gui_height();
var move = move_ref;
if (move == noone) exit;

var labels_cases = ["G Soi", "C Soi", "D Soi", "G Ennemi", "C Ennemi", "D Ennemi"];

// ---------------------------------------------------------------
//  Surlignage selon le range
// ---------------------------------------------------------------
var surlignage = [];
draw_text(10, 10, "range: " + string(move.range));
switch (move.range) {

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
        var acteurs_s = get_acteurs_sur_case(curseur_zone);
        if (array_length(acteurs_s) > 0) {
            sous_index = clamp(sous_index, 0, array_length(acteurs_s) - 1);
            array_push(surlignage, { acteur: acteurs_s[sous_index], couleur: c_yellow });
        }
        break;

    case "double":
        for (var i = 0; i < array_length(cibles_selectionnees); i++)
            array_push(surlignage, { acteur: cibles_selectionnees[i], couleur: c_lime });
        var acteurs_d = get_acteurs_sur_case(curseur_zone);
        if (array_length(acteurs_d) > 0) {
            sous_index = clamp(sous_index, 0, array_length(acteurs_d) - 1);
            array_push(surlignage, { acteur: acteurs_d[sous_index], couleur: c_yellow });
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
        var pos_gauche = get_pos_terrain_case(c_min, 1, gw, gh);
        var pos_droite = get_pos_terrain_case(c_max, 1, gw, gh);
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
        var pos_zone = get_pos_terrain_case(curseur_zone, 1, gw, gh);
        draw_rectangle(pos_zone.x - 50, 0, pos_zone.x + 50, gh, false);
        draw_set_alpha(1);
        break;
}

scr_draw_terrain(surlignage);

// ---------------------------------------------------------------
//  HUD — nom du move
// ---------------------------------------------------------------
draw_set_font(fnt_base);
draw_set_color(c_white);
draw_set_halign(fa_center);
draw_text(gw / 2, 10, move.nom[$ global.langue]);

// ---------------------------------------------------------------
//  Case survolée + infos
// ---------------------------------------------------------------
if (move.range != "all" && move.range != "ennemies") {

    draw_set_color(c_yellow);
    draw_text(gw / 2, 26, labels_cases[curseur_zone]);

    if (move.range == "zone") {
        // Affiche tous les acteurs sur la case
        var acteurs_survol = get_acteurs_en_case(curseur_zone);
        var nb = array_length(acteurs_survol);
        if (nb > 0) {
            var noms = "";
            for (var i = 0; i < nb; i++) {
                if (i > 0) noms += ", ";
                noms += acteurs_survol[i].name[$ global.langue];
            }
            draw_set_color(c_white);
            draw_text(gw / 2, 42, noms);
        } else {
            draw_set_color(make_color_rgb(150, 150, 150));
            draw_text(gw / 2, 42, "Case vide");
        }

    } else if (move.range == "double_colle") {
        // Affiche le nombre de cibles dans le radius
        var nb_radius = array_length(get_acteurs_en_radius(curseur_zone, move.radius));
        draw_set_color(c_white);
        draw_text(gw / 2, 42, "Cibles : " + string(nb_radius));

    } else {
        // Solo / double : acteur sous le curseur
        var acteurs_survol = get_acteurs_sur_case(curseur_zone);
        var nb_sur_case    = array_length(acteurs_survol);
        if (nb_sur_case > 0) {
            var acteur_survol = acteurs_survol[clamp(sous_index, 0, nb_sur_case - 1)];
            draw_set_color(c_white);
            draw_text(gw / 2, 42, acteur_survol.name[$ global.langue]
                + "  HP:" + string(acteur_survol.hp) + "/" + string(acteur_survol.hp_max));
            if (nb_sur_case > 1) {
                draw_set_color(c_yellow);
                draw_text(gw / 2, 58, "↑↓  " + string(sous_index + 1) + " / " + string(nb_sur_case));
            }
        } else {
            draw_set_color(make_color_rgb(150, 150, 150));
            draw_text(gw / 2, 42, "Case vide");
        }
    }
}

// ---------------------------------------------------------------
//  Double : compte restant
// ---------------------------------------------------------------
if (move.range == "double") {
    draw_set_color(c_yellow);
    draw_text(gw / 2, gh - 46,
        "Sélectionne " + string(2 - array_length(cibles_selectionnees)) + " cible(s)");
}

// ---------------------------------------------------------------
//  Double colle : instructions
// ---------------------------------------------------------------
if (move.range == "double_colle") {
    draw_set_color(make_color_rgb(200, 200, 100));
    draw_text(gw / 2, gh - 46, "Confirme pour toucher les cases adjacentes");
}

// ---------------------------------------------------------------
//  Instructions retour
// ---------------------------------------------------------------
draw_set_color(make_color_rgb(150, 150, 150));
draw_text(gw / 2, gh - 14, "Clic droit / PAUSE = Retour");

draw_set_halign(fa_left);
draw_set_color(c_white);