var obj_creator = other.creator.object_index;

if(object_get_name(obj_creator) == "obj_ennemie_TestD1"){exit;}

if (state == "DEFENSE-ACTIVE")
{
	if(place_meeting(other.x, other.y, shield)){
	
    if (shield.shield_timer - other.damage > 0)
    {
	        shield.shield_timer -= other.damage;

	        // ---- KNOCKBACK AVEC COLLISION ----
	        var kb  = other.knockback_onshield;
	        var lag = other.hitstun_onshield;

	        var dir = point_direction(obj_creator.x, obj_creator.y, x, y);

	        var kbx = -lengthdir_x(kb, dir);
	        var kby = -lengthdir_y(kb, dir);

	        move_object_with_collision(obj_creator, kbx, kby);
	        // ---------------------------------

	        obj_creator.state = "SHIELD-LAG";
	        obj_creator.hit_timer = lag;
			shield.shield_lag = lag/3
	        array_push(other.already_hit, id);
	        shield.desactiver_shield();
	        state = "PUNISH";
	        exit;
	    }
	    else
	    {
	        shield.shield_timer = 0;
	    }
	}
}

target = obj_creator;
scr_get_hit();
