// Si le projectile a été tiré

    
// 1. Déplacement en utilisant la trigonométrie (lengthdir)
x += lengthdir_x(vitesse_tir, direction_tir);
y += lengthdir_y(vitesse_tir, direction_tir);
image_angle = direction_tir -90
// 2. Mise à jour de la distance parcourue
distance_parcourue += vitesse_tir;
    
// 3. Vérification de la limite de portée (Reach)
if (distance_parcourue >= reach_max) {
        
    // Comportement à la fin du reach :
    en_mouvement = false;
    visible = false; 
        
    // Si tu utilises une seule instance d'arme que tu recycles, 
    // tu la caches. Si c'est une balle "jetable", utilise plutôt :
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