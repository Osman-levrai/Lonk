// Inherit the parent event
event_inherited();

if(actuel){
	if(keyboard_check_pressed(change)&& point_distance(x, y, mere.x, mere.y) < 20 ){
		mere.actuel = ! mere.actuel;
	} 
	// Distance actuelle
	var dx = mere.x - x;
	var dy = mere.y - y;
	var dist = point_distance(x, y, mere.x, mere.y);

	// Si on dépasse la longueur max de la corde
	if (dist > distanceMax && !attrape) {

	    // Détermination de l'état de tirage
	    var _etait_en_train_tirer = entrain_tirer; // Sauvegarde l'état précédent
	    entrain_tirer = keyboard_check(tirage);

	    // Si on vient de relâcher la touche 'tirage'
	    if (_etait_en_train_tirer && !entrain_tirer) {
	        tirage_relache = true;
		
	    } else {
	        tirage_relache = false; // Réinitialise après la première frame
	    }
    
	    // Direction du lien
	    var dir = point_direction(x, y, mere.x, mere.y);
    
	    // --- Calcul de l'Élongation ---
	    var depassement;
	    if (entrain_tirer) {
	    // On ne tire que si on dépasse vraiment la limite + tolérance
		    depassement = max(0, dist - (distanceMax + distanceTirage));
			// Plus on tire, plus on perd de vitesse (freinage proportionnel au dépassement)
			vitesse = max(0, vitesse_max -(dist - distanceMax)/20 )
		} else {
			// Quand on ne tire pas, vitesse normale
			depassement = max(0, dist - distanceMax);
			vitesse = vitesse_max;
		}
    
	    // --- Application de la Force ---
    
	    // Force de rappel normale (proportionnelle à la rigidité et à l’élongation)
	    var force = depassement * rigidite;
    
	    // SI on vient de relâcher la touche (catapulte !)
	    if (tirage_relache) {
	        // 1. Augmente la force de rappel instantanément
	        // On multiplie l'élongation par la puissance du ressort
	        force = depassement * rigidite * puissanceRessort; 
        
	        // 2. On applique la force comme une impulsion, 
	        // ce qui va créer le 'jet' intense
	        vx += lengthdir_x(force, dir);
	        vy += lengthdir_y(force, dir);
        
	        // OPTIONNEL : Vous pourriez aussi ajouter une petite vibration ou un son ici
	    } 
	    // SINON, si on est juste en rappel normal (ou si on tire mais sans le relâcher)
	    else {
	        // Application de la force de rappel normale
	        vx += lengthdir_x(force, dir);
	        vy += lengthdir_y(force, dir);
	    }
	} else if (dist > distanceMax && attrape) {
	    // Direction du lien
	    var dir = point_direction(mere.x, mere.y, x, y );

	    // Élongation (à quel point on dépasse la distance max)
	    var depassement = dist - distanceMax;

	    // Force de rappel proportionnelle à la rigidité et à l’élongation
	    var force = depassement * rigidite;

	    // Application de la force (on tire vers la mère)
	    mere.vx += lengthdir_x(force, dir);
	    mere.vy += lengthdir_y(force, dir);
	}

	// Friction pour stabiliser le mouvement
	vx *= 0.9;
	vy *= 0.9;

	x += vx;
	y += vy;


	// (Optionnel) Si tu veux limiter la distance stricte :
	if (dist > distanceMax * 5&& !keyboard_check(change)&& !attrape) {
	    x = mere.x - lengthdir_x(distanceMax, point_direction(mere.x, mere.y, x, y));
	    y = mere.y - lengthdir_y(distanceMax, point_direction(mere.x, mere.y, x, y));
	    vx = 0;
	    vy = 0;
	} 
	mere.mode_tactical = keyboard_check_pressed(ord("H"));
	if (keyboard_check_pressed(maman_moov)) {
	    // Si on n'enregistre ni ne rejoue
	    if (!mere.record && !mere.play) {
	        // Commence l'enregistrement
			actuel = false;
	        mere.record = true;
	        mere.temps_ecoule = 0;
			mere.initier_ombre();

	        // On vide la liste des anciens mouvements
	        ds_list_clear(mere.mouvements_enregistres); 
		
	    } 
	}
	if(!attrape && (!mere.record && !mere.play)){
		actuel = true;
	}
	if(keyboard_check(choix)){
		mere.pause = true;
	} else{mere.pause = false;}

}