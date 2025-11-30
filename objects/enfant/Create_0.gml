// Inherit the parent event
event_inherited();
actuel = true;
mere = maman;
change = ord("S");
attraper = ord("E");
maman_moov = ord("T");
choix = ord("X");
mode_tactical = keyboard_check_pressed(ord("X"));
tirage = ord(" ");
pause = false;


attrape = false;

distanceMax = 250;
distanceTirage = 50; //Distance ou l'on peut tirer en plus l'elastic pour mécanique de gameplay


// Apparence du lien
lien_couleur = c_white;  // tu peux changer la couleur
lien_epaisseur = 2;

// Variables de Ressort/Tirage
rigidite = 0.05;    // Votre rigidité de base
puissanceRessort = 20; // Facteur multiplicateur pour le jet (à ajuster)
entrain_tirer = false; // Pour savoir si on est en train de tirer
tirage_relache = false; // Pour signaler le relâchement
distanceTirage_actuelle = 0; // Distance ajoutée au maximum actuel (commence à 0)
vitesseTirage = 0.5;         // Vitesse à laquelle cette distance augmente (à ajuster)
vitesse = 3;
vitesse_max = 3;
vx = 0;
vy = 0;


