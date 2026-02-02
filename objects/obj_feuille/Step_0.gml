// 1. MÉMOIRE (Reset interaction)
if (timer_reset > 0) timer_reset--;
else est_touche = false;

// 2. CALCUL DU VENT (Douce oscillation)
var _vent = sin((current_time * 0.002) + wave_offset) * 4; // 4 degrés max

// 3. CALCUL PHYSIQUE (PENDULE)
// On ramène toujours l'angle vers 0
angle_velocite += -angle_physique * tension;
angle_velocite *= amorti;
angle_physique += angle_velocite;

// 4. APPLICATION VISUELLE
// L'angle final = Le Vent + Le Coup de pied
image_angle = _vent + angle_physique;

// 5. ARRÊT COMPLET (Optimisation)
if (abs(angle_velocite) < 0.1 && abs(angle_physique) < 0.5) {
    angle_velocite = 0;
    // On garde juste le vent quand c'est fini
    image_angle = _vent; 
}

if (joueur_est_dessus) {

    var _rayon_sortie = 25; // Doit être plus grand que le rayon du joueur (10)
    
    if (!collision_circle(x, y, _rayon_sortie, obj_touchable, false, true)) {
        // Le joueur est vraiment parti loin, on peut reset.
        joueur_est_dessus = false; 
    }
}