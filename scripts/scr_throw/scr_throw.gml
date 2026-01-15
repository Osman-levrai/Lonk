function scr_throw(force, force_duration, degat, dir, stun, objet_jeter){
	objet_jeter.sprite_index = objet_jeter.sprite_get_hit;
	// === APPLY DAMAGE ===
	objet_jeter.hp -= degat;

	// === KNOCKBACK ===
	// === KNOCKBACK (SUR PLUSIEURS FRAMES) ===

	objet_jeter.kb_force    = force;
	objet_jeter.kb_dir      = dir;
	objet_jeter.kb_timer    = force_duration;
	objet_jeter.kb_duration = force_duration;
	objet_jeter.in_knockback = true;
	objet_jeter.kb_axis_lock_x = false;
	objet_jeter.kb_axis_lock_y = false;

	// Impulsion initiale
	objet_jeter.hspeed += lengthdir_x(objet_jeter.kb_force, objet_jeter.kb_dir);
	objet_jeter.vspeed += lengthdir_y(objet_jeter.kb_force, objet_jeter.kb_dir);

	objet_jeter.hit_timer = stun;
	objet_jeter.state = "HIT";
}