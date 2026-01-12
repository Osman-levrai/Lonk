// Create Event de objManagerCombat

// ... (Récupération des données du contrôleur et vérification) ...

var _controller = instance_find(objController, 0);

if (instance_exists(_controller) && _controller.list_mob != undefined) {

    // --- 1. Déclaration des variables de listes et mapping ---
    
    // Listes transférées (Contenu : Index d'objet de combat ou Chaîne de caractères)
    var _mob_objects = _controller.list_mob; 
    var _mob_positions = _controller.list_mob_pos;
    var _combat_object_map = tactical;
    // Si les listes n'existent pas ou sont vides, on ne continue pas
	
    var _num_mobs = ds_list_size(_mob_objects);


    // --- 2. INSTANCIATION DES MOBS EN FONCTION DES POSITIONS ENREGISTRÉES ---

    for (var i = 0; i < _num_mobs; i += 1) {
        
        // Récupérer le nom du mob (Chaîne de caractères)
        var _mob_i = ds_list_find_value(_mob_objects, i);

        // Récupérer les positions X et Y spécifiques pour l'interface de combat
        // L'indice du X est i * 2 et l'indice du Y est i * 2 + 1
        var _x_pos = ds_list_find_value(_mob_positions, i)[0]; 
        var _y_pos = ds_list_find_value(_mob_positions, i)[1]; 

        
        // Instanciation de l'objet de combat spécifique à la position désirée
        var _new_mob = instance_create_layer(
            _x_pos,   
            _y_pos,      
            "Instances_1", 
            _mob_i
        );
        
    }
    
    // --- 4. Nettoyage des listes temporaires du contrôleur (CRUCIAL) ---
    // ... (Assurez-vous que cette section est toujours présente après l'utilisation) ...
    ds_list_destroy(_mob_objects);
    ds_list_destroy(_mob_positions);
    _controller.list_mob = undefined;
    _controller.list_mob_pos = undefined;

}
if(mob_peut_bouger){
	if(InputCheck(INPUT_VERB.ACCEPT) &&  !menu_deja_activer && _enfant.actuel && interface_fils.timer_reset <=0){
		interface_fils.activer();
	}
	if(InputCheck(INPUT_VERB.RALENTI) && ralenti >0){
		room_speed = defaultRoomSpeed / RALENTISSEMENT;
		ralenti -= 1 * RALENTISSEMENT;
	} else{
		room_speed = defaultRoomSpeed;
	}
}