
if(visible){
	var condition = !InputCheck(INPUT_VERB.SHIELD) && (player.actuel || (!player.record && player.state != "SHIELD"))
	if( shield_timer <0 || (shield_lag <=0 && condition) ){
		player.state = "IDLE";
		player.vitesse = player.vitesse_max;
		if(shield_timer<=0){casser = true;} 
		desactiver_shield();
		
	}else{shield_timer --;shield_lag --;}
	x = player.x;
	y = player.y;
}
// Recover de shield
if(shield_timer <shield_duration && !visible){
	shield_timer ++;
	if(casser && shield_timer >= shield_duration){casser = false;}

}