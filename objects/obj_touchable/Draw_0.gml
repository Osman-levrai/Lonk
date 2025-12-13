
if (actuel)
{
    draw_set_alpha(1);
    draw_set_color(couleur_contour);

    for (var xx = -taille_contour; xx <= taille_contour; xx++)
    {
        for (var yy = -taille_contour; yy <= taille_contour; yy++)
        {
            // évite de dessiner au centre
            if (xx == 0 && yy == 0) continue;

            // dessine seulement le contour, pas un "bloc"
            if (abs(xx) + abs(yy) > taille_contour) continue;

            draw_sprite_ext(
                sprite_index,
                image_index,
                x + xx,
                y + yy,
                image_xscale,
                image_yscale,
                image_angle,
                couleur_contour,
                image_alpha
            );
        }
    }

    draw_set_color(couleur_contour);
}

/// --- 2. SPRITE NORMAL ---
draw_sprite_ext(
    sprite_index,
    image_index,
    x,
    y,
    image_xscale,
    image_yscale,
    image_angle,
    c_white,
    image_alpha
);


/// --- 3. FLASH BLANC  ---
if (flash_alpha > 0)
{
    flash_alpha = max(0, flash_alpha - 0.1);

    gpu_set_fog(true, c_white, 0, 0);

    draw_sprite_ext(
        sprite_index,
        image_index,
        x,
        y,
        image_xscale,
        image_yscale,
        image_angle,
        c_white,
        flash_alpha
    );

    gpu_set_fog(false, c_white, 0, 0);
}
