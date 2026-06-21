if (!touchable || invulnerable) exit;
scr_get_hit();
hit_timer = max(hit_timer, 12);
flash_alpha = max(flash_alpha, 3);
