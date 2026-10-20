// ================================================
// scr_draw_terrain(_surlignage) — couche combat (zoomée)
// Le fond HUD est dessiné avant par obj_combat (combat_hud_fond_terrain).
// ================================================
function scr_draw_terrain(_surlignage) {
    var gw = display_get_gui_width();
    var gh = display_get_gui_height();

    combat_hud_draw_terrain_zones();
    combat_terrain_draw();

    var _ctrl = instance_find(obj_turnBasedController, 0);
    var _atk_acteur = combat_draw_attaque_acteur(_ctrl);

    var acteurs = get_tous_acteurs();
    for (var i = 0; i < array_length(acteurs); i++) {
        var info = acteurs[i];
        if (info.acteur == noone || !instance_exists(info.acteur)) continue;
        if (info.acteur == _atk_acteur) continue;
        combat_draw_acteur_terrain(info, _surlignage, gw, gh, _ctrl);
    }

    combat_vfx_draw_bg();

    if (_atk_acteur != noone) {
        for (var j = 0; j < array_length(acteurs); j++) {
            var info_atk = acteurs[j];
            if (info_atk.acteur != _atk_acteur) continue;
            combat_draw_acteur_terrain(info_atk, _surlignage, gw, gh, _ctrl);
        }
    }

    combat_cam_draw_vignette();
}

/// @description Acteur en cours d'animation d'attaque (pour ordre de dessin).
function combat_draw_attaque_acteur(_ctrl) {
    if (!instance_exists(_ctrl) || _ctrl.current_action == noone) return noone;
    if (!variable_struct_exists(_ctrl.current_action, "type_action")) return noone;
    if (_ctrl.current_action.type_action != "capacite") return noone;
    if (!instance_exists(_ctrl.current_action.acteur)) return noone;
    var _et = _ctrl.etat_combat;
    if (_et != "ANIM_DASH" && _et != "ANIM_ATTACK" && _et != "ANIM_HIT" && _et != "ANIM_RETURN") return noone;
    return _ctrl.current_action.acteur;
}

