function scr_find_best_flee_point(_enemy, _ally, _radius) {

    var best_score = -1;
    var best_x = x;
    var best_y = y;

    for (var a = 0; a < 360; a += 30) {

        var tx = x + lengthdir_x(_radius, a);
        var ty = y + lengthdir_y(_radius, a);

        // Inaccessible
        if (!mp_grid_path(grid, coop_path, x, y, tx, ty, true)) continue;

        var d_enemy = point_distance(tx, ty, _enemy.x, _enemy.y);
        var d_ally  = point_distance(tx, ty, _ally.x, _ally.y);

        // Proximité mur (raycast simple)
        var wall_dist = collision_line(
            tx, ty,
            tx + lengthdir_x(16, a),
            ty + lengthdir_y(16, a),
            obj_colision, true, true
        ) ? 1 : 0;

        // Score pondéré
        var _score =
            d_enemy * 1.5 +
            wall_dist * 200 -
            d_ally * 0.4;

        if (_score > best_score) {
            best_score = _score;
            best_x = tx;
            best_y = ty;
        }
    }

    return [best_x, best_y];
}