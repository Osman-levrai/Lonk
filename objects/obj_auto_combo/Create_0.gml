sprites = []
condition = true
frames_combo_switch = []
index= 0;

hitboxs_from_animation = []

image_index_precedent =0
obj_ = noone;

function auto_combo(){
	
	obj_.sprite_index = sprites[index];
	if(!obj_.is_ombre){
		var hitbox = scr_create_hitboxs(
			hitboxs_from_animation[index],
			obj_.x + obj_.last_dir_x * 10,
			obj_.y + obj_.last_dir_y * 10,
			obj_
		);
	}

	obj_.image_index_precedent = obj_.image_index;
	obj_.vitesse = 0;

	// === ENCHAÎNEMENT AVANT FIN ===
	if (index < array_length(sprites) - 1) {
		if (obj_.image_index >= frames_combo_switch[index] && ((index > 0 && array_length(hitboxs_from_animation[index-1].has_hit) >0) || ((index == 0 &&array_length(hitboxs_from_animation[index].has_hit) > 0)))
		&& (InputCheck(INPUT_VERB.ATTACK)|| (obj_.play && !obj_.actuel && obj_._action_lue == "ATTACK") || obj_.record)) {
			if(!obj_.is_ombre){obj_.mere.suivre_combo = true;}
			index++;
			obj_.image_index = 0;
			obj_.sprite_index = sprites[index];
			return;
		}
	}

	// === FIN DU COUP ===
	if (obj_.image_index >= obj_.image_number - 1) {
		obj_.state = "IDLE";
		obj_.vitesse = obj_.vitesse_max;
		obj_.sprite_index = obj_.sprite_inital;
		index =0
	}
}
