// obj_menu_ciblage — pas de boutons menu_parent : ne jamais hériter le Step quand actif
if (!actif) {
    event_inherited();
    exit;
}

if (pause_le_jeu) global.game_paused = true;

if (timer_reset > 0) {
    timer_reset--;
    exit;
}

if (combat_avertissement_ouvert() && !(instance_exists(obj_combat.menu_avertissement) && id == obj_combat.menu_avertissement.id)) exit;

if (input_attente_relachement) {
    if (!InputCheck(INPUT_VERB.ACCEPT) && !InputCheck(INPUT_VERB.PAUSE)) {
        input_attente_relachement = false;
    }
}
if (mouse_attente_relachement) {
    if (!device_mouse_check_button(0, mb_left)) {
        mouse_attente_relachement = false;
    }
}

if (entree_bloquee > 0) entree_bloquee--;
if (ciblage_nav_cooldown > 0) ciblage_nav_cooldown--;

var move = move_ref;
if (move == noone) exit;

var _input_ok = (entree_bloquee <= 0) && !input_attente_relachement;
jeu_souris_tick();
var _souris_ok = _input_ok && !mouse_attente_relachement && jeu_souris_prete();

var confirmer  = (InputPressed(INPUT_VERB.ACCEPT) && _input_ok);
var retour     = InputPressed(INPUT_VERB.PAUSE);
var nav_gauche = (ciblage_nav_cooldown <= 0) && InputRepeat(INPUT_VERB.LEFT, 0, 10, 16);
var nav_droite = (ciblage_nav_cooldown <= 0) && InputRepeat(INPUT_VERB.RIGHT, 0, 10, 16);
var nav_haut   = (ciblage_nav_cooldown <= 0) && InputRepeat(INPUT_VERB.UP, 0, 10, 16);
var nav_bas    = (ciblage_nav_cooldown <= 0) && InputRepeat(INPUT_VERB.DOWN, 0, 10, 16);
var _dir_tenu  = InputCheck(INPUT_VERB.LEFT) || InputCheck(INPUT_VERB.RIGHT)
              || InputCheck(INPUT_VERB.UP) || InputCheck(INPUT_VERB.DOWN);

var gw = display_get_gui_width();
var gh = display_get_gui_height();
var mx = device_mouse_x_to_gui(0);
var my = device_mouse_y_to_gui(0);
var souris_clic = _souris_ok && mouse_check_button_pressed(mb_left);

var _is_terrain = combat_move_is_terrain(move) || (mode_ciblage == "terrain_place");

// ---------------------------------------------------------------
//  Retour
// ---------------------------------------------------------------
if (retour || (_souris_ok && mouse_check_button_pressed(mb_right))) {
    if (mode_ciblage == "retarget") {
        confirmer_retarget([]);
        exit;
    }
    if (mode_ciblage == "terrain_place") {
        pause_le_jeu = false;
        global.game_paused = false;
        mode_ciblage = "planning";
        placement_terrain_source = noone;
        if (instance_exists(obj_turnBasedController) && obj_turnBasedController.etat_combat == "RETARGET") {
            obj_turnBasedController.etat_combat = "RESOLVING";
            obj_turnBasedController.current_text = "";
        }
    }
    actif   = false;
    visible = false;
    depth   = 0;
    combat_menu_ouvrir(obj_combat, "capacites");
    exit;
}

// ---------------------------------------------------------------
//  Ciblage terrain — déplacer le patch puis confirmer
// ---------------------------------------------------------------
if (_is_terrain) {

    if (nav_gauche || nav_droite || nav_haut || nav_bas) {
        ciblage_nav_cooldown = 4;
    }
    if (nav_gauche)      ciblage_terrain_nav(-1, 0);
    else if (nav_droite) ciblage_terrain_nav(1, 0);
    else if (nav_haut)   ciblage_terrain_nav(0, -1);
    else if (nav_bas)    ciblage_terrain_nav(0, 1);

    if (_souris_ok && !_dir_tenu && !(nav_gauche || nav_droite || nav_haut || nav_bas)) {
        var _survol_t = ciblage_souris_terrain(mx, my, gw, gh);
        if (souris_clic && _survol_t) confirmer = true;
    }

    if (confirmer) {
        input_attente_relachement = true;
        if (device_mouse_check_button(0, mb_left)) mouse_attente_relachement = true;
        fin_ciblage_terrain();
    }
    exit;
}

