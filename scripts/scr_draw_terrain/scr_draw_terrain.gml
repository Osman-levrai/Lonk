// ================================================
// scr_draw_terrain(_surlignage)
// _surlignage : array de { acteur, couleur }
// ================================================
function scr_draw_terrain(_surlignage) {
    var gw = display_get_gui_width();
    var gh = display_get_gui_height();

    // Séparateur camps
    draw_set_color(make_color_rgb(80, 80, 80));
    draw_line(gw * 0.5, 0, gw * 0.5, gh);

    // Labels cases
    var labels = ["G", "C", "D", "G", "C", "D"];
    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_color(make_color_rgb(120, 120, 120));
    for (var c = 0; c <= 5; c++) {
        var lx = get_pos_terrain_case(c, 0, gw, gh).x;
        draw_text(lx, 8, labels[c]);
    }

    var acteurs = get_tous_acteurs();
    for (var i = 0; i < array_length(acteurs); i++) {
        var info   = acteurs[i];
        var acteur = info.acteur;
        if (acteur == noone || !instance_exists(acteur)) continue;

        // Garde-fou : un acteur sans sprite valide ne doit jamais faire planter le rendu
        var spr_ok = sprite_exists(acteur.sprite_index);
        if (!spr_ok && !variable_instance_exists(acteur, "_sprite_warned")) {
            acteur._sprite_warned = true;
            show_debug_message("[DRAW] Sprite invalide (" + string(acteur.sprite_index) + ") pour l'acteur "
                + object_get_name(acteur.object_index)
                + (variable_instance_exists(acteur, "data_id") ? " data_id=" + string(acteur.data_id) : ""));
        }

        var pos = get_pos_terrain_case(info.case_, info.slot, gw, gh);
        
        // Ajout des offsets visuels (si définis sur l'instance)
        var ox = variable_instance_exists(acteur, "x_offset") ? acteur.x_offset : 0;
        var oy = variable_instance_exists(acteur, "y_offset") ? acteur.y_offset : 0;
        
        if (variable_instance_exists(acteur, "vfx_shake") && acteur.vfx_shake > 0) {
            ox += random_range(-acteur.vfx_shake, acteur.vfx_shake);
            oy += random_range(-acteur.vfx_shake, acteur.vfx_shake);
            acteur.vfx_shake *= 0.9; // Amortissement
            if (acteur.vfx_shake < 0.5) acteur.vfx_shake = 0;
        }
        
        pos.x += ox;
        pos.y += oy;

        // Cherche si cet acteur a un surlignage
        var couleur_surligna = -1; // -1 = pas de surlignage
        for (var c = 0; c < array_length(_surlignage); c++) {
            if (_surlignage[c].acteur == acteur) {
                couleur_surligna = _surlignage[c].couleur;
                break;
            }
        }

        // Indicateur sous le sprite et au-dessus
        if (couleur_surligna != -1) {
            var spr_w = spr_ok ? sprite_get_width(acteur.sprite_index)  * abs(acteur.image_xscale) : 48;
            var spr_h = spr_ok ? sprite_get_height(acteur.sprite_index) * abs(acteur.image_yscale) : 48;
            
            // --- CERCLE AU SOL ---
            draw_set_color(couleur_surligna);
            draw_set_alpha(0.5);
            draw_ellipse(
                pos.x - 24, pos.y + 20,
                pos.x + 24, pos.y + 30,
                false
            );
            draw_set_alpha(1);

            // --- CONTOUR DU SPRITE ---
            draw_set_color(couleur_surligna);
            draw_rectangle(
                pos.x - spr_w / 2 - 3,
                pos.y - spr_h / 2 - 3,
                pos.x + spr_w / 2 + 3,
                pos.y + spr_h / 2 + 3,
                true  // outline seulement
            );
            
            // --- NOUVEAU : FLÈCHE FLOTTANTE ---
            // Animation fluide haut/bas
            var _flottaison = sin(current_time / 150) * 5; 
            var _fleche_y = pos.y - (spr_h / 2) - 15 + _flottaison; // Au dessus du sprite
            
            // Flèche principale
            draw_set_color(couleur_surligna);
            draw_triangle(pos.x - 8, _fleche_y - 16, pos.x + 8, _fleche_y - 16, pos.x, _fleche_y, false);
            
            // Contour noir pour bien la détacher du fond
            draw_set_color(c_black);
            draw_triangle(pos.x - 8, _fleche_y - 16, pos.x + 8, _fleche_y - 16, pos.x, _fleche_y, true);
        }

        // Sprite — utilise image_xscale/image_yscale de l'instance pour respecter sa taille
        if (spr_ok) {
            draw_sprite_ext(
                acteur.sprite_index,
                acteur.image_index,
                pos.x, pos.y,
                acteur.image_xscale,
                acteur.image_yscale,
                acteur.image_angle,
                c_white,
                acteur.image_alpha
            );
        } else {
            // Placeholder visible pour repérer l'acteur au sprite manquant
            draw_set_color(c_fuchsia);
            draw_rectangle(pos.x - 16, pos.y - 16, pos.x + 16, pos.y + 16, false);
            draw_set_color(c_white);
        }

        // Nom + HP
        var demi_h = spr_ok ? sprite_get_height(acteur.sprite_index) * acteur.image_yscale / 2 : 16;
        draw_set_halign(fa_center);
        draw_set_color(couleur_surligna != -1 ? couleur_surligna : c_white);
        draw_text(pos.x, pos.y + demi_h + 4,
            acteur.name[$ global.langue]
            + "  " + string(acteur.hp) + "/" + string(acteur.hp_max));

        // --- NOUVEAU : POPUP DE DÉGÂTS ---
        if (variable_instance_exists(acteur, "vfx_damage_timer") && acteur.vfx_damage_timer > 0) {
            var _alpha = clamp(acteur.vfx_damage_timer / 40, 0, 1);
            var _oy = -(40 - acteur.vfx_damage_timer); 
            draw_set_alpha(_alpha);
            draw_set_color(c_red);
            draw_text(pos.x, pos.y - 60 + _oy, "-" + string(acteur.vfx_damage_pop));
            draw_set_alpha(1);
            acteur.vfx_damage_timer--;
        }

        draw_set_halign(fa_left);
        draw_set_color(c_white);
    }
}