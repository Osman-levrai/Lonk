// ===============================
// Create Event — obj_menu_parent
// ===============================
boutons    = [];
index      = 0;
actif      = true;
initier    = true;
temporaire = false;

pause_le_jeu   = true;
action_validee = false;

cooldown_timer = 0;
cooldown       = 0;
cooldown_reset = 0;
timer_reset    = 0;
tjrs_visible   = false;
roomSpeedDefault = room_speed;

parent = noone;

// Position GUI — indépendant de la caméra
gui_x = 0;
gui_y = 0;

mouse_last_x = device_mouse_x_to_gui(0);
mouse_last_y = device_mouse_y_to_gui(0);

// ---------------------------------------------------------------
// FONCTIONS
// ---------------------------------------------------------------

// Résout le texte d'un bouton :
// - struct multilingue { fr, eng, jap } → lit global.langue
// - string directe → retourne telle quelle
// - vide ou absent   → retourne ""
function resoudre_texte(b) {
    if (!variable_instance_exists(b, "texte")) return "";
    if (is_struct(b.texte)) {
        return variable_struct_get(b.texte, global.langue) ?? "(?)";
    }
    return b.texte;
}

function desactiver_boutons() {
    for (var i = 0; i < array_length(boutons); i++) {
        boutons[i].visible = false;
    }
    actif      = false;
    visible    = false;
    timer_reset = 20;
}

function activer_boutons() {
    for (var i = 0; i < array_length(boutons); i++) {
        boutons[i].visible = true;
    }
    timer_reset = 20;
    initier     = true;
}

function activer() {
    actif      = true;
    visible    = true;
    timer_reset = 20;
    if (pause_le_jeu) global.game_paused = true;
    action_validee = false;
    initier        = true;
}

function desactiver_boutons_clean() {
    // Détruit les instances boutons ET vide le tableau
    // Utile pour les menus dynamiques (ex: liste capacités)
    for (var i = 0; i < array_length(boutons); i++) {
        instance_destroy(boutons[i]);
    }
    boutons     = [];
    index       = 0;
    actif       = false;
    visible     = false;
    timer_reset = 20;
}

function set_gui_position(_x, _y) {
    gui_x = _x;
    gui_y = _y;
}

function quitter() {
    if (parent != noone) {
        parent.activer();
        parent.tjrs_visible = false;
        actif   = false;
        visible = false;
        desactiver_boutons();
    } else {
        if (pause_le_jeu) global.game_paused = false;
        desactiver_boutons();
    }
    exit;
}