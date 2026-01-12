// Inherit the parent event
event_inherited();

if (record || play && !actuel) {

    draw_set_color(couleur_contour);
    draw_set_alpha(0.85);

    var px, py;
    var fx, fy;

    // =========================
    // POINT DE DÉPART
    // =========================
    if (record && instance_exists(ombre)) {
        px = x;
        py = y;
    } else {
        px = x;
        py = y;
    }

    // =========================
    // TRACE DE LA TRAJECTOIRE
    // =========================
    var start_index;
    if (play) {
        start_index = temps_ecoule * 2;
    } else {
        start_index = 0;
    }

    var size = ds_list_size(mouvements_enregistres);

    for (var i = start_index; i < size - 1; i += 2) {

        var dx = ds_list_find_value(mouvements_enregistres, i);
        var dy = ds_list_find_value(mouvements_enregistres, i + 1);

        fx = px + dx * speedOmbre;
        fy = py + dy * speedOmbre;

        // Segment réel du futur déplacement
        draw_line_width(px, py, fx, fy, 2);

        px = fx;
        py = fy;
    }

    // =========================
    // POINT D’ATTERRISSAGE FINAL
    // =========================
    draw_circle(px, py, taille_contour, false);

    draw_set_alpha(1);
    draw_set_color(c_white);
}