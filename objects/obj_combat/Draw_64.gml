// Ne pas appeler event_inherited() en premier : menu_parent sort si actif==false
// (pendant la résolution/animations), ce qui masquait tout le terrain.

if (!variable_instance_exists(id, "equipe_joueur")) exit;
if (equipe_joueur == noone || equipe_ennemi == noone) exit;

var _ctrl = instance_find(obj_turnBasedController, 0);
if (instance_exists(_ctrl) && _ctrl.etat_combat == "FIN") exit;

// Sous-menu ouvert : il dessine la scène lui-même (évite le fond par-dessus les boutons)
if (menu_enfant_actif()) exit;

draw_set_font(fnt_base);

// HUD fixe (couleurs, séparateur, labels) — jamais zoomé
combat_hud_fond_terrain();

// Couche combat (acteurs + VFX avec caméra)
var surlignage = [];

// Planning : Surligne l'acteur qui doit choisir son action
if (instance_exists(_ctrl) && _ctrl.etat_combat == "PLANNING" && array_length(sequence) > 0) {
    var info_actuel = get_acteur_actuel();
    if (info_actuel.acteur != noone) {
        array_push(surlignage, { acteur: info_actuel.acteur, couleur: c_yellow });
    }
}
// Résolution : Surligne l'acteur qui effectue l'action
else if (instance_exists(_ctrl) && _ctrl.etat_combat != "PLANNING" && _ctrl.current_action != noone) {
    var _ca = _ctrl.current_action;
    if (is_struct(_ca) && variable_struct_exists(_ca, "acteur") && instance_exists(_ca.acteur)) {
        array_push(surlignage, { acteur: _ca.acteur, couleur: c_white });
    } else if (is_struct(_ca) && variable_struct_exists(_ca, "target") && instance_exists(_ca.target)) {
        // Action de talent : on surligne la cible de l'effet
        array_push(surlignage, { acteur: _ca.target, couleur: c_white });
    }
}

scr_draw_terrain(surlignage);
combat_hud_banniere_tour_actuelle();

// Menu principal combat
if (actif) event_inherited();