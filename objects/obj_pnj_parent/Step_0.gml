// 1. Si le manager est en train de parler, on ne fait rien
if (obj_dialogue_manager.active) exit;

// 2. Gestion du cooldown (décompte)
if (cooldown > 0) {
    cooldown--;
    exit; // Si on est en cooldown, on ignore les entrées
}

// 3. Détection du joueur et interaction
if (point_distance(x, y, player.x, player.y) < 30) {
	
	
    if (InputCheck(INPUT_VERB.ACCEPT)) {
		InputVerbConsume(INPUT_VERB.ACCEPT)
        var _diag = get_dialogue_valide();
        if (_diag != noone) {
            obj_dialogue_manager.demarrer_dialogue(_diag, id);
        }
		
    }
}