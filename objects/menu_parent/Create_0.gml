boutons = [];
index = 0;
actif = true;
initier = false;
temporaire = false;
cooldown_timer = 0;
cooldown = 0;
cooldown_reset = 0;
timer_reset = 0;
roomSpeedDefault = room_speed;

function desactiver_boutons(){
	visible = false;
	for (var i = 0; i < array_length(boutons); i += 1) {
		var _bouton = boutons[i];
		_bouton.visible = false;
	}
}

function activer_boutons(){
	visible = true;
	for (var i = 0; i < array_length(boutons); i += 1) {
		var _bouton = boutons[i];
		_bouton.visible = true;
	}
}

function set_boutons_position(_x, _y){
	for(var i = 0; i < array_length(boutons); i++){
		boutons[i].x = _x + boutons[i].x-x;
		boutons[i].y = _y + boutons[i].y-y ;
	}
}

function activer(){
	visible = true;
	activer_boutons();
	actif = true;
}
//quitter
function quitter(){
	var _quitter = keyboard_check_pressed(ord("X"));
	if(_quitter){
		visible = false;
		desactiver_boutons();
	}
	objCombat_tactical.menu_deja_activer = false;
}