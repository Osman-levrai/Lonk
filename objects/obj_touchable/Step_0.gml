if (knockback_timer > 0) {
    knockback_timer--;
    if (knockback_timer <= 0) {
        hspeed = 0;
        vspeed = 0;
    }
}