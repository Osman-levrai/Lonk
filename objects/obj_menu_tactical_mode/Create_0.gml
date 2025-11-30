hud = instance_find(obj_case, 0);
selection = instance_find(obj_case_selectionne, 0);

hud.visible = false;
selection.visible = false;


mere = obj_maman_irreel;
fils = obj_enfant_irreel;

is_active = false;
peut_bouger = true;

quitter= ord("X");
defaultRoomSpeed = room_speed;

initalisation = false; //premier tours pas en slow motion
case_taille = 32;        // Taille de la grille
plan_x = round(fils.x / case_taille) * case_taille; // Initialiser sur la grille
plan_y = round(fils.y / case_taille) * case_taille;

function desac(){
	selection.visible = false;
	hud.visible =false;
	peut_bouger = false;
	is_active = false;
}