function get_ennemi_proche(_rayon) {

    var ennemi = noone;
    var dist_min = _rayon;

    with (obj_ennemie_TestD1) {
        var d = point_distance(x, y, other.x, other.y);
        if (d < dist_min) {
            dist_min = d;
            ennemi = id;
        }
    }

    return ennemi;
}
