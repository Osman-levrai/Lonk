sprite_charger = noone
sprite_attack = noone;
coup_activer = noone

index= 0;

hitboxs = []


obj_ = noone;

function auto_combo(){
	if(coup_activer){
		scr_create_hitboxs(
		hitboxs_from_animation,
		obj_.x + obj_.last_dir_x * 10,
		obj_.y + obj_.last_dir_y * 10,
		obj_
		);
		obj_.sprite_index = sprite_attack
		if (obj_.image_index >= obj_.image_number - 1) {
			obj_.state = "IDLE";
			obj_.vitesse = obj_.vitesse_max;
			obj_.sprite_index = obj_.sprite_inital;
			coup_activer = false;
		}
	}
	else{
		
	}
	obj_.image_index_precedent = obj_.image_index;
	obj_.vitesse = 0;

	

	// === FIN DU COUP ===
	
}
