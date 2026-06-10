function scr_get_hit(){
	var obj_creator = other.creator.object_index;
	if(!touchable){exit;}

	// Anti multi-hit
	if (array_contains(other.already_hit, id) || other.creator == id) {
	    exit;
	}
	array_push(other.already_hit, id);

	sprite_index = sprite_get_hit;

	// === APPLY DAMAGE ===
	hp -= other.damage;

	// === KNOCKBACK (SUR PLUSIEURS FRAMES) ===
	var dir = point_direction(other.x, other.y, x, y);
	if(object_get_parent(obj_creator) == obj_player_base){dir = point_direction(0, 0, obj_creator.last_dir_x, obj_creator.last_dir_y)}

	kb_force    = other.knockback_force;
	kb_dir      = dir;
	kb_timer    = other.knockback_duration;
	kb_duration = other.knockback_duration;
	in_knockback = true;
	kb_axis_lock_x = false;
	kb_axis_lock_y = false;
	obj_camera.screen_shake(other.knockback_force * 5)
	// Impulsion initiale
	hspeed += lengthdir_x(kb_force, kb_dir);
	vspeed += lengthdir_y(kb_force, kb_dir);

	// === RECUL DE L'ATTAQUANT (léger) ===
	obj_creator.kb_force    = other.knockback_force / 2;
	obj_creator.kb_dir      = dir + 180;
	obj_creator.kb_timer    = other.knockback_force / 2;
	obj_creator.kb_duration = other.knockback_force / 2;
	obj_creator.in_knockback = true;
	obj_creator.kb_axis_lock_x = false;
	obj_creator.kb_axis_lock_y = false;
	if(other.projectile){
		obj_creator.kb_force    =0
		obj_creator.kb_timer =0
	}

	obj_creator.hspeed += lengthdir_x(obj_creator.kb_force, obj_creator.kb_dir) ;
	obj_creator.vspeed += lengthdir_y(obj_creator.kb_force, obj_creator.kb_dir);

	// === PARTICULE ===
	var half_w = sprite_width / 2;
	var half_h = sprite_height / 2;

	var dist_center_to_edge_x = lengthdir_x(half_w, dir);
	var dist_center_to_edge_y = lengthdir_y(half_h, dir);

	var dist_edge = point_distance(0, 0, dist_center_to_edge_x, dist_center_to_edge_y);
	var spawn_dist = dist_edge + 10; 

	var px = x + lengthdir_x(spawn_dist, dir);
	var py = y + lengthdir_y(spawn_dist, dir);

	var cone_min = dir - 2;
	var cone_max = dir + 2;

	part_type_direction(global.p_smoke_custom, cone_min, cone_max, 0, 0);
	part_particles_create(hit_ps, px, py, global.p_smoke_custom, 10);

	// === ÉTAT HIT ===
	flash_alpha = 3;
	hit_timer = other.hit_timer;
	state = "HIT";

	//if (hp <= 0) instance_destroy();
}
