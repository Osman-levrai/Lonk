// Contrôle de caméra simple
if (keyboard_check(ord("W")))  cam_x += cam_speed;
if (keyboard_check(vk_right)) cam_x -= cam_speed;
if (keyboard_check(vk_up))    cam_y += cam_speed;
if (keyboard_check(vk_down))  cam_y -= cam_speed;

