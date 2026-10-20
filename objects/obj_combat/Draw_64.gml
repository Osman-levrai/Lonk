// Terrain dessiné ici. Le menu est scr_combat_menu (pas le Draw de menu_parent).
// voir docs/15-points-action-read.md

aventure_gui_ortho();
if (!variable_instance_exists(id, "equipe_joueur")) exit;
if (equipe_joueur == noone || equipe_ennemi == noone) exit;

var _ctrl = instance_find(obj_turnBasedController, 0);
if (instance_exists(_ctrl) && _ctrl.etat_combat == "FIN") exit;

// Le ciblage dessine la scène lui-même. Les autres pages sont le menu unique.
if (instance_exists(menu_ciblage) && menu_ciblage.actif) exit;

draw_set_font(fnt_base);

// HUD fixe (fond uni) — zones et séparateur dans scr_draw_terrain (zoom caméra)
combat_hud_fond_terrain();

// Couche combat (acteurs + VFX avec caméra)
var surlignage = [];

// Choix d'ordre : surligne les empilés, le panneau est à côté (pas sur les PV).
if (instance_exists(_ctrl) && _ctrl.etat_combat == "ORDRE_EGALITE" && _ctrl.ordre_egalite_waiting_human) {
    var _ord = _ctrl.ordre_egalite_local;
    for (var _oi = 0; _oi < array_length(_ord); _oi++) {
        if (instance_exists(_ord[_oi].acteur)) {
            array_push(surlignage, { acteur: _ord[_oi].acteur, couleur: make_color_rgb(255, 209, 102) });
        }
    }
}
// Planning : Surligne l'acteur qui doit choisir son action
else if (instance_exists(_ctrl) && _ctrl.etat_combat == "PLANNING"
&& (combat_planning_global_active(id) || array_length(sequence) > 0)) {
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

if (read_etat == "prediction" && instance_exists(read_cible)) {
    array_push(surlignage, { acteur: read_cible, couleur: c_orange });
}

scr_draw_terrain(surlignage);
combat_hud_banniere_tour_actuelle();
combat_read_draw_hint(id);
combat_menu_draw(id);