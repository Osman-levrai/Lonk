if(invulnerable){exit;}
var obj_creator = other.creator.object_index;
if (other.creator == id) {
	exit; // cette hitbox a déjà frappé cet ennemi
}
obj_creator.attrape = id;
instance_destroy(other);
state = "ATTRAPER";
