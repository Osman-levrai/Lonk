// Système derrière le mob
hit_ps = part_system_create();
part_system_depth(hit_ps, depth + 50); 

global.p_smoke_custom = part_type_create();

// VISUEL : FUMÉE EXPANSIVE
part_type_sprite(global.p_smoke_custom, spr_effect_test_fume, true, false, false);
part_type_alpha3(global.p_smoke_custom, 0.8, 0.4, 0); // Disparaît progressivement

// TAILLE : Commence moyen, devient GROS (évaporation/expansion)
part_type_size(global.p_smoke_custom, 0.5, 0.8, 0.05, 0); // +0.05 par frame !

// VIE : Assez court
part_type_life(global.p_smoke_custom, 15, 25);

// ORIENTATION (Les 6 arguments !)
part_type_orientation(global.p_smoke_custom, 0, 360, 4, 0, 0);

// PHYSIQUE : EXPLOSION PUIS FREINAGE
// On donne de la vitesse pour que la fumée "gicler"
part_type_speed(global.p_smoke_custom, 2, 3, -0.1, 0); 

// DIRECTION : On laisse à 0, on gère dans le script
part_type_direction(global.p_smoke_custom, 0, 0, 0, 0);
poid = 0.8;
knockback_timer = 0;
// Variable pour le flash blanc
flash_alpha = 0;

temps_grab = 60;
timer_grab = 0;

taille_contour = 2;
couleur_contour = c_aqua;

actuel = false;
mx = 0
my = 0
poids = 50

kb_force     = 0;
kb_dir       = 0;
kb_timer     = -1;
kb_duration  = 0;
in_knockback = false;
kb_axis_lock_x = true;
kb_axis_lock_y = true;

hp = 0
sprite_get_hit = sprite_index

pause = true;
touchable = true;

// Liste pour stocker les feuilles touchées à chaque frame
leaves_hit_list = ds_list_create();