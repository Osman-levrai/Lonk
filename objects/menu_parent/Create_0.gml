// ===============================
// Create Event — obj_menu_parent
// ===============================
boutons    = [];
index      = 0;
actif      = true;
initier    = true;
temporaire = false;

pause_le_jeu      = true;
pause_ferme_menu  = true;  // false sur obj_combat : Échap n'éteint pas le menu racine
nav_axes          = "both"; // "vertical" | "horizontal" | "spatial" | "both"
action_validee    = false;

cooldown_timer = 0;
cooldown       = 0;
cooldown_reset = 0;
timer_reset    = 0;
tjrs_visible   = false;
roomSpeedDefault = room_speed;

parent = noone;

// Position GUI — indépendant de la caméra
gui_x = 0;
gui_y = 0;

mouse_last_x = device_mouse_x_to_gui(0);
mouse_last_y = device_mouse_y_to_gui(0);
navigation_souris = false;
entree_bloquee = 0;
pause_grace = 0;
input_attente_relachement = false;
mouse_attente_relachement = false;

// ---------------------------------------------------------------
// FONCTIONS
// ---------------------------------------------------------------

// Résout le texte d'un bouton :
// - struct multilingue { fr, eng, jap } → lit global.langue
// - string directe → retourne telle quelle
// - vide ou absent   → retourne ""
function resoudre_texte(b) {
    if (!variable_instance_exists(b, "texte")) return "";
    if (is_struct(b.texte)) {
        return variable_struct_get(b.texte, global.langue) ?? "(?)";
    }
    return b.texte;
}

function desactiver_boutons() {
    actif      = false;
    visible    = false;
    timer_reset = 20;
    reset_boutons_sprites();
    if (parent != noone && variable_instance_exists(parent, "menu_enfant_actif")) depth = 0;
}

function activer_boutons() {
    timer_reset = 0;
    index = 0;
    initier = true;
    navigation_souris = false;
    action_validee = false;
    mouse_last_x = device_mouse_x_to_gui(0);
    mouse_last_y = device_mouse_y_to_gui(0);
    reset_boutons_sprites();
}

/// @description Remet tous les boutons en sprite normal (évite hover fantôme entre menus).
function reset_boutons_sprites() {
    for (var i = 0; i < array_length(boutons); i++) {
        var b = boutons[i];
        if (!instance_exists(b)) continue;
        if (variable_instance_exists(b, "sprite_initial") && sprite_exists(b.sprite_initial)) {
            b.sprite_index = b.sprite_initial;
        }
    }
}

function activer() {
    actif = true;
    visible = true;
    image_alpha = 1;
    timer_reset = 0;
    if (pause_le_jeu) global.game_paused = true;
    action_validee = false;
    index = (array_length(boutons) > 0) ? 0 : -1;
    initier = true;
    navigation_souris = false;
    entree_bloquee = 0;
    pause_grace = 5;
    input_attente_relachement = InputCheck(INPUT_VERB.ACCEPT) || InputCheck(INPUT_VERB.PAUSE);
    mouse_attente_relachement = device_mouse_check_button(0, mb_left);
    if (mouse_attente_relachement) input_attente_relachement = true;
    mouse_last_x = device_mouse_x_to_gui(0);
    mouse_last_y = device_mouse_y_to_gui(0);
    reset_boutons_sprites();
}

/// @description Ouvre un sous-menu : masque le parent, passe au premier plan GUI.
function activer_sous_menu() {
    if (parent != noone && instance_exists(parent)) {
        if (variable_instance_exists(parent, "reset_boutons_sprites")) {
            parent.reset_boutons_sprites();
        }
        if (variable_instance_exists(parent, "cacher_menu_principal")) {
            parent.cacher_menu_principal();
        } else if (variable_instance_exists(parent, "actif")) {
            parent.actif = false;
        }
    }
    actif = true;
    visible = true;
    image_alpha = 1;
    if (parent != noone && variable_instance_exists(parent, "menu_enfant_actif")) {
        depth = -10000;
    }
    timer_reset = 0;
    if (pause_le_jeu) global.game_paused = true;
    action_validee = false;
    index = (array_length(boutons) > 0) ? 0 : -1;
    initier = true;
    navigation_souris = false;
    entree_bloquee = 8;
    pause_grace = 0;
    input_attente_relachement = InputCheck(INPUT_VERB.ACCEPT);
    mouse_attente_relachement = device_mouse_check_button(0, mb_left);
    if (mouse_attente_relachement) input_attente_relachement = true;
    mouse_last_x = device_mouse_x_to_gui(0);
    mouse_last_y = device_mouse_y_to_gui(0);
}

function desactiver_boutons_clean() {
    // Détruit les instances boutons ET vide le tableau
    // Utile pour les menus dynamiques (ex: liste capacités)
    for (var i = 0; i < array_length(boutons); i++) {
        instance_destroy(boutons[i]);
    }
    boutons     = [];
    index       = 0;
    actif       = false;
    visible     = false;
    timer_reset = 20;
}

function set_gui_position(_x, _y) {
    gui_x = _x;
    gui_y = _y;
}

function bouton_pos_gui(_i) {
    return {
        x: gui_x + boutons[_i].x_offset,
        y: gui_y + boutons[_i].y_offset
    };
}

