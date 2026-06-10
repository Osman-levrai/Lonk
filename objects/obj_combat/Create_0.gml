event_inherited();

equipe_joueur  = noone;
equipe_ennemi  = noone;
dresseur_joueur  = noone;
dresseur_ennemie = noone;

// Nombre de créatures actives par équipe (configurable)
nb_actives = 2;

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

langue_get = function(struct_texte) {
    if (is_struct(struct_texte)) {
        return variable_struct_get(struct_texte, global.langue) ?? "(?)";
    }
    return string(struct_texte);
};

_position_texte = function(_pos) {
    if (_pos == -1) return "G";
    if (_pos ==  1) return "D";
    return "C";
};

// Génère la séquence du tour selon nb_actives
// Résultat pour nb_actives=2 : ["creature:0", "dresseur", "creature:1"]
function init_sequence() {
    sequence       = [];
    sequence_index = 0;

    for (var i = 0; i < nb_actives; i++) {
        array_push(sequence, "creature:" + string(i));
        // Le dresseur agit après chaque créature sauf la dernière
        if (i < nb_actives - 1) {
            array_push(sequence, "dresseur");
        }
    }
}

// Appelé par les sous-menus quand une action est confirmée
function confirmer_action(_type, _data) {
    var equipe_active  = (tour_actuel == "joueur") ? equipe_joueur  : equipe_ennemi;
    var actions_active = (tour_actuel == "joueur") ? actions_joueur : actions_ennemi;
    var dresseur_actif = (tour_actuel == "joueur") ? dresseur_joueur : dresseur_ennemie;

    // Identifie qui vient d'agir
    var etape = sequence[sequence_index];
    var acteur = noone;

    if (string_pos("creature", etape) > 0) {
        var idx = get_creature_index(etape); // extrait le chiffre après "creature:"
        acteur = equipe_active.creatures[idx];
    } else {
        acteur = dresseur_actif;
    }

    array_push(actions_active, {
        acteur      : acteur,
        type_action : _type,
        data        : _data
    });

    sequence_index++;

    if (sequence_index >= array_length(sequence)) {
        // Cette équipe a fini
        sequence_index = 0;

        if (tour_actuel == "joueur") {
            if (global.combat_pvp) {
                // P1 vs P2 (hot-seat) : la main passe au joueur 2
                tour_actuel = "ennemi";
                init_sequence();
                activer();
            } else {
                // Le camp ennemi est piloté par l'IA :
                // elle remplit actions_ennemi et déclenche la résolution.
                desactiver_boutons();
                ai_jouer_tour_ennemi(id);
            }
        } else {
            obj_turnBasedController.tours_fini = true
        }
    }else{activer()}

}

// --- Boutons du menu principal ---
gui_x = display_get_gui_width()  / 2;
gui_y = display_get_gui_height() / 1.1;

var b_capacites = instance_create_layer(0, 0, "Instances", bouton_parent);
b_capacites.sprite_index    = spr_rpg_proto_menu;
b_capacites.sprite_initial  = spr_rpg_proto_menu;
b_capacites.sprite_hover    = spr_rpg_proto_menu_hover;
b_capacites.sprite_selected = spr_rpg_proto_menu_clicked;
b_capacites.texte    = { fr: "Capacités",    eng: "Abilities", jap: "わざ" };
b_capacites.x_offset = -240;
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
b_changer.x_offset = 240;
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
    b_capturer.x_offset = 480;
    b_capturer.y_offset = 0;
    array_push(boutons, b_capturer); // index 3
}

// Sous-menus
menu_capacites   = instance_create_layer(0, 0, "Instances", obj_menu_capacites);
menu_creatures   = instance_create_layer(0, 0, "Instances", obj_menu_creatures);
menu_deplacement = instance_create_layer(0, 0, "Instances", obj_menu_deplacement);
menu_resume      = instance_create_layer(0, 0, "Instances", obj_menu_resume);
menu_ciblage = instance_create_layer(0, 0, "Instances", obj_menu_ciblage);
menu_ciblage.parent = id;

menu_capacites.parent   = id;
menu_creatures.parent   = id;
menu_deplacement.parent = id;

pause_le_jeu = false;
init_sequence();
activer();