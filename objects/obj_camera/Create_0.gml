mere = obj_maman_irreel;
fils = obj_enfant_irreel;

cam = view_camera[0];

// vision fixe
cam_w = 640;
cam_h = 360;

// suivi
follow_speed = 0.06;
offset_speed = 0.04;

// limites
deadzone = 48;

// influence ennemis
enemy_range = 500;
enemy_strength = 0.25;

// positions
x = (mere.x + fils.x) * 0.5;
y = (mere.y + fils.y) * 0.5;

// offset lissé
offset_x = 0;
offset_y = 0;

camera_set_view_size(cam, cam_w, cam_h);
shake_force = 0;    // La force actuelle du tremblement
shake_fade = 0.5;   // À quelle vitesse le tremblement s'arrête


/// @desc Déclenche un tremblement d'écran
/// @param {real} _force   La puissance du tremblement (ex: 5 pour léger, 20 pour fort)
/// @param {real} _fade    (Optionnel) La vitesse de réduction (défaut 0.5)
function screen_shake(_force, _fade = 0.5)
{
    // On n'applique le shake que s'il est plus fort que celui en cours
    // (Pour éviter qu'une petite explosion n'annule un gros tremblement de terre)
    if (_force > shake_force) 
    {
        shake_force = _force;
        shake_fade = _fade;
    }
}


// VARIABLE D'ÉTAT
free_cam_mode = false; // false = suit les joueurs, true = mode libre
free_cam_speed = 8;    // Vitesse de déplacement en mode libre

// Variable pour retenir la position cible en mode libre
target_x = x;
target_y = y;