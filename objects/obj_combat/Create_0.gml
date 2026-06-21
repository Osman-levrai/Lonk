event_inherited();

equipe_joueur  = noone;
equipe_ennemi  = noone;
dresseur_joueur  = noone;
dresseur_ennemie = noone;

// Nombre de créatures actives par équipe (recalculé via combat_sync_nb_actives)
nb_actives = 2;
nb_actives_max = 2; // slots terrain actuels (haut / bas)

// Type de combat : "dresseur" (classique) ou "sauvage" (capture possible)
type_combat = variable_global_exists("combat_type") ? global.combat_type : "dresseur";

// Tour : "joueur" ou "ennemi"
tour_actuel = "joueur";

// Étape dans le tour : "creature_0", "dresseur", "creature_1", "fin"
// On génère la séquence dynamiquement dans init_sequence()
sequence      = []; // ex: ["creature", "dresseur", "creature"]
sequence_index = 0;

// Stockage des actions
actions_joueur = [];
actions_ennemi = [];

// Cases 0-5 pour chaque acteur
// Index : [0]=creature0, [1]=creature1, [2]=dresseur
cases_joueur = [1, 2, 1];  // creature0→C_soi, creature1→D_soi, dresseur→G_soi
cases_ennemi = [4, 3, 4];  // creature0→C_ennemi, creature1→G_ennemi, dresseur→D_ennemi

// UI
etat_ui             = ETAT_UI.HUD;
capacite_select     = 0;
creature_resume_ref = noone;
LIGNE_H             = 50;
mode_switch_ko      = false;
slot_switch_ko      = -1;

langue_get = function(struct_texte) {
    if (is_struct(struct_texte)) {
        return variable_struct_get(struct_texte, global.langue) ?? "(?)";
    }
    return string(struct_texte);
};

combat_terrain_patches = [];
combat_triggers_list = [];

_position_texte = function(_pos) {
    if (_pos == -1) return "G";
    if (_pos ==  1) return "D";
    return "C";
};

// Génère la séquence du tour : créatures + dresseur (le dresseur joue toujours).
// Combat sauvage côté ennemi : seule la créature sauvage agit (pas de dresseur humain).
function init_sequence() {
    sequence       = [];
    sequence_index = 0;

    if (type_combat == "sauvage" && tour_actuel == "ennemi") {
        var _cs = combat_get_creature("ennemi", 0);
        if (instance_exists(_cs)) {
            array_push(sequence, "creature:0");
        }
        return;
    }

    var _camp = tour_actuel;
    var _dresseur = (_camp == "joueur") ? dresseur_joueur : dresseur_ennemie;

    // Ordre terrain : créature haut (0) → dresseur (milieu) → créature bas (1)
    // Slots actifs KO inclus → switch obligatoire géré dans activer()
    var _c0 = combat_get_creature(_camp, 0);
    if (instance_exists(_c0)) {
        array_push(sequence, "creature:0");
    }
    if (instance_exists(_dresseur) && combat_acteur_est_vivant(_dresseur)) {
            array_push(sequence, "dresseur");
    }
    if (nb_actives > 1) {
        var _c1 = combat_get_creature(_camp, 1);
        if (instance_exists(_c1)) {
            array_push(sequence, "creature:1");
        }
    }
}

/// nb_actives = slots terrain (2). Les créatures manquantes laissent un slot vide.
function combat_sync_nb_actives() {
    nb_actives = nb_actives_max;
}

// Appelé par les sous-menus quand une action est confirmée
function combat_get_acteur_planification() {
    var dresseur_actif = (tour_actuel == "joueur") ? dresseur_joueur : dresseur_ennemie;
    if (array_length(sequence) == 0 || sequence_index >= array_length(sequence)) return noone;

    var etape = sequence[sequence_index];
    if (string_pos("creature", etape) > 0) {
        var idx = get_creature_index(etape);
        return combat_get_creature((tour_actuel == "joueur") ? "joueur" : "ennemi", idx);
    }
    return dresseur_actif;
}

function combat_apres_entree_sequence() {
    mode_switch_ko = false;
    if (sequence_index >= array_length(sequence)) {
        sequence_index = 0;
        if (tour_actuel == "joueur") {
            tour_actuel = "ennemi";
            init_sequence();
            combat_continuer_planification_camp(id);
        } else {
            obj_turnBasedController.tours_fini = true;
        }
    } else {
        activer();
    }
}

function combat_passer_tour_acteur() {
    sequence_index++;
    combat_apres_entree_sequence();
}

