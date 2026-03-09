// Références aux objets (s'assurer qu'ils existent)
mere = obj_maman_irreel; // Sera assigné à l'instance de la mère
fils = obj_enfant_irreel; // Sera assigné à l'instance du fils

obj_ennemi = obj_grab;

// --- Propriétés du Lien ---
longueur_max_lien = 300;     // Distance max avant que le lien ne soit "cassé" ou extrêmement tendu
longueur_normale_max = 200;  // Distance où le lien commence à être tendu (blanc vers orange)
longueur_normale_min = 70;   // Distance où le lien est détendu (blanc vers bleu)

// Couleurs
couleur_detendu = c_blue;    // Très proche et mou
couleur_normal = c_white;    // Distance optimale
couleur_tendu = c_orange;    // Proche de la limite
couleur_alerte = c_red;      // Danger, trop loin

// Épaisseur
epaisseur_min = 2; // Épaisseur quand le lien est très mou
epaisseur_max = 6; // Épaisseur quand le lien est très tendu

tension_actuelle = 0; // Valeur de 0 (détendu) à 1 (tendu à l'extrême)
tension_lerp_speed = 0.005; // Vitesse d'ajustement de la tension visuelle, plus lent pour plus de naturel

// --- Simulation de Corde ---
nb_segments = 30; // Augmenté pour plus de souplesse et de réalisme
segment_ideal_length = 0.000000001; // Longueur idéale de chaque segment
segment_max_stretch = 1; // Jusqu'où un segment peut s'étirer (1.0 = inélastique)

segments_x = array_create(nb_segments + 1, 0);
segments_y = array_create(nb_segments + 1, 0);

// Pour une simulation plus "physique", on a besoin de positions précédentes
// afin de calculer la vélocité et simuler l'inertie
prev_segments_x = array_create(nb_segments + 1, 0);
prev_segments_y = array_create(nb_segments + 1, 0);

// Propriétés de simulation
gravity_factor = 0.2; // Force qui "tire" la corde vers le bas (peut être 0 si pas de gravité)
friction_factor = 0.95; // Perte de mouvement des segments (0.95 = 5% de perte par step)
stiffness_factor = 0.5; // À quel point les segments veulent revenir à leur longueur idéale (0=mou, 1=rigide)

rope_initialized = false;

lien_epaisseur = epaisseur_min;
lien_couleur = couleur_normal;

// --- Sphère d'énergie sur le lien ---
fusee_active = false;  // doit être true pour lancer la sphère
fusee_progress = 0;    // avance le long du lien
fusee_speed_initial = 0.3;  
fusee_speed = fusee_speed_initial;
fusee_direction = 1;   // 1 = fils→mère | -1 = mère→fils
ralentit_skip = false;

speed_factor = 1

longueur_corde_actuelle = 0;