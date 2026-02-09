
plat_ombre = noone
timer_activer = 0
cooldown = 300
plat_lumiere = noone;
initier = false
function activer_sol(){
	instance_destroy(plat_ombre)
	visible = true
	timer_activer = cooldown
	initier = false
}
function desactiver_sol(){
	visible = false
	plat_ombre = instance_create_layer(x, y, "Instances", obj_colision)
	plat_ombre.sprite_index = spr_proto_plat;
	plat_ombre.visible = true
	initier = true
}