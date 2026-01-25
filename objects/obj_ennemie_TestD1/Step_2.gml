// ===============================
// PATHFINDING — STEP END EVENT
// ===============================

if (path_need_recalc && target != noone) {

    path_need_recalc = false;

    // Nettoyage OBLIGATOIRE (évite fuite mémoire)
    if (path != -1) {
        path_delete(path);
    }

    path = path_add();

    if (mp_grid_path(
        grid,
        path,
        x, y,
        target.x, target.y,
        true
    )) {
        path_start(path, speed_base, path_action_stop, false);
        following_path = true;
    } else {
        following_path = false;
    }
}
