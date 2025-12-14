// Inherit the parent event
event_inherited();
// Variables de contrôle
record = false; // Est-ce qu'on enregistre ?
play = false;   // Est-ce qu'on rejoue ?
temps_record_max = 200; // Durée max de l'enregistrement (en steps/frames)
temps_ecoule = 0;      // Compteur d'étapes

speedInitiale = vitesse;
speedOmbre= vitesse*10;

choix = ord("F");

pause = false // pour pouvoir le faire attendre
fils = obj_enfant_irreel;
ombre = instance_create_layer(0,0, "Instances_1", ombreM);

// Liste pour stocker les mouvements. On stockera des paires (x, y) ou mieux, les entrées.
// Pour la simplicité, stockons les coordonnées (x, y) à chaque étape.
// On pourrait stocker les inputs pour être plus robuste aux collisions/etc.
mouvements_enregistres = ds_list_create();

// Vitesse normale du personnage, si besoin
vitesse = 3;
vx =0;
vy = 0;
// Variables ajoutées pour suivre le chemin de la sélection
selection_instances_ids = [];

function initier_ombre(){
	ombre.x = x;
	ombre.y = y;
}
case_taille = 32; // La taille d'une case en pixels (ajustez à votre jeu)
mouvements_max = 10; // Le nombre maximal de mouvements (cases) enregistrables

// Nouvelle liste pour stocker les DIRECTIONS de mouvement (au lieu des coordonnées)
directions_enregistrees = ds_list_create();
tactical_mode = true;
// --- Variables pour la Relecture Fluide ---
temps_relecture_par_case = 10; // Nombre de frames pour se déplacer d'une case à l'autre (fluidité)
step_deplacement = 0;         // Compteur interne pour le mouvement progressif (doit commencer à 0)
x_cible = 0;                  // Position X de la case finale de l'étape en cours
y_cible = 0;                  // Position Y de la case finale de l'étape en cour


function clear_ombre(){
	var bloc = array_pop(selection_instances_ids)
	while(bloc){
		instance_destroy(bloc);
		bloc = array_pop(selection_instances_ids);
	}

}


play_step_counter = 0;
//changement de personnage mode
switch_mode = false;
DefaultRoomSpeed =room_speed;

couleur_contour = c_red;

cooldown_speed_switch = 10;
cooldown_speed_switch_timer = cooldown_speed_switch;