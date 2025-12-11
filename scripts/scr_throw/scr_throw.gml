function scr_throw(force, degat, dir, stun, objet_jeter){
	objet_jeter.sprite_index = sprite_get_hit;
	// === APPLY DAMAGE ===
	objet_jeter.hp -= degat;

	// === KNOCKBACK ===
	objet_jeter.hspeed = lengthdir_x(force, dir);
	objet_jeter.vspeed = lengthdir_y(force, dir);
	objet_jeter.hit_timer = stun;
	objet_jeter.state = "HIT";
}