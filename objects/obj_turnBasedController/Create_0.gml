// Charge les bases de données (creatures / moves / dresseurs / talents / combats)
data_init();

// Configuration choisie depuis le menu Home (avec valeurs par défaut)
if (!variable_global_exists("combat_id"))  global.combat_id  = "test_dresseur";
if (!variable_global_exists("combat_pvp")) global.combat_pvp = false;
if (!variable_global_exists("combat_ia_joueur")) global.combat_ia_joueur = false;
if (!variable_global_exists("combat_ia_ennemi")) global.combat_ia_ennemi = true;
if (!variable_global_exists("combat_ia_type"))   global.combat_ia_type   = "aleatoire";
if (!variable_global_exists("combat_camp_humain")) global.combat_camp_humain = "joueur";
if (!variable_global_exists("combat_ordre_dynamique")) global.combat_ordre_dynamique = false;
combat_ordre_hud_reset();

// --- Construction du combat ---
var _setup;
if (variable_global_exists("combat_libre_active") && global.combat_libre_active) {
    _setup = combat_construire_libre();
    global.combat_libre_active = false;
} else {
    _setup = combat_construire(global.combat_id);
}
if (_setup == undefined) {
    show_debug_message("[COMBAT] Impossible de construire : " + string(global.combat_id));
    room_restart();
    exit;
}
equipe_joueur    = _setup.equipe_joueur;
equipe_ennemi    = _setup.equipe_ennemi;
dresseur_joueur  = _setup.dresseur_joueur;
dresseur_ennemie = _setup.dresseur_ennemie;
type_combat      = _setup.type; // "dresseur" ou "sauvage"
global.combat_type = type_combat; // lu par obj_combat à sa création

combat = instance_create_layer(0, 0, "Instances", obj_combat);
combat.equipe_joueur = equipe_joueur;
combat.dresseur_joueur = dresseur_joueur
combat.dresseur_ennemie = dresseur_ennemie
combat.equipe_ennemi = equipe_ennemi;

combat.combat_sync_nb_actives();

// Les acteurs TB sont dessinés en GUI — masqués dans la room
combat_prepare_acteurs_tb(_setup);
combat_sync_acteurs_terrain();
combat_terrain_poser_entrees();
combat.init_sequence();

// --- Initialisation visuelle (flip sprites pour le terrain GUI) ---
var i;
for (i = 0; i < array_length(equipe_joueur.creatures); i++) {
    var c = equipe_joueur.creatures[i];
    if (!instance_exists(c)) continue;
    c.image_xscale = abs(c.image_xscale);
}
for (i = 0; i < array_length(equipe_ennemi.creatures); i++) {
    var c = equipe_ennemi.creatures[i];
    if (!instance_exists(c)) continue;
    c.image_xscale = -abs(c.image_xscale);
}
if (instance_exists(dresseur_joueur)) {
    dresseur_joueur.image_xscale = abs(dresseur_joueur.image_xscale);
}
if (instance_exists(dresseur_ennemie)) {
    dresseur_ennemie.image_xscale = -abs(dresseur_ennemie.image_xscale);
}

timer_enable = 240 // timer temps réel
timer = 0

action_1 = [];
tours_fini = false;

// --- Système de Résolution pas-à-pas ---
global.animation_speed = 1.0; 
actions_queue = [];
talent_actions_queue = [];
ordre_egalite_actions = [];
ordre_egalite_groups = [];
ordre_egalite_gi = 0;
ordre_egalite_local = [];
ordre_egalite_focus = 0;
ordre_egalite_waiting_human = false;
ordre_egalite_group_start = 0;
ordre_egalite_group_count = 0;
ordre_egalite_decider_camp = "";
etat_combat = "PLANNING"; // "PLANNING", "ORDRE_EGALITE", "RESOLVING", ...
current_action = noone;
current_text = "";
current_stats = "";
timer_resolution = 0;
anim_attack_frame = 0;
anim_hit_applied  = false;
anim_hit_frame    = 2;
anim_attack_sprite = -1;
dash_vis_acteur = noone;
dash_frame = 0;
dash_frame_accum = 0;
dash_anim_speed = 1;
dash_phase_key = "";
dash_sub_phase = 0;
dash_sub_timer = 0;
move_timer_initial = 0;

// --- Caméra virtuelle GUI ---
var _gw0 = display_get_gui_width();
var _gh0 = display_get_gui_height();
cam_x = _gw0 * 0.5;
cam_y = _gh0 * 0.5;
cam_zoom = 1;
cam_tx = cam_x;
cam_ty = cam_y;
cam_tz = 1;
cam_shake = 0;
cam_idle_on = false;
cam_idle_mode = "";
cam_idle_ms = 0;
cam_idle_t = 0;
cam_idle_hold = 0;
cam_idle_i = -1;
cam_idle_bx = cam_x;
cam_idle_by = cam_y;
cam_idle_camp = "";
cam_idle_acteur = noone;
cam_mouse_x = device_mouse_x_to_gui(0);
cam_mouse_y = device_mouse_y_to_gui(0);

// --- VFX action (sprite fond + config courante) ---
vfx_acteur = noone;
vfx_cibles = [];
vfx_cfg = {};
vfx_bg_active = false;
vfx_bg_sprite = -1;
vfx_bg_frame = 0;
vfx_bg_alpha = 0.5;
vfx_bg_scale = 2.4;
vfx_bg_anchor = "acteur";
vfx_bg_ox = 0;
vfx_bg_oy = -30;
vfx_cam_zoom = 1.32;
vfx_cam_zoom_impact = 1.52;
vfx_move_ref = undefined;
anim_speed_mult = 1;
anim_frame_accum = 0;

atk_vis_acteur = noone;
atk_vis_sprite = -1;
atk_vis_subimg = 0;

// Résultat de combat : "" tant que le combat est en cours, puis "victoire" / "defaite"
combat_resultat = "";

combat_debug_init();

combat_triggers_reset();

roi_des_dieux_derniere_cible = noone;

effects_combat_reset();
scenario_appliquer_au_combat();
combat_pa_init();
combat_menu_run_self_tests();

combat_demarrer_planification(combat);
if (aventure_combat_sur_place()) depth = -20000;
