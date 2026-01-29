event_inherited();

// On vérifie qu'on a assez de points pour dessiner
if ((record || (play && !actuel)) && ds_list_size(positions_ombre) >= 4) {

    draw_set_color(couleur_contour);
    draw_set_alpha(0.85);

    var base_x = record_origin_x;
    var base_y = record_origin_y;
    
    // Calcul de l'index de départ
    traj_index = temps_ecoule * 2;
    traj_index = clamp(traj_index, 0, ds_list_size(positions_ombre) - 2);
    
    var start_i = (play) ? traj_index : 0;
    var size = ds_list_size(positions_ombre);

    // ============================================================
    // CORRECTION : POINT DE DÉPART DYNAMIQUE
    // ============================================================
    var px, py;

    if (play) {
        // En mode PLAY : Le trait part physiquement du joueur (même s'il est tiré par la corde)
        px = x;
        py = y;
    } else {
        // En mode RECORD : Le trait part du point enregistré
        px = base_x + ds_list_find_value(positions_ombre, start_i);
        py = base_y + ds_list_find_value(positions_ombre, start_i + 1);
    }

    // ============================================================
    // DESSIN DU RESTE DE LA LIGNE
    // ============================================================
    for (var i = start_i + 2; i < size; i += 2) {

        var fx = base_x + ds_list_find_value(positions_ombre, i);
        var fy = base_y + ds_list_find_value(positions_ombre, i + 1);

        // Dessine la ligne du point précédent (px, py) vers le suivant (fx, fy)
        draw_line_width(px, py, fx, fy, 2);

        // Mise à jour du point précédent pour le prochain tour
        px = fx;
        py = fy;
    }

    // Petit cercle au bout de la ligne (destination finale)
    draw_circle(px, py, taille_contour, false);

    draw_set_alpha(1);
    draw_set_color(c_white);
}