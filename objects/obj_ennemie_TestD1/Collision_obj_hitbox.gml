sprite_index = sprite_get_hit;
var obj_creator = other.creator.object_index;
if(state == "DEFENSE"){
	if(shield.shield_timer- other.damage >0){
		shield.shield_timer -= other.damage; 
		// ---- AJOUT : appliquer le recul au mob ----
        var kb = obj_creator.on_shield_knockback(other.knockback_force); // force du recul selon le mob
        var lag = obj_creator.on_shield_lag(other.hit_timer);
		var dir = point_direction(obj_creator.x,obj_creator.y, x, y);
        obj_creator.hspeed = -lengthdir_x(kb, dir);
        obj_creator.vspeed = -lengthdir_y(kb, dir);
		obj_creator.state = "SHIELD-LAG";
		obj_creator.hit_timer = lag;
        // -------------------------------------------
		
		exit;
	}
	else{shield.shield_timer = 0;}
}

scr_get_hit();