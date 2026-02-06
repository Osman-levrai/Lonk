// ===============================
// Create Event — obj_menu_parent
// ===============================

boutons = [];
index = 0;
actif = true;
initier = true;
temporaire = false;

// Nouvelle variable pour unifier Clavier et Souris
// Si TRUE, l'enfant saura qu'on a validé (peu importe comment)
action_validee = false; 

cooldown_timer = 0;
cooldown = 0;
cooldown_reset = 0;
timer_reset = 0;
tjrs_visible = false;
roomSpeedDefault = room_speed;

parent = noone;

// Position logique du menu
menu_x = x;
menu_y = y;

// Variables pour détecter le mouvement de la souris
mouse_last_x = device_mouse_x_to_gui(0);
mouse_last_y = device_mouse_y_to_gui(0);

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
    // On force l'initiation pour remettre les bons sprites
    initier = true; 
}

function set_boutons_position(_x, _y){
    menu_x = _x;
    menu_y = _y;
}

function activer(){
    actif = true;
    visible = true;
    timer_reset = 20;
    global.game_paused = true;
    action_validee = false;
    initier = true;
}

function quitter(){
    if (keyboard_check_pressed(ord("X"))) {
        actif = false;
        visible = false;
        desactiver_boutons();
        // Vérification de sécurité si l'objet existe
        if (variable_instance_exists(objCombat_tactical, "menu_deja_activer")) {
            objCombat_tactical.menu_deja_activer = false;
        }
    }
}