// Récupérer l'objet de l'instance
    var obj_creator = other.creator.object_index;

if(object_get_parent(obj_creator) == obj_player_base){exit;}
if(invulnerable){exit;}
if(state="DODGE"){
	dodge.desac_dodge();
}
if(state == "SHIELD"){
	if(shield_obj.shield_timer- other.damage >0){
		shield_obj.shield_timer -= other.damage; 
		
		// ---- AJOUT : appliquer le recul au mob ----
        var kb = other.knockback_onshield;
        var lag = other.hitstun_onshield;
		var dir = point_direction(obj_creator.x,obj_creator.y, x, y);
        var kbx = -lengthdir_x(kb, dir);
        var kby = -lengthdir_y(kb, dir);

        move_object_with_collision(obj_creator, kbx, kby);
		obj_creator.state = "SHIELD-LAG";
		obj_creator.hit_timer = lag;
        // -------------------------------------------
		shield_obj.shield_lag = lag/3
		array_push(other.already_hit, id);
		array_push(other.already_hit, mere);
		exit;
	}
	else{shield_obj.shield_timer = 0;}
}

scr_get_hit();