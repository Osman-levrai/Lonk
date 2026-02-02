var combo = parent.combo
if(visible){
	_dx = 0
		_dy = 0
	combo.obj_ = id
	if (InputCheck(INPUT_VERB.LEFT))  _dx -= 1;
    if (InputCheck(INPUT_VERB.RIGHT)) _dx += 1;
    if (InputCheck(INPUT_VERB.UP))    _dy -= 1;
    if (InputCheck(INPUT_VERB.DOWN))  _dy += 1;
	state = parent._current_action
	if(state == "ATTACK"){
		initier_index = true 
		_dx = 0
		_dy = 0
		combo.auto_combo()
	} else{
		sprite_index = sprite_inital
	}
	
}else{
	
	if(combo.obj_ != parent){
		combo.index = 0
		combo.obj_ = parent
	}
}