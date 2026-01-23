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
function move_object_with_collision(_object, _mx, _my)
{
    var steps, i, stepx, stepy;

    // ---- X ----
    if (_mx != 0)
    {
        steps = abs(_mx);
        stepx = sign(_mx);

        for (i = 0; i < steps; i++)
        {
            if (!place_meeting(_object.x + stepx, _object.y, obj_collision_parent))
                _object.x += stepx;
            else
                break;
        }
    }

    // ---- Y ----
    if (_my != 0)
    {
        steps = abs(_my);
        stepy = sign(_my);

        for (i = 0; i < steps; i++)
        {
            if (!place_meeting(_object.x, _object.y + stepy, obj_collision_parent))
                _object.y += stepy;
            else
                break;
        }
    }
}
