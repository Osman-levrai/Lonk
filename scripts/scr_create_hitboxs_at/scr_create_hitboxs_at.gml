//(frame start, x offset, y offset, width, height, lifetime, damage, knockback)
function scr_create_hitboxs_at(attack, vise_x, vise_y, owner=id, _sprite = Sprite4, constant_hit = false){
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
	
        var hb = instance_create_layer(vise_x, vise_y, "Instances", obj_hitbox);
		if(i ==0){
			attack.has_hit = []
		}
        hb.image_xscale = width;
        hb.image_yscale = height;
		hb.sprite_index = _sprite
		hb.creator = owner.id;
		hb.lifetime = lifetime;
		hb.damage = damage;
		hb.hit_timer = hit_stun;
		hb.knockback_force = knockback;
		hb.knockback_onshield = knockback_OS;
		hb.hitstun_onshield = hit_stun_OS;
		hb.knockback_duration = knockback_duration;
		hb.constant_hitbox = constant_hit
		array_push(attack.liste_reel_hitbox, hb)
				
    }
}