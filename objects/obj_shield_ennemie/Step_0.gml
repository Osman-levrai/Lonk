
if(visible){
	ennemie.state ="DEFENSE-ACTIVE";
	if(shield_timer <0 && shield_lag <=0){
		if(shield_timer<=0){casser = true;} 
		ennemie.state ="CHASE";
		
		desactiver_shield();
		
	}else{shield_timer --;shield_lag--}
	x = ennemie.x;
	y = ennemie.y;
}
// Recover de shield
if(shield_timer <shield_duration && !visible){
	shield_timer ++;
	if(casser && shield_timer >= shield_duration){casser = false;}

}