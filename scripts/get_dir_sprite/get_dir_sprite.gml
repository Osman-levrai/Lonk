function get_dir_sprite(_x, _y, _idle)
{
    image_xscale = 1;

    // === PRIORITÉ HORIZONTALE ===
    if (abs(_x) > abs(_y))
    {
        if (_x < 0) image_xscale = -1;
        return _idle ? sprite_iddle_s : sprite_run_s;
    }

    // === BAS ===
    if (_y > 0)
    {
        if (_x < 0) image_xscale = -1;

        if (abs(_x) > 0.2)
            return _idle ? sprite_iddle_ds : sprite_run_ds;
        else
            return _idle ? sprite_iddle_down : sprite_run_down;
    }

    // === HAUT ===
    if (_x < 0) image_xscale = -1;

    if (abs(_x) > 0.2)
        return _idle ? sprite_iddle_us : sprite_run_us;
    else
        return _idle ? sprite_iddle_u : sprite_run_u;
}
