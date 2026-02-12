
global.game_paused = false;

personnage1 = obj_enfant_irreel
personnage2 = obj_maman_irreel
_ennemies_array = []; 
auto_ralenti_record = true

defaultRoomSpeed = room_speed;
mob_peut_bouger = true;

cooldown_timeSlow = 10;
cooldown_timer = 0;

ralenti_limit = 360;
ralenti = ralenti_limit;

temps_combo_max = 120;
temps_combo_timer = temps_combo_max;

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