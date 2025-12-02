// Récupérer l'objet de l'instance
    var obj_creator = other.creator.object_index;

if(object_get_parent(obj_creator) == player_parent){exit;}
sprite_index = sprite_get_hit;
if(state == "SHIELD"){
	if(shield_obj.shield_timer- other.damage >0){shield_obj.shield_timer -= other.damage; exit;}
	else{shield_obj.shield_timer = 0;}
}

scr_get_hit();