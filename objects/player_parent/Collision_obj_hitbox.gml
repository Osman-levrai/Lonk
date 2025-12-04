// Récupérer l'objet de l'instance
    var obj_creator = other.creator.object_index;

if(object_get_parent(obj_creator) == player_parent){exit;}
sprite_index = sprite_get_hit;
if(state == "SHIELD"){
	if(shield_obj.shield_timer- other.damage >0){
		shield_obj.shield_timer -= other.damage; 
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
	else{shield_obj.shield_timer = 0;}
}

scr_get_hit();