/// @description Créature active KO : switch obligatoire ou passage automatique.
function combat_gerer_acteur_ko_planification() {
    if (!combat_camp_est_humain(tour_actuel) || array_length(sequence) == 0) return false;
    if (sequence_index < 0 || sequence_index >= array_length(sequence)) return false;

    var etape = sequence[sequence_index];
    var _acteur = noone;

    if (etape == "dresseur") {
        _acteur = (tour_actuel == "joueur") ? dresseur_joueur : dresseur_ennemie;
    } else if (string_pos("creature", etape) > 0) {
        _acteur = combat_get_creature(tour_actuel, get_creature_index(etape));
    }

    if (!instance_exists(_acteur) || combat_acteur_est_vivant(_acteur)) return false;

    if (combat_reserve_vivante_disponible(tour_actuel) && string_pos("creature", etape) > 0) {
        mode_switch_ko = true;
        slot_switch_ko = get_creature_index(etape);
        actif = false;
        menu_creatures.refresh_switch_ko(slot_switch_ko);
        return true;
    }

    combat_passer_tour_acteur();
    return true;
}

/// @description Switch immédiat après KO (terrain + planification du remplaçant).
function combat_switch_ko_immediat(_out_idx, _in_idx) {
    var _ko = combat_get_creature(tour_actuel, _out_idx);
    if (!instance_exists(_ko)) {
        combat_passer_tour_acteur();
        return;
    }

    var _action = {
        acteur      : _ko,
        type_action : "switch",
        data        : { out_index: _out_idx, in_index: _in_idx }
    };
    execute_switch_logic(_action);

    mode_switch_ko = false;
    slot_switch_ko = -1;

    if (instance_exists(menu_creatures)) {
        menu_creatures.actif   = false;
        menu_creatures.visible = false;
        menu_creatures.depth   = 0;
    }

    activer();
}

function annuler_avertissement() {
    if (instance_exists(menu_avertissement)) {
        menu_avertissement.annuler();
    }
}

function confirmer_action(_type, _data, _forcer = false, _menu_source = noone) {
    if (!_forcer) {
        var _acteur = combat_get_acteur_planification();
        var _txt = combat_action_avertissement_texte(_acteur, _type, _data);
        if (_txt != "" && instance_exists(menu_avertissement)) {
            menu_avertissement.ouvrir(_txt, _type, _data, _menu_source);
            return;
        }
    }

    var equipe_active  = (tour_actuel == "joueur") ? equipe_joueur  : equipe_ennemi;
    var actions_active = (tour_actuel == "joueur") ? actions_joueur : actions_ennemi;
    var dresseur_actif = (tour_actuel == "joueur") ? dresseur_joueur : dresseur_ennemie;

    // Identifie qui vient d'agir
    var etape = sequence[sequence_index];
    var acteur = noone;

    if (string_pos("creature", etape) > 0) {
        var idx = get_creature_index(etape);
        acteur = combat_get_creature((tour_actuel == "joueur") ? "joueur" : "ennemi", idx);
    } else {
        acteur = dresseur_actif;
    }

    if (!instance_exists(acteur)) {
        combat_passer_tour_acteur();
        exit;
    }

    if (!combat_acteur_est_vivant(acteur) && _type != "switch") {
        combat_gerer_acteur_ko_planification();
        exit;
    }

    if (_type == "switch" && mode_switch_ko) {
        combat_switch_ko_immediat(_data.out_index, _data.in_index);
        exit;
    }

    array_push(actions_active, {
        acteur      : acteur,
        type_action : _type,
        data        : _data
    });

    mode_switch_ko = false;
    sequence_index++;
    combat_apres_entree_sequence();
}

// --- Boutons du menu principal (colonne verticale bas-gauche) ---
nav_axes          = "vertical";
pause_ferme_menu  = false;

var _gw = display_get_gui_width();
var _gh = display_get_gui_height();
gui_x = 100;
gui_y = _gh - 56;

var b_capacites = instance_create_layer(0, 0, "Instances", bouton_parent);
b_capacites.sprite_index    = spr_rpg_proto_menu;
b_capacites.sprite_initial  = spr_rpg_proto_menu;
b_capacites.sprite_hover    = spr_rpg_proto_menu_hover;
b_capacites.sprite_selected = spr_rpg_proto_menu_clicked;
b_capacites.texte    = { fr: "Capacités",    eng: "Abilities", jap: "わざ" };
b_capacites.x_offset = 0;
b_capacites.y_offset = 0;

var b_deplacement = instance_create_layer(0, 0, "Instances", bouton_parent);
b_deplacement.sprite_index    = spr_rpg_proto_menu;
b_deplacement.sprite_initial  = spr_rpg_proto_menu;
b_deplacement.sprite_hover    = spr_rpg_proto_menu_hover;
b_deplacement.sprite_selected = spr_rpg_proto_menu_clicked;
b_deplacement.texte    = { fr: "Déplacement", eng: "Move",     jap: "いどう" };
b_deplacement.x_offset = 0;
b_deplacement.y_offset = 0;

var b_changer = instance_create_layer(0, 0, "Instances", bouton_parent);
b_changer.sprite_index    = spr_rpg_proto_menu;
b_changer.sprite_initial  = spr_rpg_proto_menu;
b_changer.sprite_hover    = spr_rpg_proto_menu_hover;
b_changer.sprite_selected = spr_rpg_proto_menu_clicked;
b_changer.texte    = { fr: "Changer",     eng: "Switch",    jap: "こうたい" };
b_changer.x_offset = 0;
b_changer.y_offset = 0;

