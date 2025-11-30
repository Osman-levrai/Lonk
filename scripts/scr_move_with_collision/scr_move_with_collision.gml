function scr_move_with_collision(dir_x, dir_y, spd, obj_colision){

	var angle = point_direction(0,0,dx,dy);
	var hsp = lengthdir_x(spd, angle);
	var vsp = lengthdir_y(spd, angle);

	// Horizontal
	if (!place_meeting(x + hsp, y, obj_collision)) {
	    x += hsp;
	}

	// Vertical
	if (!place_meeting(x, y + vsp, obj_collision)) {
	    y += vsp;

	}
}