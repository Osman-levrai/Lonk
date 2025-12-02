visible = false;

shield_duration = 120;
shield_timer = shield_duration;
player = obj_enfant_irreel;

casser = false;

function activer_shield(){
	if(!casser){
		visible = true;
		player.state = "SHIELD";
		player.vitesse =0;
	}
}
function desactiver_shield(){
	visible = false;
	player.state = "IDLE";
	player.vitesse = player.vitesse_max;

}