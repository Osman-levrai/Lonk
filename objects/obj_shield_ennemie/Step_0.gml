
if(visible){
	if(shield_timer <0 ){
		if(shield_timer<=0){casser = true;} 
		desactiver_shield();
	}else{shield_timer --;}
	x = ennemie.x;
	y = ennemie.y;
}
// Recover de shield
if(shield_timer <shield_duration && !visible){
	shield_timer ++;
	if(casser && shield_timer >= shield_duration){casser = false;}

}