event_inherited();
if (global.game_paused) exit;

if(state ==  "ATTACK"){
	if(arme == "attaque"){
		combo.auto_combo()
	}
	else if(arme == "pinceau"){
		pinceau.peindre()
	}
}
	
	
