if (variable_instance_exists(id, "cam_id") && cam_id != -1) {
    camera_destroy(cam_id);
    cam_id = -1;
}
if (variable_instance_exists(id, "tiled_map")) tiled_liberer(tiled_map);
