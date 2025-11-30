if(player.state == "SHIELD"){
	if(shield_timer > shield_duration || !keyboard_check(ord("R"))){
		player.state = "IDLE";
		player.vitesse = player.vitesse_max;
	}else{shield_timer ++;}
}
// Recover de shield
if(shield_timer >0 && player.state != "SHIELD"){shield_timer --;}