show_debug_message(shield_timer);
if(visible){
	if(shield_timer <0 || !keyboard_check(player.shield)){
		player.state = "IDLE";
		player.vitesse = player.vitesse_max;
		if(shield_timer<=0){casser = true;} 
		desactiver_shield();
	}else{shield_timer --;}
	x = player.x;
	y = player.y;
}
// Recover de shield
if(shield_timer <shield_duration && !visible){
	shield_timer ++;
	if(casser && shield_timer >= shield_duration){casser = false;}

}