// ============================================================
// STEP EVENT - OBJ_BOX
// ============================================================

// --- 1. DETECTION JOUEURS (Contact Direct & Intelligent) ---
var _margin = 2; // Une petite marge aide à la détection
var _liste = ds_list_create();
var _nb = collision_rectangle_list(bbox_left-_margin, bbox_top-_margin, bbox_right+_margin, bbox_bottom+_margin, player_parent, false, true, _liste, false);

if (_nb > 0) {
    for (var i = 0; i < _nb; i++) {
        var _p = _liste[| i];
        
        // On ne calcule que si le joueur bouge
        if (_p.mx != 0 || _p.my != 0) {
            
            // 1. Calcul du vecteur Joueur -> Boîte
            var _dx = x - _p.x; // Distance en X vers le centre de la boîte
            var _dy = y - _p.y; // Distance en Y vers le centre de la boîte
            
            // 2. Détermination de l'Axe Dominant (Où suis-je ?)
            // Si abs(_dx) > abs(_dy), je suis sur le côté (Gauche ou Droite)
            // Sinon, je suis en Haut ou en Bas.
            
            var _valid_push = false; // Est-ce que je pousse correctement ?

            if (abs(_dx) > abs(_dy)) {
                // --- CAS HORIZONTAL (Je suis sur le côté) ---
                
                // Je ne pousse que si je bouge horizontalement (mx != 0)
                // ET que la direction de mon mouvement (sign mx) est la même que la direction vers la boîte (sign dx)
                if (_p.mx != 0 && sign(_dx) == sign(_p.mx)) {
                    pousser_x += _p.mx;
                    _valid_push = true;
                    // Note : On n'ajoute PAS _p.my ici (on glisse le long de la face)
                }
            } 
            else {
                // --- CAS VERTICAL (Je suis en haut ou en bas) ---
                
                // Je ne pousse que si je bouge verticalement
                // ET que je vais VERS la boîte
                if (_p.my != 0 && sign(_dy) == sign(_p.my)) {
                    pousser_y += _p.my;
                    _valid_push = true;
                    // Note : On n'ajoute PAS _p.mx ici
                }
            }
            
            // 3. Ajout du Poids (Seulement si la poussée est valide)
            // Si je longe le mur sans le pousser, je n'aide pas à le déplacer !
            if (_valid_push) {
                if (variable_instance_exists(_p, "poid")) poids_pousser += _p.poid;
                else poids_pousser += 10;
            }
        }
    }
}
ds_list_destroy(_liste);

// --- 2. APPLICATION DU MOUVEMENT ---
// (Le reste est inchangé, c'est parfait)
if (poids_pousser >= poids) {
    if (abs(pousser_x) > 0.1 || abs(pousser_y) > 0.1) {
        var _final_x = clamp(pousser_x, -5, 5);
        var _final_y = clamp(pousser_y, -5, 5);
        move_box_with_collision(id, _final_x, _final_y);
    }
}

// --- 3. RESET ---
pousser_x = 0;
pousser_y = 0;
poids_pousser = 0;

depth = -bbox_bottom;