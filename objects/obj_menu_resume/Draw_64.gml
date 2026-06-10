event_inherited()
// ===============================
// Draw GUI Event — obj_menu_resume
// ===============================
if (!actif) exit;
if (creature_ref == noone) exit;

var c = creature_ref;

draw_set_font(fnt_base);
draw_set_halign(fa_left);
draw_set_valign(fa_top);

// ---------------------------------------------------------------
//  Nom + description (haut gauche)
// ---------------------------------------------------------------
draw_set_color(c_white);
draw_text(40, 40, variable_struct_get(c.name, global.langue) ?? "(?)");
draw_text_ext(40, 70, variable_struct_get(c.description, global.langue) ?? "", -1, display_get_gui_width() / 2 - 60);

// ---------------------------------------------------------------
//  Stats (colonne gauche)
// ---------------------------------------------------------------
var col_label  = 40;
var col_valeur = 180;
var y_stats    = 130;
var pas        = 28;

draw_set_color(make_color_rgb(180, 180, 220));
draw_text(col_label, y_stats,         "Niveau  :");
draw_text(col_label, y_stats + pas,   "HP      :");
draw_text(col_label, y_stats + pas*2, "Attaque :");
draw_text(col_label, y_stats + pas*3, "Défense :");
draw_text(col_label, y_stats + pas*4, "Atk Spé :");
draw_text(col_label, y_stats + pas*5, "Déf Spé :");
draw_text(col_label, y_stats + pas*6, "Vitesse :");

draw_set_color(c_white);
draw_text(col_valeur, y_stats,         string(c.niveau));
draw_text(col_valeur, y_stats + pas,   string(c.hp) + " / " + string(c.hp_max));
draw_text(col_valeur, y_stats + pas*2, string(c.attaque));
draw_text(col_valeur, y_stats + pas*3, string(c.defense));
draw_text(col_valeur, y_stats + pas*4, string(c.attaque_spe));
draw_text(col_valeur, y_stats + pas*5, string(c.defense_spe));
draw_text(col_valeur, y_stats + pas*6, string(c.vitesse));

// ---------------------------------------------------------------
//  Liste des moves (bas gauche) — dessinée manuellement
//  Les boutons obj_menu_parent sont désactivés, on gère tout ici
// ---------------------------------------------------------------
var nb_moves   = array_length(c.move_pool_act);
var y_moves    = y_stats + pas * 7 + 30;
var hauteur_ligne = 44;

draw_set_color(make_color_rgb(180, 180, 220));
draw_text(40, y_moves - 24, "— Moves —");



// ---------------------------------------------------------------
//  Détail du move sélectionné (colonne droite)
//  S'affiche dès qu'un move est survolé (index valide)
// ---------------------------------------------------------------
if (index >= 0 && index < nb_moves) {
    var move = c.move_pool_act[index];

    var col_x  = display_get_gui_width() / 2 + 20;
    var col_y  = 40;
    var detail_pas = 30;

    // Séparateur vertical
    draw_set_color(make_color_rgb(80, 80, 120));
    draw_line(display_get_gui_width() / 2, 30, display_get_gui_width() / 2, display_get_gui_height() - 30);

    // Nom
    draw_set_color(c_white);
    draw_text(col_x, col_y, variable_struct_get(move.nom, global.langue) ?? "(?)");

    // Description
    draw_set_color(make_color_rgb(200, 200, 200));
    draw_text_ext(col_x, col_y + 35, variable_struct_get(move.description, global.langue) ?? "", -1, display_get_gui_width() / 2 - 60);

    // Propriétés
    var y_props = col_y + 110;
    draw_set_color(make_color_rgb(180, 180, 220));
    draw_text(col_x,      y_props,            "Type      :");
    draw_text(col_x,      y_props + detail_pas,   "Catégorie :");
    draw_text(col_x,      y_props + detail_pas*2, "Attaque   :");
    draw_text(col_x,      y_props + detail_pas*3, "Précision :");
    draw_text(col_x,      y_props + detail_pas*4, "PP max    :");
    draw_text(col_x,      y_props + detail_pas*5, "Priorité  :");
    draw_text(col_x,      y_props + detail_pas*6, "Critique  :");

    var col_val = col_x + 140;
    draw_set_color(c_white);
    draw_text(col_val, y_props,            string(move.type));
    draw_text(col_val, y_props + detail_pas,   string(move.categorie));
    draw_text(col_val, y_props + detail_pas*2, string(move.attaque));
    draw_text(col_val, y_props + detail_pas*3, string(move.accuracy * 100) + "%");
    draw_text(col_val, y_props + detail_pas*4, string(move.pp_max));
    draw_text(col_val, y_props + detail_pas*5, string(move.priorite));
    draw_text(col_val, y_props + detail_pas*6, string(move.chance_critique * 100) + "%");

    // Effets éventuels
    var y_effets = y_props + detail_pas * 7 + 10;
    draw_set_color(make_color_rgb(180, 180, 220));
    draw_text(col_x, y_effets, "Effets :");

    draw_set_color(c_white);
    var y_eff = y_effets + detail_pas;
    if (move.luck_burn     > 0) { draw_text(col_x, y_eff, "Brûlure   : " + string(move.luck_burn     * 100) + "%"); y_eff += detail_pas; }
    if (move.luck_toxic    > 0) { draw_text(col_x, y_eff, "Poison    : " + string(move.luck_toxic    * 100) + "%"); y_eff += detail_pas; }
    if (move.luck_paralyser> 0) { draw_text(col_x, y_eff, "Paralysie : " + string(move.luck_paralyser* 100) + "%"); y_eff += detail_pas; }
    if (move.soins         > 0) { draw_text(col_x, y_eff, "Soins     : " + string(move.soins         * 100) + "%"); y_eff += detail_pas; }
    if (y_eff == y_effets + detail_pas) {
        // Aucun effet
        draw_set_color(make_color_rgb(140, 140, 140));
        draw_text(col_x, y_eff, "Aucun");
    }
}