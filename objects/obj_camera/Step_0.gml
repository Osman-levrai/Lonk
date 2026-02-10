/// === 0. GESTION DU MODE (LOCK / UNLOCK) ===
if (InputReleased(INPUT_VERB.SELECT)) 
{
    free_cam_mode = !free_cam_mode; 
    global.game_paused = !global.game_paused;
    // Si on passe en mode libre, on initialise la cible à la position actuelle
    if (free_cam_mode) {
        target_x = x;
        target_y = y;
    }
}

// Variables temporaires pour la cible finale
var final_x, final_y;

if (free_cam_mode == false)
{
    /// ====================================================
    /// MODE NORMAL : SUIVI JOUEURS + OFFSET ENNEMIS + RA
    /// ====================================================

    // 1. CENTRE JOUEURS
    var center_x = (mere.x + fils.x) * 0.5;
    var center_y = (mere.y + fils.y) * 0.5;

    // 2. OFFSET ENNEMIS
    var target_off_x = 0;
    var target_off_y = 0;
    var count = instance_number(obj_ennemie_TestD1);
    
    for (var i = 0; i < count; i++) {
        var e = instance_find(obj_ennemie_TestD1, i);
        var d = point_distance(center_x, center_y, e.x, e.y);
        if (d < enemy_range) {
            var w = 1 - (d / enemy_range);
            target_off_x += (e.x - center_x) * w;
            target_off_y += (e.y - center_y) * w;
        }
    }
    target_off_x *= enemy_strength;
    target_off_y *= enemy_strength;

    // 3. OFFSET MANUEL (STICK DROIT - RA)
    // On vérifie chaque côté comme demandé
    var look_dir_x = 0;
    var look_dir_y = 0;

    if (InputCheck(INPUT_VERB.RIGHT_RA)) look_dir_x += 1;
    if (InputCheck(INPUT_VERB.LEFT_RA))  look_dir_x -= 1;
    if (InputCheck(INPUT_VERB.DOWN_RA))  look_dir_y += 1;
    if (InputCheck(INPUT_VERB.UP_RA))    look_dir_y -= 1;

    var look_max_dist = 150; // Distance max du décalage
    target_off_x += look_dir_x * look_max_dist;
    target_off_y += look_dir_y * look_max_dist;

    // 4. LISSAGE OFFSET
    offset_x = lerp(offset_x, target_off_x, offset_speed);
    offset_y = lerp(offset_y, target_off_y, offset_speed);

    // CIBLE DU MODE NORMAL
    target_x = center_x + offset_x;
    target_y = center_y + offset_y;
}
else 
{
    /// ====================================================
    /// MODE LIBRE (LOCK) : DÉPLACEMENT MANUEL
    /// ====================================================
    
    // On utilise les inputs classiques (LEFT/RIGHT/UP/DOWN)
    var move_x = 0;
    var move_y = 0;

    if (InputCheck(INPUT_VERB.RIGHT)) move_x += 1;
    if (InputCheck(INPUT_VERB.LEFT))  move_x -= 1;
    if (InputCheck(INPUT_VERB.DOWN))  move_y += 1;
    if (InputCheck(INPUT_VERB.UP))    move_y -= 1;
	
	target_x += move_x * free_cam_speed;
    target_y += move_y * free_cam_speed;

	var half_w = cam_w * 0.5;
    var half_h = cam_h * 0.5;
    
    target_x = clamp(target_x, half_w, room_width - half_w);
    target_y = clamp(target_y, half_h, room_height - half_h);
}

/// === GLOBAL : MOUVEMENT FLUIDE VERS LA CIBLE ===
x = lerp(x, target_x, follow_speed);
y = lerp(y, target_y, follow_speed);

/// === GLOBAL : LIMITES ROOM ===
var cam_x = clamp(x - cam_w * 0.5, 0, room_width  - cam_w);
var cam_y = clamp(y - cam_h * 0.5, 0, room_height - cam_h);

/// === GLOBAL : APPLICATION DU SHAKE ===
cam_x += random_range(-shake_force, shake_force);
cam_y += random_range(-shake_force, shake_force);
shake_force = lerp(shake_force, 0, shake_fade);
if (shake_force <= 0.1) shake_force = 0;

/// === GLOBAL : MISE À JOUR ===
camera_set_view_pos(cam, cam_x, cam_y);