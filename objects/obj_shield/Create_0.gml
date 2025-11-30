visible = false;
shield_timer = 0;
shield_duration = 120;
player = obj_enfant_irreel;


function activer_shield(){
	shield_timer = shield_duration;
	visible = true;
	player.state = "SHIELD";
	player.vitesse =0;

}