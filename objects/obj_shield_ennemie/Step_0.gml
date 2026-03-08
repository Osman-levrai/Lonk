
if(visible && ennemie.state != "HIT"){
	ennemie.state ="DEFENSE-ACTIVE";
	if(shield_timer <0 && shield_lag <=0){
		if(shield_timer<=0){casser = true;} 
		ennemie.state ="CHASE";
		
		desactiver_shield();
		
	}else if(!infini){shield_timer --;}
	shield_lag--
	x = ennemie.x + lengthdir_x(margin_x, ennemie.direction);
	y = ennemie.y + lengthdir_y(margin_y, ennemie.direction);
}
// Recover de shield
if(shield_timer <shield_duration && !visible){
	shield_timer ++;
	if(casser && shield_timer >= shield_duration){casser = false;}

}