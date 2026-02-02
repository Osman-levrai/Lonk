depth = -bbox_bottom;
if (global.game_paused) exit;

if (knockback_timer > 0) {
    knockback_timer--;
    if (knockback_timer <= 0) {
        hspeed = 0;
        vspeed = 0;
    }
}
//quand on se fait hit
if (kb_timer > 0)
{
	var t = kb_timer / kb_duration;

	// Force knockback par frame
	var add_x = lengthdir_x(kb_force * t, kb_dir);
	var add_y = lengthdir_y(kb_force * t, kb_dir);

	// Si déjà bloqué par un mur → on n'ajoute plus sur cet axe
	if (!kb_axis_lock_x) hspeed += add_x;
	if (!kb_axis_lock_y) vspeed += add_y;

	// Move + bounce
	var res = scr_move_with_bounce(hspeed, vspeed, 0.7);
	hspeed = res[0];
	vspeed = res[1];

	// 🔒 Lock des axes touchés
	if (res[2]) kb_axis_lock_x = true;
	if (res[3]) kb_axis_lock_y = true;

	kb_timer--;
	path_end()
} 
if(hspeed != 0 && in_knockback){hspeed *= poid;}
if(vspeed != 0 && in_knockback){vspeed *= poid;}
if(vspeed  == 0 && hspeed ==0 && in_knockback){in_knockback = false;}

// --- INTERACTION ---

ds_list_clear(leaves_hit_list);
var _count = collision_circle_list(x, y, 10, obj_feuille, false, true, leaves_hit_list, false);

if (_count > 0) {
    for (var i = 0; i < _count; i++) {
        var _leaf = leaves_hit_list[| i];
        
        // 2. LA CONDITION MAGIQUE
        // On déclenche l'anim SEULEMENT si la feuille ne sait pas qu'on est déjà là
        if (_leaf.joueur_est_dessus == false) {
            
            // A. On verrouille la feuille (elle ne bougera plus tant qu'on ne sort pas)
            _leaf.joueur_est_dessus = true;
            
            // B. On lance l'animation (Ton code d'origine)
            _leaf.timer_reset = 30;
            
            // Calcul du sens (Ton code d'origine)
            var _diff = _leaf.x - x;
            var _sens = sign(_diff);
            if (_sens == 0) _sens = 1; // Par défaut à droite si pile dessus
            
            // Application du choc
            _leaf.angle_velocite = -(_sens * 20); 
            _leaf.angle_velocite += random_range(-5, 5);
        }
    }
}