function scr_move_with_bounce(_vx, _vy, _bounce_factor)
{
    _bounce_factor ??= 0.7;

    var hit_x = false;
    var hit_y = false;

    // ---- X ----
    if (_vx != 0)
    {
        if (!place_meeting(x + _vx, y, obj_collision_parent))
        {
            x += _vx;
        }
        else
        {
            hit_x = true;

            while (!place_meeting(x + sign(_vx), y, obj_collision_parent))
            {
                x += sign(_vx);
            }
            _vx = -_vx * _bounce_factor;
        }
    }

    // ---- Y ----
    if (_vy != 0)
    {
        if (!place_meeting(x, y + _vy, obj_collision_parent))
        {
            y += _vy;
        }
        else
        {
            hit_y = true;

            while (!place_meeting(x, y + sign(_vy), obj_collision_parent))
            {
                y += sign(_vy);
            }
            _vy = -_vy * _bounce_factor;
        }
    }

    return [_vx, _vy, hit_x, hit_y];
}
