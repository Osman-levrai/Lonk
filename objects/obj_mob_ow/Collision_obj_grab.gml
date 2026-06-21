if (invulnerable) exit;
if (other.creator == id) exit;

sprite_index = sprite_get_hit;
flash_alpha = 3;
hit_timer = 60;
instance_destroy(other);
