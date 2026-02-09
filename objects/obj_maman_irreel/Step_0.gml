event_inherited()
if (global.game_paused) exit;
if(state ==  "ATTACK"){
	if(arme == "attaque"){
		combo.auto_combo()
	}
	else if(arme == "pinceau"){
		state="IDLE";
		vitesse = vitesse_max;
		sprite_index = sprite_inital;
	}
	
	
}
