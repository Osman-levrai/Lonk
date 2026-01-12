_maman = instance_find(obj_maman_irreel, 0);

_enfant = instance_find(obj_enfant_irreel, 0);

_enfant.actuel = false;
_maman.pause = true;

_ennemies_array = []; 

defaultRoomSpeed = room_speed;
_maman.tactical_mode = true;
mob_peut_bouger = false;

cooldown_timeSlow = 10;
cooldown_timer = 0;

ralenti_limit = 360;
ralenti = ralenti_limit;

interface_rpg = obj_menu_tactical;

interface_fils = obj_menu_enfant_spe;
activate = false
menu_deja_activer = false;

function activer_ennemmies(){
	for (var i = 0; i < array_length(_ennemies_array); i += 1) {
		// Récupérer le nom du mob (Chaîne de caractères)
		var _mob_i = _ennemies_array[i];
		_mob_i.peut_jouer = true;
	}
}
function desactiver_ennemies(){
	for (var i = 0; i < array_length(_ennemies_array); i += 1) {
		// Récupérer le nom du mob (Chaîne de caractères)
		var _mob_i = _ennemies_array[i];
		_mob_i.peut_jouer = false;
		_mob_i.speed = 0;
	}
}