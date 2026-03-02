parent = noone;
tir_de_parent = true;
ephemere = false;


vitesse_tir = 1;         // Vitesse de déplacement de l'arme
reach_max = 200;          // Distance maximum avant de s'arrêter/disparaître
direction_tir = 0;        // Sera défini par le viseur juste avant le shoot
distance_parcourue = 0;   // Compteur de distance

en_mouvement = false;     // État de l'arme

// ------------------------------------------------------------
// FONCTION D'ACTIVATION DU TIR
// ------------------------------------------------------------
function shoot() 
{
    if (!en_mouvement) {
        en_mouvement = true;
        visible = true;
        distance_parcourue = 0; // On reset la distance
        
        // Optionnel : orienter le sprite de l'arme dans la direction du tir
        image_angle = direction_tir; 
    }
}