var _range_zone = (move.range == "zone" || move.range == "double_colle" || move.range == "ligne");

// ---------------------------------------------------------------
//  Navigation clavier
// ---------------------------------------------------------------
if (move.range != "all" && move.range != "ennemies" && move.range != "soi") {

    if (nav_gauche || nav_droite || nav_haut || nav_bas) {
        ciblage_nav_cooldown = 4;
    }

    if (move.range == "zone" || move.range == "double_colle") {
        if (nav_gauche)      ciblage_nav_colonne(-1);
        else if (nav_droite) ciblage_nav_colonne(1);
        else if (nav_haut)   ciblage_nav_vertical(-1);
        else if (nav_bas)    ciblage_nav_vertical(1);
    } else if (move.range == "ligne") {
        curseur.equipe = ciblage_camp_adv();
        if (nav_haut)      ciblage_nav_vertical(-1);
        else if (nav_bas)  ciblage_nav_vertical(1);
    } else {
        if (nav_haut)      ciblage_nav_vertical(-1);
        else if (nav_bas)  ciblage_nav_vertical(1);
        else if (nav_gauche || nav_droite) ciblage_nav_horizontal();
    }
}

// ---------------------------------------------------------------
//  Souris — zone/ligne : survol = viser, clic = confirmer
// ---------------------------------------------------------------
if (move.range == "all" || move.range == "ennemies" || move.range == "soi") {
    if (souris_clic) confirmer = true;
} else if (!(nav_gauche || nav_droite || nav_haut || nav_bas)) {

    if (_range_zone && _souris_ok) {
        var _survol = ciblage_souris_survol_zone(mx, my, gw, gh, move.range);
        if (souris_clic && _survol) {
            confirmer = true;
        }
    } else if (cooldown_switch_timer <= 0) {
        var acteurs_terrain = get_tous_acteurs();
        for (var i = 0; i < array_length(acteurs_terrain); i++) {
            var info = acteurs_terrain[i];
            if (info.acteur == noone) continue;

            var _vise_x1 = 0;
            var _vise_y1 = 0;
            var _vise_x2 = 0;
            var _vise_y2 = 0;
            if (variable_global_exists("aventure_horizon") && global.aventure_horizon) {
                var _wm = aventure_acteur_monde(info.acteur, info.case_, info.slot);
                var _rr = aventure_acteur_ecran_rect(info.acteur, _wm.x, _wm.y, _wm.scx, _wm.scy);
                _vise_x1 = _rr.x1;
                _vise_y1 = _rr.y1;
                _vise_x2 = _rr.x2;
                _vise_y2 = _rr.y2;
            } else {
                var pos = combat_cam_transform_pos_struct(get_pos_terrain_case(info.case_, info.slot, gw, gh));
                var _sc = variable_struct_exists(pos, "scale") ? pos.scale : 1;
                var hw  = sprite_get_width(info.acteur.sprite_index)  * abs(info.acteur.image_xscale) * 0.5 * _sc;
                var hh  = sprite_get_height(info.acteur.sprite_index) * abs(info.acteur.image_yscale) * 0.5 * _sc;
                _vise_x1 = pos.x - hw;
                _vise_y1 = pos.y - hh;
                _vise_x2 = pos.x + hw;
                _vise_y2 = pos.y + hh;
            }

            if (point_in_rectangle(mx, my, _vise_x1, _vise_y1, _vise_x2, _vise_y2)) {
                ciblage_depuis_acteur(info);
                if (souris_clic) confirmer = true;
            }
        }
    } else {
        cooldown_switch_timer--;
    }
}

