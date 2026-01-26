// ===============================
// Create Event — obj_menu_parent
// ===============================

boutons = [];
index = 0;
actif = true;
initier = true;
temporaire = false;

cooldown_timer = 0;
cooldown = 0;
cooldown_reset = 0;
timer_reset = 0;
tjrs_visible = false;
roomSpeedDefault = room_speed;

// Position logique du menu (monde)
menu_x = x;
menu_y = y;

// -------------------------------
// FONCTIONS
// -------------------------------

function desactiver_boutons(){
	for (var i = 0; i < array_length(boutons); i++) {
		boutons[i].visible = false;
	}
	actif = false;
	visible = false;
	timer_reset = 20;
}

function activer_boutons(){
	for (var i = 0; i < array_length(boutons); i++) {
		boutons[i].visible = true;
	}
	timer_reset = 20;
}

function set_boutons_position(_x, _y){
	menu_x = _x;
	menu_y = _y;
}

function activer(){
	actif = true;
	for (var i = 0; i < array_length(boutons); i++) {
		boutons[i].visible = true;
	}
	visible = true;
	timer_reset = 20;
}

function quitter(){
	if (keyboard_check_pressed(ord("X"))) {
		actif = false;
		visible = false;
		desactiver_boutons();
		objCombat_tactical.menu_deja_activer = false;
	}
}