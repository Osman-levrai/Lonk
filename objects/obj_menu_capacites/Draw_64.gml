aventure_gui_ortho();
if (!obj_combat || !actif) exit;

var gw = display_get_gui_width();
var gh = display_get_gui_height();
var col_label  = 40;
var y_stats    = 130;
var pas        = 28;
var nb_moves   = array_length(creature.move_pool_act);
var y_moves    = y_stats + pas * 7 + 30;

combat_hud_dessiner_scene([]);

combat_hud_panel(12, y_moves - 36, gw / 2 - 8, gh - 16);
combat_hud_titre_section(col_label, y_moves - 24, "Capacités");

if (index >= 0 && index < nb_moves) {
    var move = creature.move_pool_act[index];
    var col_x  = gw / 2 + 12;
    var col_y  = 28;
    var detail_pas = 28;

    combat_hud_panel(col_x - 8, 16, gw - 12, gh - 16, make_color_rgb(100, 120, 180));

    draw_set_font(fnt_base);
    draw_set_color(make_color_rgb(255, 230, 140));
    draw_text(col_x, col_y, variable_struct_get(move.nom, global.langue) ?? "(?)");

    draw_set_color(make_color_rgb(190, 195, 215));
    draw_text_ext(col_x, col_y + 32, variable_struct_get(move.description, global.langue) ?? "", -1, gw / 2 - 48);

    var y_props = col_y + 100;
    combat_hud_titre_section(col_x, y_props - 22, "Propriétés");

    var props = [
        ["Type",      string(move.type)],
        ["Catégorie", string(move.categorie)],
        ["Attaque",   string(move.attaque)],
        ["Précision", string(move.accuracy * 100) + "%"],
        ["PP max",    string(move.pp_max)],
        ["Priorité",  string(move.priorite)],
        ["Critique",  string(move.chance_critique * 100) + "%"],
    ];
    for (var pio = 0; pio < array_length(props); pio++) {
        draw_set_color(make_color_rgb(140, 155, 200));
        draw_text(col_x, y_props + pio * detail_pas, props[pio][0] + " :");
        draw_set_color(c_white);
        draw_text(col_x + 120, y_props + pio * detail_pas, props[pio][1]);
    }

    if (combat_planning_global_active(obj_combat) && instance_exists(creature)) {
        var y_planif = y_props + detail_pas * array_length(props) + 6;
        combat_hud_titre_section(col_x, y_planif, "Ce tour / suivant");
        y_planif += 22;
        var _data = { move: move };
        var _prio = combat_action_priority_from_type_data(creature, "capacite", _data);
        draw_set_color(make_color_rgb(200, 220, 255));
        draw_text(col_x, y_planif, "Exécution : priorité " + combat_planning_ui_format_prio(_prio));
        y_planif += detail_pas;
        if (combat_priorite_report_vitesse_active()) {
            var _nm = combat_planning_ui_next_turn_mult(_prio);
            draw_text(col_x, y_planif, "Prochain cycle planif. : vit × " + string_format(_nm, 1, 2));
            y_planif += detail_pas;
        }
    }

    var y_effets = y_props + detail_pas * array_length(props) + 8;
    if (combat_planning_global_active(obj_combat) && instance_exists(creature)) {
        y_effets += 52;
        if (combat_priorite_report_vitesse_active()) y_effets += detail_pas;
    }
    combat_hud_titre_section(col_x, y_effets, "Effets");
    var y_eff = y_effets + 22;
    draw_set_color(c_white);
    var _has_eff = false;
    if (move.luck_burn      > 0) { draw_text(col_x, y_eff, "Brûlure   : " + string(move.luck_burn      * 100) + "%"); y_eff += detail_pas; _has_eff = true; }
    if (move.luck_toxic     > 0) { draw_text(col_x, y_eff, "Poison    : " + string(move.luck_toxic     * 100) + "%"); y_eff += detail_pas; _has_eff = true; }
    if (move.luck_paralyser > 0) { draw_text(col_x, y_eff, "Paralysie : " + string(move.luck_paralyser * 100) + "%"); y_eff += detail_pas; _has_eff = true; }
    if (move.soins          > 0) { draw_text(col_x, y_eff, "Soins     : " + string(move.soins          * 100) + "%"); y_eff += detail_pas; _has_eff = true; }

    if (combat_move_is_non_offensif(move)) {
        if (variable_instance_exists(move, "effets_stats") && is_array(move.effets_stats)) {
            for (var _esi = 0; _esi < array_length(move.effets_stats); _esi++) {
                var _es = move.effets_stats[_esi];
                var _ch = variable_struct_exists(_es, "chance") ? string(_es.chance * 100) + "%" : "100%";
                var _sgn = (_es.delta >= 0) ? "+" : "";
                draw_text(col_x, y_eff, "Stat " + _es.stat + " " + _sgn + string(_es.delta) + " palier (" + _ch + ")");
                y_eff += detail_pas;
                _has_eff = true;
            }
        }
        if (variable_instance_exists(move, "effets_statuts") && is_array(move.effets_statuts)) {
            for (var _eti = 0; _eti < array_length(move.effets_statuts); _eti++) {
                var _et = move.effets_statuts[_eti];
                var _ch2 = variable_struct_exists(_et, "chance") ? string(_et.chance * 100) + "%" : "100%";
                var _tr = variable_struct_exists(_et, "tours") ? _et.tours : 3;
                var _tl = (_tr < 0) ? "∞" : string(_tr) + " tours";
                draw_text(col_x, y_eff, combat_statut_nom(_et.statut) + " (" + _ch2 + ", " + _tl + ")");
                y_eff += detail_pas;
                _has_eff = true;
            }
        }
    }

    if (!_has_eff) {
        draw_set_color(make_color_rgb(120, 125, 145));
        draw_text(col_x, y_eff, "Aucun");
    }
}

dessiner_boutons_gui();
