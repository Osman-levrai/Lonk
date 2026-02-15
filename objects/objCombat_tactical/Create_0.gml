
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

temps_combo_max = 4;
temps_combo_timer = temps_combo_max;

activate = false
menu_deja_activer = false;


global.npc_memory = {}; 

function save_npc_state(_id) {
    if (_id != "") global.npc_memory[$ _id] = true;
}

function check_npc_state(_id) {
    if (_id == "") return false;
    return variable_struct_exists(global.npc_memory, _id);
}


function activer_ennemmies(){
	for (var i = 0; i < array_length(_ennemies_array); i += 1) {
		var _mob_i = _ennemies_array[i];
		_mob_i.peut_jouer = true;
	}
}
function desactiver_ennemies(){
	for (var i = 0; i < array_length(_ennemies_array); i += 1) {
		var _mob_i = _ennemies_array[i];
		_mob_i.peut_jouer = false;
		_mob_i.speed = 0;
	}
}