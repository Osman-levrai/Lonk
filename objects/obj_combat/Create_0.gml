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
planning_global = [];
planning_global_index = 0;

// Stockage des actions
actions_joueur = [];
actions_ennemi = [];

// Cases 0-5 pour chaque acteur
// Index : [0]=creature0, [1]=creature1, [2]=dresseur
// [creature0, creature1, dresseur]. Une colonne par camp : le milieu de son terrain.
// Joueur : C (case 1). Ennemi : C (case 4). Les trois lignes restent haut / dresseur / bas.
cases_joueur = [1, 1, 1];
cases_ennemi = [4, 4, 4];
// Aventure : cases choisies sur la carte. Les tests gardent le milieu de chaque camp.
if (aventure_combat_sur_place()
&& variable_global_exists("aventure_cases_joueur") && is_array(global.aventure_cases_joueur)
&& variable_global_exists("aventure_cases_ennemi") && is_array(global.aventure_cases_ennemi)) {
    cases_joueur = global.aventure_cases_joueur;
    cases_ennemi = global.aventure_cases_ennemi;
}

// UI
etat_ui             = ETAT_UI.HUD;
capacite_select     = 0;
creature_resume_ref = noone;
LIGNE_H             = 50;
mode_switch_ko      = false;
slot_switch_ko      = -1;

langue_get = function(struct_texte) {
    var _t = combat_menu_texte(struct_texte);
    if (_t != "") return _t;
    return "(?)";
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

    // Ordre dynamique : tri par vitesse à la résolution (resolve_turn), pas en planification.
}

/// @description Réordonne sequence[] du camp courant par vitesse finale (planification).
function combat_init_sequence_sort_by_speed() {
    if (array_length(sequence) <= 1) return;
    var _entries = [];
    for (var i = 0; i < array_length(sequence); i++) {
        var _key = sequence[i];
        var _acteur = noone;
        if (_key == "dresseur") {
            _acteur = (tour_actuel == "joueur") ? dresseur_joueur : dresseur_ennemie;
        } else if (string_pos("creature", _key) > 0) {
            _acteur = combat_get_creature(tour_actuel, get_creature_index(_key));
        }
        if (!instance_exists(_acteur)) continue;
        var _vit = 0;
        if (variable_instance_exists(_acteur, "vitesse")) {
            var _terrain_ready = variable_instance_exists(_acteur, "case_")
                && (variable_instance_exists(_acteur, "slot") || variable_instance_exists(_acteur, "slot_visual"));
            _vit = _terrain_ready ? get_final_stat(_acteur, "vitesse") : real(_acteur.vitesse);
        }
        array_push(_entries, {
            key: _key,
            vit: _vit,
            acteur: _acteur
        });
    }
    var _n = array_length(_entries);
    for (var a = 0; a < _n - 1; a++) {
        for (var b = 0; b < _n - a - 1; b++) {
            if (_entries[b].vit < _entries[b + 1].vit) {
                var _tmp = _entries[b];
                _entries[b] = _entries[b + 1];
                _entries[b + 1] = _tmp;
            }
        }
    }
    sequence = [];
    for (var k = 0; k < _n; k++) {
        array_push(sequence, _entries[k].key);
    }
}

/// nb_actives = slots terrain (2). Les créatures manquantes laissent un slot vide.
function combat_sync_nb_actives() {
    nb_actives = nb_actives_max;
}

