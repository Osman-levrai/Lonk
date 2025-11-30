
if (instance_exists(mere)) {

    var ep = lien_epaisseur;
    var col = lien_couleur;

    // Calcule la direction vers la mère
    var dir = point_direction(x, y, mere.x, mere.y);
    var dist = point_distance(x, y, mere.x, mere.y);

    // Dessine plusieurs lignes parallèles pour simuler l'épaisseur
    draw_set_color(col);
    for (var i = -ep * 0.5; i < ep * 0.5; i++) {
        var offset_x = lengthdir_x(i, dir + 90);
        var offset_y = lengthdir_y(i, dir + 90);
        draw_line(x + offset_x, y + offset_y, mere.x + offset_x, mere.y + offset_y);
    }

    // Petit effet de "lien vivant"
    draw_set_alpha(0.3);
    draw_line(
        x + random_range(-1, 1),
        y + random_range(-1, 1),
        mere.x + random_range(-1, 1),
        mere.y + random_range(-1, 1)
    );

    draw_set_alpha(1);
}
