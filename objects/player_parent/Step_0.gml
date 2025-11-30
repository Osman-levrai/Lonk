
if (hit_timer > 0) {
	
    hit_timer--;
    in_knockback = true;
	if(!has_changed){changer_actuel = actuel; has_changed = true;}
	actuel = false;
    if (hit_timer == 0) {
		actuel = changer_actuel;
		sprite_index = sprite_inital;
        state = "IDLE"; // ou ton état normal
		has_changed = false;
	}
}
if(hspeed != 0 && in_knockback){hspeed *= poid;}
if(vspeed != 0 && in_knockback){vspeed *= poid;}
if(vspeed  == 0 && hspeed ==0 && in_knockback){in_knockback = false;}