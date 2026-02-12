// Si le manager parle, le PNJ ne doit RIEN faire
if (obj_dialogue_manager.active) exit;

// Sécurité : on attend que la touche espace soit relâchée pour accepter un nouveau dialogue
if (keyboard_check_released(vk_space)) exit; 

if (point_distance(x, y, player.x, player.y) < 50) {
    if (keyboard_check_pressed(vk_space)) {
        var _diag = get_dialogue_valide();
        if (_diag != noone) {
            obj_dialogue_manager.demarrer_dialogue(_diag, id);
        }
    }
}