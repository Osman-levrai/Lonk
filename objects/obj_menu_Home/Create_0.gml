event_inherited();
jeu_rendu_verrouiller();

audio_group_load(audiogroup_default);
if (!instance_exists(obj_zone)) instance_create_depth(0, 0, -10000, obj_zone);

boutons = [];
nav_axes = "vertical";
pause_le_jeu = true;

// Au lancement : l'écran de fin (aperçu). Entrée / Échap / Continuer ouvre le hub.
// voir docs/08-debug-menus.md
screen = "fin_apercu";
fin_idx = 0;
focus = 0;
list_scroll = 0;

hub_items = [
    "Explorer l'overworld (carte principale)",
    "Combat sur mesure (équipes, bot, difficulté)",
    "Combat rapide vs IA (test dresseur)",
    "Affronter l'IA optimale",
    "Combat P1 vs P2 (même écran)",
    "Combat sauvage (test capture)",
    "Configurer les touches",
    "Scénarios de test (scenarios.json)",
    "Écran de fin (aperçu)",
    "Test aventure",
];
sc_focus = 0;
sc_scroll = 0;
sc_ids = [];

activer();

data_init();
aventure_hub_reprise();
scenario_consommer_launch_file();
