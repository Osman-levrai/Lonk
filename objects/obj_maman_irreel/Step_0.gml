event_inherited()
if (global.game_paused) exit;
if(state ==  "ATTACK"){
	if(arme == "attaque"){
		combo.auto_combo()
	}
	else if(arme == "pinceau"){
		obj_paint_controller.scr_create_paint_hitboxs(id)
		state="IDLE";
		vitesse = vitesse_max;
		sprite_index = sprite_inital;
	}
	
	
}
