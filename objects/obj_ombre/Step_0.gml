
if(visible){
	var combo = parent.combo
	if(!combo_ombre){
		combo_ombre = instance_create_layer(0, 0, "Instances_1", obj_auto_combo)
	}
	combo_ombre.frames_combo_switch = combo.frames_combo_switch
	combo_ombre.hitboxs_from_animation = combo.hitboxs_from_animation
	combo_ombre.sprites = combo.sprites
	combo_ombre.obj_ = id
	combo_ombre.image_index_precedent = combo.image_index_precedent
	_dx = 0
	_dy = 0
	if (InputCheck(INPUT_VERB.LEFT))  _dx -= 1;
    if (InputCheck(INPUT_VERB.RIGHT)) _dx += 1;
    if (InputCheck(INPUT_VERB.UP))    _dy -= 1;
    if (InputCheck(INPUT_VERB.DOWN))  _dy += 1;
	state = parent._current_action
	if(state == "ATTACK"){
		initier_index = true 
		_dx = 0
		_dy = 0
		combo_ombre.auto_combo()
	} else{
		sprite_index = sprite_inital
	}
	
}else{
	instance_destroy(combo_ombre)
	combo_ombre = noone
}