parent = noone;
tir_de_parent = true;
ephemere = true; 
cooldown = 10;
cooldown_timer = 0;
direction_tir = 0;        // Sera défini par le viseur juste avant le shoot

// ------------------------------------------------------------
// FONCTION D'ACTIVATION DU TIR
// ------------------------------------------------------------
function shoot() 
{
	
	if(cooldown_timer <= 0){
		var balle = instance_create_layer(x, y, "Instances_1", obj_shoot_balle)
		balle.direction_tir = direction_tir
		balle.creator = parent.parent
	}
	
}