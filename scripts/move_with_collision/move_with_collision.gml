function move_with_collision(_mx, _my)
{
    // ---- X ----
    if (_mx != 0)
    {
        if (!place_meeting(x + _mx, y, obj_collision_parent))
        {
            x += _mx;
        }
        else
        {
            // pixel perfect slide
            var signx = sign(_mx);
            while (!place_meeting(x + signx, y, obj_collision_parent))
            {
                x += signx;
            }
        }
    }

    // ---- Y ----
    if (_my != 0)
    {
        if (!place_meeting(x, y + _my, obj_collision_parent))
        {
            y += _my;
        }
        else
        {
            var signy = sign(_my);
            while (!place_meeting(x, y + signy, obj_collision_parent))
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
function move_box_with_collision(_object, _mx, _my)
{
    // On change le contexte : tout ce qui est dans ce bloc est exécuté par la BOÎTE elle-même
    with (_object)
    {
        // ---- X ----
        if (_mx != 0)
        {
            // On vérifie si on VA toucher un mur (obj_collision_parent)
            if (place_meeting(x + _mx, y, obj_collision_parent))
            {
                // Si on touche, on avance pixel par pixel jusqu'au mur
                var signx = sign(_mx);
                while (!place_meeting(x + signx, y, obj_collision_parent))
                {
                    x += signx;
                }
                // On annule le reste du mouvement car on a touché le mur
                _mx = 0; 
            }
            // On applique le mouvement (soit complet, soit 0 si on a touché)
            x += _mx;
        }

        // ---- Y ----
        if (_my != 0)
        {
            // On vérifie si on VA toucher un mur
            if (place_meeting(x, y + _my, obj_collision_parent))
            {
                // Si on touche, on avance pixel par pixel
                var signy = sign(_my);
                while (!place_meeting(x, y + signy, obj_collision_parent))
                {
                    y += signy;
                }
                // On annule le reste du mouvement
                _my = 0;
            }
            // On applique le mouvement
            y += _my;
        }
    }
}