// ---------------------------------------------------------------
//  Confirmation
// ---------------------------------------------------------------
if (confirmer) {
    if (mouse_check_button_pressed(mb_left)) global.combat_clic_vise = true;
    input_attente_relachement = true;
    if (device_mouse_check_button(0, mb_left)) mouse_attente_relachement = true;

    var acteur_actuel_ref = (mode_ciblage == "retarget" && action_retarget != noone)
        ? action_retarget.acteur : get_acteur_actuel().acteur;

    switch (move.range) {

        case "soi":
            if (combat_acteur_est_vivant(acteur_actuel_ref)) fin_ciblage([acteur_actuel_ref]);
            break;

        case "all":
            var cibles_all = [];
            var nb_j = min(obj_combat.nb_actives, combat_nb_creatures_camp("joueur"));
            var nb_e = min(obj_combat.nb_actives, combat_nb_creatures_camp("ennemi"));
            for (var i = 0; i < nb_j; i++) {
                var _cj = combat_get_creature("joueur", i);
                if (combat_acteur_est_vivant(_cj)) array_push(cibles_all, _cj);
            }
            for (var i = 0; i < nb_e; i++) {
                var _ce = combat_get_creature("ennemi", i);
                if (combat_acteur_est_vivant(_ce)) array_push(cibles_all, _ce);
            }
            if (combat_acteur_est_vivant(obj_combat.dresseur_joueur)) array_push(cibles_all, obj_combat.dresseur_joueur);
            if (combat_acteur_est_vivant(obj_combat.dresseur_ennemie) && obj_combat.type_combat != "sauvage") {
                array_push(cibles_all, obj_combat.dresseur_ennemie);
            }
            fin_ciblage(cibles_all);
            break;

        case "ennemies":
            var eq_adv = (obj_combat.tour_actuel == "joueur") ? obj_combat.equipe_ennemi : obj_combat.equipe_joueur;
            var dr_adv = (obj_combat.tour_actuel == "joueur") ? obj_combat.dresseur_ennemie : obj_combat.dresseur_joueur;
            var _camp_adv = (obj_combat.tour_actuel == "joueur") ? "ennemi" : "joueur";
            var cibles_ennemies = [];
            var nb_adv = min(obj_combat.nb_actives, combat_nb_creatures_camp(_camp_adv));
            for (var i = 0; i < nb_adv; i++) {
                var _ca = combat_get_creature(_camp_adv, i);
                if (combat_acteur_est_vivant(_ca)) array_push(cibles_ennemies, _ca);
            }
            if (combat_acteur_est_vivant(dr_adv) && obj_combat.type_combat != "sauvage") {
                array_push(cibles_ennemies, dr_adv);
            }
            fin_ciblage(cibles_ennemies);
            break;

        case "solo":
            var acteur_solo = _acteur_du_curseur();
            if (!combat_acteur_est_vivant(acteur_solo)) break;
            if (!peut_se_cibler_soi(move, acteur_actuel_ref, acteur_solo)) break;
            fin_ciblage([acteur_solo]);
            break;

        case "double":
            var acteur_double = _acteur_du_curseur();
            if (!combat_acteur_est_vivant(acteur_double)) break;
            if (!peut_se_cibler_soi(move, acteur_actuel_ref, acteur_double)) break;
            var deja = false;
            for (var i = 0; i < array_length(cibles_selectionnees); i++) {
                if (cibles_selectionnees[i] == acteur_double) { deja = true; break; }
            }
            if (!deja) array_push(cibles_selectionnees, acteur_double);
            if (array_length(cibles_selectionnees) >= 2) {
                fin_ciblage(cibles_selectionnees);
            }
            break;

        case "double_colle":
            var cibles_radius = get_acteurs_en_radius(curseur_zone, move.radius);
            var cibles_filtrees = [];
            for (var i = 0; i < array_length(cibles_radius); i++) {
                if (peut_se_cibler_soi(move, acteur_actuel_ref, cibles_radius[i]))
                    array_push(cibles_filtrees, cibles_radius[i]);
            }
            fin_ciblage(cibles_filtrees);
            break;

        case "zone":
            var cibles_zone = get_acteurs_en_case(curseur_zone);
            var cibles_filtrees_zone = [];
            for (var i = 0; i < array_length(cibles_zone); i++) {
                if (peut_se_cibler_soi(move, acteur_actuel_ref, cibles_zone[i]))
                    array_push(cibles_filtrees_zone, cibles_zone[i]);
            }
            fin_ciblage(cibles_filtrees_zone);
            break;

        case "ligne":
            var _camp_adv_l = ciblage_camp_adv();
            var cibles_ligne = get_acteurs_en_ligne(curseur.slot, _camp_adv_l);
            var cibles_filtrees_ligne = [];
            for (var li = 0; li < array_length(cibles_ligne); li++) {
                if (peut_se_cibler_soi(move, acteur_actuel_ref, cibles_ligne[li]))
                    array_push(cibles_filtrees_ligne, cibles_ligne[li]);
            }
            fin_ciblage(cibles_filtrees_ligne);
            break;
    }
}
