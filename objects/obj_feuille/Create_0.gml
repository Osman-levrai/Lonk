image_speed = 0;
image_index = irandom(image_number - 1);

// PHYSIQUE PENDULE
angle_physique = 0;   // L'inclinaison réelle due au choc
angle_velocite = 0;   // La vitesse de rotation
tension = 0.1;        // Force de rappel (Rigidité de la tige)
amorti = 0.90;        // Friction

// VENT (Optionnel)
wave_offset = random(360);
joueur_est_dessus = false;
// INTERACTION
est_touche = false;
timer_reset = 0;

// Profondeur
depth = -bbox_bottom;