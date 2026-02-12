event_inherited()
if (global.game_paused) exit;
if(state ==  "ATTACK"){
	if(!entrain_viser){
		combo.auto_combo()
	}
	else{
		state="IDLE";
		vitesse = vitesse_max;
		sprite_index = sprite_inital;
	}
	
	
}
