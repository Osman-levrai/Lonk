if(invulnerable){exit;}
var obj_creator = other.creator.object_index;

if (other.creator == id) {
	exit; 
}
hit_timer = 60;
sprite_index = sprite_get_hit;

flash_alpha = 3;
hit_timer = 200;
obj_creator.attrape = id;
instance_destroy(other);
state = "HIT";
