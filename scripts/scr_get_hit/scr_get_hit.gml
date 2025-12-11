function scr_get_hit(){
	var obj_creator = other.creator.object_index;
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
	
	
	//recule
	obj_creator.hspeed = lengthdir_x(force/5, -dir);
	obj_creator.vspeed = lengthdir_y(force/5, -dir);
	obj_creator.knockback_timer = 10;


	//particule
    var half_w = sprite_width / 2;
    var half_h = sprite_height / 2;
    
    // Projection de la "taille" du mob sur l'angle d'impact
    var dist_center_to_edge_x = lengthdir_x(half_w, dir);
    var dist_center_to_edge_y = lengthdir_y(half_h, dir);
    
    var dist_edge = point_distance(0, 0, dist_center_to_edge_x, dist_center_to_edge_y);
    
    var spawn_dist = dist_edge + 10; 

    var px = x + lengthdir_x(spawn_dist, dir);
    var py = y + lengthdir_y(spawn_dist, dir);
    
   var smoke_dir = dir; 
    
    // Cône de dispersion large (±30°) pour un effet nuageux
    var cone_min = smoke_dir - 2;
    var cone_max = smoke_dir + 2;
    
    part_type_direction(global.p_smoke_custom, cone_min, cone_max, 0, 0);
	
    part_particles_create(hit_ps, px, py, global.p_smoke_custom, 10);
    
    // ============================================================
	// État de hit
	flash_alpha = 3;
	hit_timer = other.hit_timer;
	state = "HIT";

	if (hp <= 0) instance_destroy();
}