// Appelé par les sous-menus quand une action est confirmée
function combat_get_acteur_planification() {
    if (combat_planning_global_active(id)) {
        return combat_planning_queue_current_acteur(id);
    }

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
    if (combat_planning_use_global()) {
        obj_turnBasedController.tours_fini = true;
        return;
    }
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
    var _acteur = noone;
    var _camp = tour_actuel;
    var _etape_creature = false;

    if (combat_planning_global_active(id)) {
        _acteur = combat_planning_queue_current_acteur(id);
        _camp = get_actor_team(_acteur);
        for (var ci = 0; ci < nb_actives; ci++) {
            if (combat_get_creature(_camp, ci) == _acteur) {
                _etape_creature = true;
                break;
            }
        }
        if (!combat_camp_est_humain(_camp)) return false;
    } else {
        if (!combat_camp_est_humain(tour_actuel) || array_length(sequence) == 0) return false;
        if (sequence_index < 0 || sequence_index >= array_length(sequence)) return false;

        var etape = sequence[sequence_index];
        if (etape == "dresseur") {
            _acteur = (tour_actuel == "joueur") ? dresseur_joueur : dresseur_ennemie;
        } else if (string_pos("creature", etape) > 0) {
            _acteur = combat_get_creature(tour_actuel, get_creature_index(etape));
            _etape_creature = true;
        }
        _camp = tour_actuel;
    }

    if (!instance_exists(_acteur) || combat_acteur_est_vivant(_acteur)) return false;

    if (combat_reserve_vivante_disponible(_camp) && _etape_creature) {
        mode_switch_ko = true;
        slot_switch_ko = -1;
        for (var si = 0; si < nb_actives; si++) {
            if (combat_get_creature(_camp, si) == _acteur) {
                slot_switch_ko = si;
                break;
            }
        }
        menu_page = "switch_ko";
        menu_focus = "page";
        menu_i_page = 0;
        menu_hit_racine = -1;
        menu_hit_page = -1;
        return true;
    }

    combat_passer_tour_acteur();
    return true;
}

