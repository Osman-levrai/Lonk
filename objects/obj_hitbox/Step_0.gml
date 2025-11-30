// Décrémente la durée de vie
lifetime--;
if (lifetime <= 0) {
	
	instance_destroy();
	
}