array_push(boutons, b_capacites);   // index 0
array_push(boutons, b_deplacement); // index 1
array_push(boutons, b_changer);     // index 2

// Bouton Capturer — uniquement en combat sauvage
if (type_combat == "sauvage") {
    var b_capturer = instance_create_layer(0, 0, "Instances", bouton_parent);
    b_capturer.sprite_index    = spr_rpg_proto_menu;
    b_capturer.sprite_initial  = spr_rpg_proto_menu;
    b_capturer.sprite_hover    = spr_rpg_proto_menu_hover;
    b_capturer.sprite_selected = spr_rpg_proto_menu_clicked;
    b_capturer.texte    = { fr: "Capturer", eng: "Catch", jap: "つかまえる" };
    b_capturer.x_offset = 0;
    b_capturer.y_offset = 0;
    array_push(boutons, b_capturer); // index 3
}

// Empile les choix de haut en bas (index 0 en haut)
var _nb_menu = array_length(boutons);
var _pas_menu = 56;
for (var _mi = 0; _mi < _nb_menu; _mi++) {
    boutons[_mi].y_offset = -(_nb_menu - 1 - _mi) * _pas_menu;
}

// Sous-menus
menu_capacites   = instance_create_layer(0, 0, "Instances", obj_menu_capacites);
menu_creatures   = instance_create_layer(0, 0, "Instances", obj_menu_creatures);
menu_deplacement = instance_create_layer(0, 0, "Instances", obj_menu_deplacement);
menu_resume      = instance_create_layer(0, 0, "Instances", obj_menu_resume);
menu_ciblage = instance_create_layer(0, 0, "Instances", obj_menu_ciblage);
menu_ciblage.parent = id;

menu_avertissement = instance_create_layer(0, 0, "Instances", obj_menu_avertissement);
menu_avertissement.parent = id;

menu_capacites.parent   = id;
menu_creatures.parent   = id;
menu_deplacement.parent = id;

pause_le_jeu = false;
// init_sequence() appelé après branchement des équipes (obj_turnBasedController)

// Draw GUI du terrain : visible doit rester true pendant la résolution
// (menu_parent.desactiver_boutons met visible=false → plus aucun sprite dessiné).
desactiver_boutons = function() {
    actif = false;
    visible = true;
    timer_reset = 20;
};

desactiver_boutons_clean = function() {
    for (var i = 0; i < array_length(boutons); i++) instance_destroy(boutons[i]);
    boutons = [];
    index = 0;
    actif = false;
    visible = true;
    timer_reset = 20;
};

activer = function() {
    actif = true;
    visible = true;
    image_alpha = 1;
    timer_reset = 0;
    action_validee = false;
    index = (array_length(boutons) > 0) ? 0 : -1;
    initier = true;
    navigation_souris = false;
    entree_bloquee = 0;
    pause_grace = 0;
    input_attente_relachement = InputCheck(INPUT_VERB.ACCEPT);
    mouse_last_x = device_mouse_x_to_gui(0);
    mouse_last_y = device_mouse_y_to_gui(0);
    reset_boutons_sprites();

    if (combat_gerer_acteur_ko_planification()) return;

    mode_switch_ko = false;

    // Menu ancré sous l'acteur courant (après init_sequence)
    if (is_array(sequence) && array_length(sequence) > 0 && sequence_index < array_length(sequence)) {
        var _info = get_acteur_actuel(id);
        if (instance_exists(_info.acteur)) {
            var _gw = display_get_gui_width();
            var _gh = display_get_gui_height();
            var _pos = get_pos_terrain_case(_info.case_, _info.slot, _gw, _gh);
            gui_x = _pos.x;
            gui_y = _pos.y + 44;
            var _nb = array_length(boutons);
            var _pas = 52;
            for (var _bi = 0; _bi < _nb; _bi++) {
                boutons[_bi].x_offset = 0;
                boutons[_bi].y_offset = _bi * _pas;
            }
        }
    }
};

cacher_menu_principal = function() {
    actif = false;
};

menu_enfant_actif = function() {
    if (mode_switch_ko && instance_exists(menu_creatures) && menu_creatures.actif) return true;
    var _menus = [menu_capacites, menu_deplacement, menu_creatures, menu_resume, menu_ciblage, menu_avertissement];
    for (var i = 0; i < array_length(_menus); i++) {
        var m = _menus[i];
        if (instance_exists(m) && m.actif) return true;
    }
    return false;
};

combat_annuler_derniere_intention = function() {
    if (array_length(actions_joueur) == 0) return false;
    array_pop(actions_joueur);
    sequence_index = max(0, sequence_index - 1);
    return true;
};

on_retour_racine = function() {
    if (menu_enfant_actif()) return true;
    if (combat_annuler_derniere_intention()) {
activer();
        return true;
    }
    return true; // ne pas fermer le menu combat
};

// activer() est appelé par obj_turnBasedController après init_sequence()