/// @description Cherche le bouton le plus proche dans une direction (navigation spatiale).
function nav_bouton_plus_proche(_dx, _dy) {
    var taille = array_length(boutons);
    if (taille == 0) return -1;

    if (index == -1) {
        var best_i = 0;
        var best_score = (_dy >= 0 && _dx >= 0) ? -infinity : infinity;
        for (var i = 0; i < taille; i++) {
            var p = bouton_pos_gui(i);
            var score_ = p.x * _dx + p.y * _dy;
            if (_dy > 0 || _dx > 0) {
                if (score_ > best_score) { best_score = score_; best_i = i; }
            } else {
                if (score_ < best_score) { best_score = score_; best_i = i; }
            }
        }
        return best_i;
    }

    var cur = bouton_pos_gui(index);
    var best = -1;
    var best_dist = infinity;
    for (var j = 0; j < taille; j++) {
        if (j == index) continue;
        var bp = bouton_pos_gui(j);
        var vx = bp.x - cur.x;
        var vy = bp.y - cur.y;
        if (_dy < 0 && vy >= -6) continue;
        if (_dy > 0 && vy <=  6) continue;
        if (_dx < 0 && vx >= -6) continue;
        if (_dx > 0 && vx <=  6) continue;
        var d = point_distance(cur.x, cur.y, bp.x, bp.y);
        if (d < best_dist) { best_dist = d; best = j; }
    }
    return best;
}

function fermer_sous_menu() {
    if (parent == noone) return;
    if (variable_instance_exists(parent, "menu_enfant_actif")) depth = 0;
    actif   = false;
    visible = false;
    timer_reset = 0;
    parent.activer();
}

/// @description Retour hiérarchique : sous-menu → parent ; racine selon pause_ferme_menu / callback.
function retour_arriere() {
    input_attente_relachement = true;

    if (parent != noone) {
        fermer_sous_menu();
        return;
    }

    if (variable_instance_exists(id, "on_retour_racine") && is_method(on_retour_racine)) {
        if (on_retour_racine()) return;
    }

    if (pause_ferme_menu) quitter();
}

/// @description Boutons du menu — toujours au-dessus des panneaux HUD.
dessiner_boutons_gui = function() {
    if (!actif && !tjrs_visible) return;

    var base_x = gui_x;
    var base_y = gui_y;

    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);

    for (var i = 0; i < array_length(boutons); i++) {
        var b = boutons[i];
        if (!instance_exists(b)) continue;

        var pos_x = base_x + b.x_offset;
        var pos_y = base_y + b.y_offset;

        var texte_resolu = resoudre_texte(b);
        var has_text     = (texte_resolu != "");

        if (variable_instance_exists(b, "font")) draw_set_font(b.font);
        else draw_set_font(-1);

        var w_target = 0;
        var h_target = 0;

        if (b.largeur_fixe != -1) {
            w_target = b.largeur_fixe;
        } else if (has_text) {
            w_target = string_width_ext(texte_resolu, b.sep_texte, b.largeur_max_texte) + (b.padding_x * 2);
        } else {
            w_target = sprite_get_width(b.sprite_index);
        }

        if (b.hauteur_fixe != -1) {
            h_target = b.hauteur_fixe;
        } else if (has_text) {
            h_target = string_height_ext(texte_resolu, b.sep_texte, b.largeur_max_texte) + (b.padding_y * 2);
        } else {
            h_target = sprite_get_height(b.sprite_index);
        }

        var spr_w   = sprite_get_width(b.sprite_index);
        var spr_h   = sprite_get_height(b.sprite_index);
        var scale_x = (spr_w > 0) ? (w_target / spr_w) : 1;
        var scale_y = (spr_h > 0) ? (h_target / spr_h) : 1;

        if (index == i) {
            scale_x *= 1.06;
            scale_y *= 1.06;
        }

        var _half_w = (spr_w * scale_x) / 2;
        var _half_h = (spr_h * scale_y) / 2;

        draw_set_alpha(0.45);
        draw_set_color(c_black);
        draw_rectangle(pos_x - _half_w + 3, pos_y - _half_h + 4, pos_x + _half_w + 3, pos_y + _half_h + 4, false);
        draw_set_alpha(1);

        if (index == i) {
            draw_set_alpha(0.35);
            draw_set_color(make_color_rgb(255, 215, 80));
            draw_rectangle(pos_x - _half_w - 5, pos_y - _half_h - 5, pos_x + _half_w + 5, pos_y + _half_h + 5, false);
            draw_set_alpha(1);
        }

        draw_sprite_ext(b.sprite_index, b.image_index, pos_x, pos_y, scale_x, scale_y, 0, c_white, 1);

        if (has_text) {
            var _col = variable_instance_exists(b, "text_color") ? b.text_color : c_white;
            draw_text_ext_color(
                pos_x, pos_y,
                texte_resolu,
                b.sep_texte, b.largeur_max_texte,
                _col, _col, _col, _col, 1
            );
        }
    }

    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(c_white);
    draw_set_alpha(1);
};

function quitter() {
    if (parent != noone) {
        if (variable_instance_exists(parent, "menu_enfant_actif")) depth = 0;
        parent.activer();
        parent.tjrs_visible = false;
        actif   = false;
        visible = false;
        desactiver_boutons();
    } else {
        if (pause_le_jeu) global.game_paused = false;
        desactiver_boutons();
    }
    exit;
}