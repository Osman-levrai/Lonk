function scr_get_nearest_enemy(_radius) {

    var ennemi = noone;
    var dmin = _radius;

    with (obj_ennemie_TestD1) {
        var d = point_distance(x, y, other.x, other.y);
        if (d < dmin) {
            dmin = d;
            ennemi = id;
        }
    }
    return ennemi;
}
