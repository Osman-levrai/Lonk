if (!surface_exists(paint_surface)) {
    paint_surface = surface_create(room_width, room_height);
    surface_set_target(paint_surface);
    draw_clear_alpha(c_black, 0);
    surface_reset_target();
	clear_cell_surface = surface_create(tile_size, tile_size);

	surface_set_target(clear_cell_surface);
	draw_clear_alpha(c_black, 0);
	surface_reset_target();

}
