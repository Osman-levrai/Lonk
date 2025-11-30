// Script: scr_start_combat(cible_instance, mob_instance)
// Déclenche la transition vers la salle de combat en passant les données.
function scr_start_combat(_cible, _mob, _mob_pos) {
    
    // !!! ASSUREZ-VOUS QUE obj_game_controller EST PERSISTANT !!!
    var _controller = instance_find(objController, 0);

    if (instance_exists(_controller)) {
        ds_list_copy(_controller.list_mob, _mob);
		ds_list_copy(_controller.list_mob_pos, _mob_pos);
    }
    
    // 4. Détruire le mob du monde réel pour qu'il n'apparaisse pas dans la salle de combat
    instance_destroy(_mob);
    _controller.combatTactical = true;
    // 5. Changer de salle
    room_goto(tactical); 
}