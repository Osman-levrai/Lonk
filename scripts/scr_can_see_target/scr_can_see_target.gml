function scr_can_see_target(_target) {

    if (!instance_exists(_target)) return false;

    // 1. Distance
    var d = point_distance(x, y, _target.x, _target.y);
    if (d > view_distance) return false;

    // 2. Angle
    var dir_to_target = point_direction(x, y, _target.x, _target.y);
    var delta = angle_difference(view_direction, dir_to_target);

    if (abs(delta) > vue_angle) return false;

    // 3. Line of sight (collision)
    if (collision_line(
        x, y,
        _target.x, _target.y,
        obj_colision, 
        true,
        true
    )) {
        return false;
    }

    return true;
}
