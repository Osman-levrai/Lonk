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