/// @description Dessine un acteur sur le terrain combat (GUI + caméra).
function combat_draw_acteur_terrain(_info, _surlignage, _gw, _gh, _ctrl) {
    var acteur = _info.acteur;
    if (acteur == noone || !instance_exists(acteur)) return;

    var _draw_spr = acteur.sprite_index;
    var _draw_sub = acteur.image_index;

    var spr_ok = sprite_exists(_draw_spr);
    if (!spr_ok && !variable_instance_exists(acteur, "_sprite_warned")) {
        acteur._sprite_warned = true;
        show_debug_message("[DRAW] Sprite invalide (" + string(_draw_spr) + ") pour l'acteur "
            + object_get_name(acteur.object_index)
            + (variable_instance_exists(acteur, "data_id") ? " data_id=" + string(acteur.data_id) : ""));
    }

    var pos = get_pos_terrain_case(_info.case_, _info.slot, _gw, _gh);

    var ox = variable_instance_exists(acteur, "x_offset") ? acteur.x_offset : 0;
    var oy = variable_instance_exists(acteur, "y_offset") ? acteur.y_offset : 0;

    if (variable_instance_exists(acteur, "vfx_shake") && acteur.vfx_shake > 0) {
        ox += random_range(-acteur.vfx_shake, acteur.vfx_shake);
        oy += random_range(-acteur.vfx_shake, acteur.vfx_shake);
        acteur.vfx_shake *= 0.9;
        if (acteur.vfx_shake < 0.5) acteur.vfx_shake = 0;
    }

    pos.x += ox;
    pos.y += oy;
    var _xf = combat_cam_transform_pos(pos.x, pos.y);
    pos.x = _xf.x;
    pos.y = _xf.y;
    var _spr_scale = _xf.scale;
    var _ui_scale = _spr_scale;
    var _rect = undefined;
    if (variable_global_exists("aventure_horizon") && global.aventure_horizon && spr_ok) {
        var _wm = aventure_acteur_monde(acteur, _info.case_, _info.slot);
        _rect = aventure_acteur_ecran_rect(acteur, _wm.x, _wm.y, _wm.scx, _wm.scy);
        pos.x = _rect.cx;
        pos.y = _rect.cy;
        var _hh = max(8, _rect.y2 - _rect.y1);
        _spr_scale = _hh / max(1, sprite_get_height(_draw_spr) * abs(acteur.image_yscale));
        _ui_scale = _spr_scale;
    }

    var couleur_surligna = -1;
    for (var c = 0; c < array_length(_surlignage); c++) {
        if (_surlignage[c].acteur == acteur) {
            couleur_surligna = _surlignage[c].couleur;
            break;
        }
    }

    if (couleur_surligna != -1) {
        var spr_w = spr_ok ? sprite_get_width(_draw_spr)  * abs(acteur.image_xscale) * _spr_scale : 48 * _spr_scale;
        var spr_h = spr_ok ? sprite_get_height(_draw_spr) * abs(acteur.image_yscale) * _spr_scale : 48 * _spr_scale;

        draw_set_color(couleur_surligna);
        draw_set_alpha(0.5);
        draw_ellipse(pos.x - 24 * _ui_scale, pos.y + 20 * _ui_scale, pos.x + 24 * _ui_scale, pos.y + 30 * _ui_scale, false);
        draw_set_alpha(1);

        draw_set_color(couleur_surligna);
        if (is_struct(_rect)) {
            draw_rectangle(_rect.x1 - 3, _rect.y1 - 3, _rect.x2 + 3, _rect.y2 + 3, true);
        } else {
            draw_rectangle(
                pos.x - spr_w / 2 - 3, pos.y - spr_h / 2 - 3,
                pos.x + spr_w / 2 + 3, pos.y + spr_h / 2 + 3,
                true
            );
        }

        var _flottaison = sin(current_time / 150) * 5;
        var _fleche_y = pos.y - (spr_h / 2) - 15 + _flottaison;
        draw_set_color(couleur_surligna);
        draw_triangle(pos.x - 8, _fleche_y - 16, pos.x + 8, _fleche_y - 16, pos.x, _fleche_y, false);
        draw_set_color(c_black);
        draw_triangle(pos.x - 8, _fleche_y - 16, pos.x + 8, _fleche_y - 16, pos.x, _fleche_y, true);
    }

    if (spr_ok && !aventure_combat_sur_place()) {
        var _flip = sign(acteur.image_xscale == 0 ? 1 : acteur.image_xscale);
        var _evo = progression_evo_echelle(acteur);
        var _xs = _flip * abs(acteur.image_xscale) * _spr_scale * _evo;
        var _ys = abs(acteur.image_yscale) * _spr_scale * _evo;
        draw_sprite_ext(_draw_spr, _draw_sub, pos.x, pos.y, _xs, _ys, acteur.image_angle, c_white, acteur.image_alpha);
        progression_evo_dessiner(acteur, pos.x, pos.y);
    }

    var demi_h = spr_ok ? sprite_get_height(_draw_spr) * abs(acteur.image_yscale) * _spr_scale / 2 : 16;
    var _bar_y = pos.y + demi_h + 6;
    combat_hud_barre_hp(pos.x, _bar_y, acteur.hp, acteur.hp_max, 84 * _ui_scale);
    draw_set_halign(fa_center);
    draw_set_color(couleur_surligna != -1 ? couleur_surligna : c_white);
    var _nom_barre = acteur.name[$ global.langue];
    if (variable_instance_exists(acteur, "niveau")) _nom_barre += "  Nv." + string(acteur.niveau);
    draw_text(pos.x, _bar_y + 12, _nom_barre);
    draw_set_color(make_color_rgb(170, 170, 190));
    draw_text(pos.x, _bar_y + 26, string(acteur.hp) + " / " + string(acteur.hp_max));

    if (instance_exists(acteur.talent) && acteur.talent.talent_id != "" && acteur.talent.talent_id != "none") {
        var _tn = is_struct(acteur.talent.nom) ? (acteur.talent.nom[$ global.langue] ?? "") : "";
        if (_tn != "") {
            draw_set_color(make_color_rgb(140, 180, 255));
            draw_text(pos.x, _bar_y + 38, "⚡ " + _tn);
        }
    }

    var _y_statuts = _bar_y + 52;
    if (combat_pa_affiche_pour(acteur)) {
        combat_pa_draw_jauge(acteur, pos.x, _bar_y + 52);
        _y_statuts += 20;
    }
    combat_statuts_draw_sous_acteur(acteur, pos.x, _y_statuts);
    combat_read_draw_feedback(acteur, pos.x, pos.y - demi_h);

    if (variable_instance_exists(acteur, "vfx_damage_timer") && acteur.vfx_damage_timer > 0) {
        var _alpha = clamp(acteur.vfx_damage_timer / 40, 0, 1);
        var _doy = -(40 - acteur.vfx_damage_timer);
        draw_set_alpha(_alpha);
        draw_set_color(c_red);
        draw_text(pos.x, pos.y - 60 + _doy, "-" + string(acteur.vfx_damage_pop));
        draw_set_alpha(1);
        acteur.vfx_damage_timer--;
    }

    if (variable_instance_exists(acteur, "combat_statut_popup_timer") && acteur.combat_statut_popup_timer > 0) {
        var _sa = clamp(acteur.combat_statut_popup_timer / 90, 0, 1);
        var _soy = -(90 - acteur.combat_statut_popup_timer);
        draw_set_alpha(_sa);
        draw_set_color(make_color_rgb(255, 200, 120));
        draw_text(pos.x, pos.y - 80 + _soy, acteur.combat_statut_popup);
        draw_set_alpha(1);
        acteur.combat_statut_popup_timer--;
    }

    if (variable_instance_exists(acteur, "combat_tour_skip_vis") && acteur.combat_tour_skip_vis > 0) {
        draw_set_halign(fa_center);
        draw_set_color(make_color_rgb(255, 90, 90));
        draw_text(pos.x, pos.y - 95, "✕ Tour annulé");
        draw_set_halign(fa_left);
        acteur.combat_tour_skip_vis--;
    }

    if (combat_statut_stacks(acteur, "taunt") > 0) {
        draw_set_halign(fa_center);
        draw_set_color(make_color_rgb(255, 220, 60));
        draw_text(pos.x, pos.y - 108, "★ PROVOCATION ★");
        draw_set_halign(fa_left);
    }

    draw_set_halign(fa_left);
    draw_set_color(c_white);
}
