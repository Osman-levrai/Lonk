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