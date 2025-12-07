function scr_get_hit(){
	if (array_contains(other.already_hit, id) || other.creator == id) {
	    exit; // cette hitbox a déjà frappé cet ennemi
	}
	array_push(other.already_hit, id);
	sprite_index = sprite_get_hit;
	// === APPLY DAMAGE ===
	hp -= other.damage;

	// === KNOCKBACK ===
	var dir = point_direction(other.x, other.y, x, y);
	var force = other.knockback_force;

	hspeed = lengthdir_x(force, dir);
	vspeed = lengthdir_y(force, dir);

	// État de hit
	hit_timer = other.hit_timer;
	state = "HIT";

	if (hp <= 0) instance_destroy();
}