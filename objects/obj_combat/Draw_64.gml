event_inherited();

if (!variable_instance_exists(id, "equipe_joueur")) exit;
if (equipe_joueur == noone || equipe_ennemi == noone) exit;

// Combat terminé : l'écran de fin est dessiné par obj_turnBasedController
if (instance_exists(obj_turnBasedController) && obj_turnBasedController.etat_combat == "FIN") exit;

draw_set_font(fnt_base);

// Terrain toujours visible
var surlignage = [];

// Planning : Surligne l'acteur qui doit choisir son action
if (obj_turnBasedController.etat_combat == "PLANNING" && array_length(sequence) > 0) {
    var info_actuel = get_acteur_actuel();
    if (info_actuel.acteur != noone) {
        array_push(surlignage, { acteur: info_actuel.acteur, couleur: c_yellow });
    }
}
// Résolution : Surligne l'acteur qui effectue l'action
else if (obj_turnBasedController.etat_combat != "PLANNING" && obj_turnBasedController.current_action != noone) {
    var _ca = obj_turnBasedController.current_action;
    if (is_struct(_ca) && variable_struct_exists(_ca, "acteur") && instance_exists(_ca.acteur)) {
        array_push(surlignage, { acteur: _ca.acteur, couleur: c_white });
    } else if (is_struct(_ca) && variable_struct_exists(_ca, "target") && instance_exists(_ca.target)) {
        // Action de talent : on surligne la cible de l'effet
        array_push(surlignage, { acteur: _ca.target, couleur: c_white });
    }
}

scr_draw_terrain(surlignage);

// ---------------------------------------------------------------
//  Indicateur de tour (bas de l'écran)
// ---------------------------------------------------------------
var gw = display_get_gui_width();
var gh = display_get_gui_height();

if (array_length(sequence) == 0) exit;

var etape        = sequence[sequence_index];
var est_dresseur = (etape == "dresseur");
var equipe_active  = (tour_actuel == "joueur") ? equipe_joueur  : equipe_ennemi;
var dresseur_actif = (tour_actuel == "joueur") ? dresseur_joueur : dresseur_ennemie;

var nom_acteur = "";
if (est_dresseur) {
    nom_acteur = langue_get(dresseur_actif.name);
} else {
    var idx = get_creature_index(etape);
    nom_acteur = langue_get(equipe_active.creatures[idx].name);
}

draw_set_color(c_yellow);
draw_set_halign(fa_center);
draw_text(gw / 2, gh - 30,
    (tour_actuel == "joueur" ? "Votre tour" : "Tour ennemi")
    + " — " + nom_acteur + " agit");
draw_set_halign(fa_left);
draw_set_color(c_white);