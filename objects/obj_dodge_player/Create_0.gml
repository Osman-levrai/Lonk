// Dodge
dodge_speed = 2;
dodge_duration = 12; // frames
dodge_timer = 0;
player = obj_enfant_irreel;


function dodge_actif(){
	// déplacement rapide
	player.x += player.dodge_x * dodge_speed;
	player.y += player.dodge_y * dodge_speed;

	dodge_timer--;
			
	if (dodge_timer <= 0)
	{
	    player.invulnerable = false;
	}
	if(player.image_index >= player.image_number -1){
		player.invulnerable = false;
		player.vitesse = player.vitesse_max;
		player.sprite_index = player.sprite_initial;
	    player.state = "IDLE";
	}
}
function desac_dodge(){
	player.invulnerable = false;
	player.vitesse = player.vitesse_max;
}