/// @description Switch immédiat après KO (terrain + planification du remplaçant).
function combat_switch_ko_immediat(_out_idx, _in_idx) {
    var _camp_sw = tour_actuel;
    if (combat_planning_global_active(id)) {
        _camp_sw = get_actor_team(combat_planning_queue_current_acteur(id));
    }
    tour_actuel = _camp_sw;
    var _ko = combat_get_creature(_camp_sw, _out_idx);
    if (!instance_exists(_ko)) {
        if (combat_planning_global_active(id)) combat_planning_skip_current(id);
        else combat_passer_tour_acteur();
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
    if (menu_page == "avertissement") {
        combat_menu_appliquer_echap(id, "annuler");
        return;
    }
    if (instance_exists(menu_avertissement)) menu_avertissement.annuler();
}

function confirmer_action(_type, _data, _forcer = false, _menu_source = noone) {
    if (!_forcer) {
        var _acteur = combat_get_acteur_planification();
        var _txt = combat_action_avertissement_texte(_acteur, _type, _data);
        if (_txt != "") {
            menu_warn_retour = menu_page;
            menu_warn_texte = _txt;
            menu_warn_type = _type;
            menu_warn_data = _data;
            menu_page = "avertissement";
            menu_focus = "page";
            menu_i_page = 0;
            menu_hit_page = -1;
            return;
        }
    }

    var acteur = combat_get_acteur_planification();
    var _camp_act = instance_exists(acteur) ? get_actor_team(acteur) : tour_actuel;
    tour_actuel = _camp_act;

    if (!instance_exists(acteur)) {
        if (combat_planning_global_active(id)) combat_planning_skip_current(id);
        else combat_passer_tour_acteur();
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

    // Actions bonus d'une read (points potentiels)
    if (combat_read_confirmer_bonus(id, acteur, _type, _data)) {
        mode_switch_ko = false;
        exit;
    }

    if (!combat_pa_peut_payer(acteur, _type, _data)) {
        combat_pa_popup_insuffisant(acteur, _type, _data);
        activer();
        exit;
    }

    if (combat_planning_global_active(id)) {
        combat_planning_commit_action(id, acteur, _type, _data);
        mode_switch_ko = false;
        exit;
    }

    var _act_plan = {
        acteur      : acteur,
        type_action : _type,
        data        : _data
    };
    combat_action_payer(_act_plan);
    var actions_active = (_camp_act == "joueur") ? actions_joueur : actions_ennemi;
    array_push(actions_active, _act_plan);

    mode_switch_ko = false;
    if (combat_pa_reprendre(acteur, _type, _act_plan.cout_pa ?? 0)) {
        activer();
    } else {
        sequence_index++;
        combat_apres_entree_sequence();
    }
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

b_capacites.action_id   = "capacites";
b_deplacement.action_id = "deplacement";
b_changer.action_id     = "changer";

array_push(boutons, b_capacites);
array_push(boutons, b_deplacement);
array_push(boutons, b_changer);

// Boutons du menu dynamique (voir combat_menu_construire, docs/15-points-action-read.md)
var __creer_bouton_menu = function(_action_id, _texte) {
    var _b = instance_create_layer(0, 0, "Instances", bouton_parent);
    _b.sprite_index    = spr_rpg_proto_menu;
    _b.sprite_initial  = spr_rpg_proto_menu;
    _b.sprite_hover    = spr_rpg_proto_menu_hover;
    _b.sprite_selected = spr_rpg_proto_menu_clicked;
    _b.texte     = _texte;
    _b.x_offset  = 0;
    _b.y_offset  = 0;
    _b.action_id = _action_id;
    _b.read_cible = noone;
    return _b;
};
bouton_pool = {
    capacites   : b_capacites,
    deplacement : b_deplacement,
    changer     : b_changer,
    capturer    : noone,
    read        : __creer_bouton_menu("read",     { fr: "Read",     eng: "Read",  jap: "よみ" }),
    passer      : __creer_bouton_menu("passer",   { fr: "Passer",   eng: "Pass",  jap: "パス" }),
    terminer    : __creer_bouton_menu("terminer", { fr: "Terminer", eng: "Done",  jap: "おわり" })
};
boutons_cibles_read = [];
for (var _rc = 0; _rc < nb_actives_max; _rc++) {
    array_push(boutons_cibles_read, __creer_bouton_menu("read_cible", { fr: "Read", eng: "Read", jap: "よみ" }));
}

// Points d'action (Lien) + Read
pa_camp = { joueur: 1, ennemi: 1 };
read_etat = "";
read_cible = noone;
read_data = undefined;
read_dresseur = noone;
read_potentiel_restant = 0;
souris_verrou = false;
forcer_dessin_boutons = false;

// Menu dessiné (scr_combat_menu) — une colonne racine + une page
menu_page = "";
menu_focus = "racine";
menu_i_racine = 0;
menu_i_page = 0;
menu_hit_racine = -1;
menu_hit_page = -1;
menu_creature_index = 0;
menu_resume_ref = noone;
menu_note = "";
menu_warn_type = "";
menu_warn_data = {};
menu_warn_texte = "";
menu_warn_retour = "";
menu_items_racine = [];
menu_items_page = [];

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
    b_capturer.action_id = "capturer";
    bouton_pool.capturer = b_capturer;
    array_push(boutons, b_capturer);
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
    var _pk = variable_struct_get_names(bouton_pool);
    for (var p = 0; p < array_length(_pk); p++) {
        if (instance_exists(bouton_pool[$ _pk[p]])) instance_destroy(bouton_pool[$ _pk[p]]);
    }
    for (var r = 0; r < array_length(boutons_cibles_read); r++) instance_destroy(boutons_cibles_read[r]);
    boutons = [];
    index = 0;
    actif = false;
    visible = true;
    timer_reset = 20;
};

activer = function() {
    menu_page = "";
    menu_focus = "racine";
    menu_i_racine = 0;
    menu_i_page = 0;
    menu_hit_racine = -1;
    menu_hit_page = -1;
    combat_menu_construire(id);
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
    mouse_attente_relachement = device_mouse_check_button(0, mb_left);
    if (mouse_attente_relachement) input_attente_relachement = true;
    mouse_last_x = device_mouse_x_to_gui(0);
    mouse_last_y = device_mouse_y_to_gui(0);
    reset_boutons_sprites();

    if (combat_gerer_acteur_ko_planification()) return;

    var _plan_pa = combat_get_acteur_planification();
    if (combat_pa_epuise(_plan_pa)) {
        if (combat_planning_global_active(id)) {
            planning_global_index++;
            combat_planning_suivant(id);
        } else {
            sequence_index++;
            combat_apres_entree_sequence();
        }
        return;
    }

    mode_switch_ko = false;

    // Menu ancré sous l'acteur courant
    if (combat_planning_global_active(id)
    || (is_array(sequence) && array_length(sequence) > 0 && sequence_index < array_length(sequence))) {
        var _info = get_acteur_actuel(id);
        // Prédiction de read : l'interface s'ouvre sous la créature lue
        if (read_etat == "prediction" && instance_exists(read_cible)) {
            var _tous = get_tous_acteurs();
            for (var _ti = 0; _ti < array_length(_tous); _ti++) {
                if (_tous[_ti].acteur == read_cible) { _info = _tous[_ti]; break; }
            }
        }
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
    // Le menu dessiné reste actif : la colonne racine doit rester cliquable.
    souris_verrou = device_mouse_check_button(0, mb_left);
};

menu_enfant_actif = function() {
    if (mode_switch_ko && instance_exists(menu_creatures) && menu_creatures.actif) return true;
    var _menus = [menu_capacites, menu_deplacement, menu_creatures, menu_resume, menu_ciblage, menu_avertissement];
    for (var i = 0; i < array_length(_menus); i++) {
        var m = _menus[i];
        if (instance_exists(m) && m.actif) return true;
    }
    if (instance_exists(menu_creatures) && variable_instance_exists(menu_creatures, "menu_actions")) {
        var _ma = menu_creatures.menu_actions;
        if (instance_exists(_ma) && _ma.actif) return true;
        if (instance_exists(_ma) && variable_instance_exists(_ma, "menu_resume")
        && instance_exists(_ma.menu_resume) && _ma.menu_resume.actif) return true;
    }
    return false;
};

combat_annuler_derniere_intention = function() {
    // Étapes de read sans action poussée : retour au menu du dresseur
    if (read_etat == "cible" || read_etat == "prediction") {
        combat_read_reset_etat(id);
        return true;
    }
    var _arr = (tour_actuel == "ennemi") ? actions_ennemi : actions_joueur;
    var _len = array_length(_arr);

    // Read en cours : on dépile une action bonus, puis la read elle-même
    if (read_etat == "bonus") {
        if (_len == 0) { combat_read_reset_etat(id); return true; }
        var _last = _arr[_len - 1];
        array_pop(_arr);
        combat_pa_rembourser(id, _last);
        if (_last.type_action == "read") {
            if (instance_exists(_last.acteur)) _last.acteur.pa_potentiel = undefined;
            combat_read_reset_etat(id);
        }
        return true;
    }

    if (_len == 0 || combat_planning_global_active(id)) {
        if (!combat_planning_global_active(id) || _len == 0) return false;
    }

    var _cur = combat_get_acteur_planification();
    var _last = _arr[_len - 1];
    array_pop(_arr);
    combat_pa_rembourser(id, _last);
    if (_last.type_action == "read" && instance_exists(_last.acteur)) {
        _last.acteur.pa_potentiel = undefined;
        combat_read_reset_etat(id);
    }

    var _meme = instance_exists(_cur) && _last.acteur == _cur;
    if (_meme) return true;

    if (combat_planning_global_active(id)) {
        var _file = planning_global;
        for (var _gi = 0; _gi < array_length(_file); _gi++) {
            if (_file[_gi].acteur == _last.acteur) {
                planning_global_index = _gi;
                break;
            }
        }
        return true;
    }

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
combat_savoir_charger();