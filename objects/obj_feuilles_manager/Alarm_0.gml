/// @description Activation/Désactivation Dynamique

// On relance ce timer toutes les 10 frames (pas besoin de faire ça 60 fois par seconde)
alarm[0] = 10;

// 1. On désactive TOUTES les feuilles
instance_deactivate_object(obj_feuille);

// 2. On récupère la caméra
var _cam = view_camera[0];
var _cx = camera_get_view_x(_cam);
var _cy = camera_get_view_y(_cam);
var _cw = camera_get_view_width(_cam);
var _ch = camera_get_view_height(_cam);

// Marge de sécurité (pour pas que ça pop à l'écran)
var _pad = 128; 

// 3. On réactive UNIQUEMENT la zone visible
instance_activate_region(_cx - _pad, _cy - _pad, _cw + (_pad*2), _ch + (_pad*2), true);