event_inherited();
if (global.game_paused) exit;

if(state ==  "SPECIAL"){

	if(arme == "pinceau"){
		pinceau.peindre()
	}
}else if(state ==  "ATTACK"){

	if(arme == "pinceau"){
		combo.auto_combo();
	}
}
	
	
