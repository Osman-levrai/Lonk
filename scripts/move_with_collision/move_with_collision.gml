function move_with_collision(_mx, _my)
{
    // ---- X ----
    if (_mx != 0)
    {
        if (!place_meeting(x + _mx, y, obj_colisions))
        {
            x += _mx;
        }
        else
        {
            // pixel perfect slide
            var signx = sign(_mx);
            while (!place_meeting(x + signx, y, obj_colisions))
            {
                x += signx;
            }
        }
    }

    // ---- Y ----
    if (_my != 0)
    {
        if (!place_meeting(x, y + _my, obj_colisions))
        {
            y += _my;
        }
        else
        {
            var signy = sign(_my);
            while (!place_meeting(x, y + signy, obj_colisions))
            {
                y += signy;
            }
        }
    }
}
