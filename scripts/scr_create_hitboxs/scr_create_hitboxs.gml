//(frame start, x offset, y offset, width, height, lifetime, damage, knockback)
function scr_create_hitboxs(attack, vise_x, vise_y, owner=id){
	for (var i = 0; i < array_length(attack.liste_hitbox); i++) {
		
        var _hitbox_data = attack.liste_hitbox[i];
        var _frame_start = _hitbox_data[0];
        var _x_off = _hitbox_data[1];
        var _y_off = _hitbox_data[2];
        var width = _hitbox_data[3];
        var height = _hitbox_data[4];
		var lifetime= _hitbox_data[5];
        var damage = _hitbox_data[6];
        var knockback = _hitbox_data[7];
		var knockback_duration = _hitbox_data[8];
		var hit_stun = _hitbox_data[9];
		 var knockback_OS = _hitbox_data[10];
		var hit_stun_OS = _hitbox_data[11];
	
        if (owner.image_index_precedent < _frame_start && owner.image_index>= _frame_start) {
			if(i ==0){
				attack.has_hit = []
			}
				// Direction vers la cible
			var dir = point_direction(owner.x, owner.y, vise_x, vise_y);

			// Où spawn la hitbox : offset orienté selon dir
			var spawn_x = owner.x + lengthdir_x(_x_off, dir);
			var spawn_y = owner.y + lengthdir_y(_y_off, dir);

			// Création hitbox
			var hb = instance_create_layer(spawn_x, spawn_y, "Instances", obj_hitbox);
			hb.already_hit = attack.has_hit
            hb.image_xscale = width;
            hb.image_yscale = height;
			hb.image_angle = dir+45;
			hb.creator = owner.id;
			hb.lifetime = lifetime;
			hb.damage = damage;
			hb.hit_timer = hit_stun;
			hb.knockback_force = knockback;
			hb.knockback_onshield = knockback_OS;
			hb.hitstun_onshield = hit_stun_OS;
			hb.knockback_duration = knockback_duration;
			hb.index_attack = attack;
			
			array_push(attack.liste_reel_hitbox, hb);
			
        }
				
    }
}