// Décrémente la durée de vie
lifetime--;
if (lifetime <= 0) {
	instance_destroy();
	
}

if(index_attack){
	if(!array_contains_ext(index_attack.has_hit, already_hit) ){
		index_attack.has_hit = array_concat(already_hit, index_attack.has_hit)
	}
}
if(constant_hitbox){
	already_hit = [];
}
if(creator == noone){
	instance_destroy(id)
}