if (instance_exists(mere) && instance_exists(fils)) {
    draw_set_color(lien_couleur);
    draw_set_alpha(1); 
    
    // Dessine la corde segment par segment
    for (var i = 0; i < nb_segments; i++) {
        draw_line_width(segments_x[i], segments_y[i], segments_x[i+1], segments_y[i+1], lien_epaisseur);
    }

    // Petit effet de "lien vivant" / énergie (aura)
    draw_set_alpha(0.3);
    // Dessiner l'aura directement entre mère et fils, c'est plus simple
    draw_line_width(
        fils.x + random_range(-1, 1),
        fils.y + random_range(-1, 1),
        mere.x + random_range(-1, 1),
        mere.y + random_range(-1, 1),
        lien_epaisseur * 1.5 // Aura un peu plus épaisse
    );
    draw_set_alpha(1); 
	//--------------------------------------
	// Dessiner la sphère d'énergie
	//--------------------------------------
	if (fusee_active)
	{
	    var p = fusee_progress;
	    var i = floor(p);
	    var t = p - i;

	    if (i >= 0 && i < nb_segments)
	    {
	        // Interpolation entre segment[i] et segment[i+1]
	        var x1 = segments_x[i];
	        var y1 = segments_y[i];
	        var x2 = segments_x[i+1];
	        var y2 = segments_y[i+1];

	        var sx = lerp(x1, x2, t);
	        var sy = lerp(y1, y2, t);

	        // Taille de la boule (peut être dynamique)
	        var radius = lien_epaisseur * 1.3;

	        draw_set_color(lien_couleur);
	        draw_circle(sx, sy, radius, false);

	        // petit glow
	        draw_set_alpha(0.4);
	        draw_circle(sx, sy, radius * 1.8, false);
	        draw_set_alpha(1);
	    }
	}

}
