// 1. On dessine le monstre normalement
draw_self();

// 2. Si on a été touché, on dessine la surcouche blanche
if (flash_alpha > 0) {
    // On diminue l'opacité (0.1 = vitesse du fondu, plus c'est petit, plus ça dure longtemps)
    flash_alpha -= 0.1; 
    
    // --- L'ASTUCE DU CHEF ---
    // On force le GPU à tout dessiner en blanc pur
    gpu_set_fog(true, c_white, 0, 0);
    
    // On redessine le sprite par dessus, avec la transparence du flash
    draw_sprite_ext(sprite_index, image_index, x, y, image_xscale, image_yscale, image_angle, c_white, flash_alpha);
    
    // On désactive le mode blanc pour ne pas casser le reste du jeu
    gpu_set_fog(false, c_white, 0, 0);
}