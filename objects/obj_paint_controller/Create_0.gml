tile_size = 16;

grid_w = room_width div tile_size;
grid_h = room_height div tile_size;

// grille logique
grid = ds_grid_create(grid_w, grid_h);
ds_grid_clear(grid, -1);

// surface de peinture
paint_surface = -1;

// (frame start, x, y, w, h, lifetime, damage,
//  knockback_force, knockback_duration, hit_stun,
//  shield_knockback, shield_lag)
list_hitbox_attack = instance_create_layer(0, 0, "Instances", obj_attack)
scr_add_hitbox_to_attack(list_hitbox_attack, [0.2, 0, 0, 0.3, 0.3, 0.001, 3, 
								0.1, 1, 2,
								0, 0]);


function scr_get_paint_mask(gx, gy)
{
    var mask = 0;

    if (gy > 0        && grid[# gx, gy-1] != -1) mask |= 1; // haut
    if (gx < grid_w-1 && grid[# gx+1, gy] != -1) mask |= 2; // droite
    if (gy < grid_h-1 && grid[# gx, gy+1] != -1) mask |= 4; // bas
    if (gx > 0        && grid[# gx-1, gy] != -1) mask |= 8; // gauche

    return mask;
}

function scr_redraw_cell(gx, gy)
{
    if (gx < 0 || gy < 0 || gx >= grid_w || gy >= grid_h) exit;
    if (!surface_exists(paint_surface)) exit;

    surface_set_target(paint_surface);

    // 🧽 EFFACER LA CASE (copie d’une surface transparente)
    draw_surface(
        clear_cell_surface,
        gx * tile_size,
        gy * tile_size
    );

    var paint_index = grid[# gx, gy];

    if (paint_index != -1)
    {
        var mask = scr_get_paint_mask(gx, gy);

        draw_sprite(
            spr_encre_tileset,
            mask,
            gx * tile_size,
            gy * tile_size
        );
    }

    surface_reset_target();
}


function scr_paint_at(gx, gy, paint_index)
{
    if (gx < 0 || gy < 0 || gx >= grid_w || gy >= grid_h) exit;

    if (grid[# gx, gy] != paint_index) {

        grid[# gx, gy] = paint_index;

        // cellule centrale
        scr_redraw_cell(gx, gy);

        // voisins (auto-tiling)
        scr_redraw_cell(gx+1, gy);
        scr_redraw_cell(gx-1, gy);
        scr_redraw_cell(gx, gy+1);
        scr_redraw_cell(gx, gy-1);
    }
}
function scr_create_paint_hitboxs(_owner)
{
    var list = [];

    for (var gx = 0; gx < grid_w; gx++)
    {
        for (var gy = 0; gy < grid_h; gy++)
        {
            if (grid[# gx, gy] != -1)
            {
                // position pixel de la case
                var px = gx * tile_size;
                var py = gy * tile_size;

                scr_create_hitboxs_at(list_hitbox_attack, px, py, _owner)
            }
        }
    }
	scr_clear_all_paint()
}



function scr_clear_all_paint()
{
    // vider la grid (logique)
    ds_grid_clear(grid, -1);

    // vider la surface (visuel)
    if (surface_exists(paint_surface))
    {
        surface_set_target(paint_surface);
        draw_clear_alpha(c_black, 0);
        surface_reset_target();
    }
}
