event_inherited();
pause_le_jeu = true;
data_init();
combat_libre_reset();

phase = 0;          // 0 = équipe joueur, 1 = équipe ennemi, 2 = options
slot_focus = 0;     // 0 = dresseur, 1-3 = créatures
liste_scroll = 0;
liste_visible = 9;
preview_id = "";

nav_axes = "spatial";
gui_x = display_get_gui_width() / 2;
gui_y = display_get_gui_height() / 2;

/// @description Camp en cours d'édition selon la phase.
camp_edit = function() {
    return (phase == 0) ? "joueur" : "ennemi";
};

/// @description Type de liste (dresseurs ou créatures) selon le slot focus.
liste_type = function() {
    return (slot_focus == 0) ? "dresseur" : "creature";
};

/// @description Accès struct camp joueur/ennemi.
camp_data = function(_camp) {
    return (_camp == "joueur") ? global.combat_libre.joueur : global.combat_libre.ennemi;
};

/// @description Id actuellement assigné au slot focus.
slot_id_actuel = function() {
    var _cd = camp_data(camp_edit());
    if (slot_focus == 0) return _cd.dresseur;
    return _cd.equipe[slot_focus - 1];
};

/// @description Assigne un id au slot focus.
assigner_slot = function(_id) {
    var _camp = camp_edit();
    if (_camp == "joueur") {
        if (slot_focus == 0) global.combat_libre.joueur.dresseur = _id;
        else global.combat_libre.joueur.equipe[slot_focus - 1] = _id;
    } else {
        if (slot_focus == 0) global.combat_libre.ennemi.dresseur = _id;
        else global.combat_libre.ennemi.equipe[slot_focus - 1] = _id;
    }
    preview_id = _id;
};

vider_slot = function() {
    assigner_slot("");
};

/// @description Détruit les boutons sans désactiver le menu.
clear_boutons = function() {
    for (var i = 0; i < array_length(boutons); i++) {
        if (instance_exists(boutons[i])) instance_destroy(boutons[i]);
    }
    boutons = [];
};

/// @description Détruit et recrée les boutons selon phase / slot.
rebuild_boutons = function() {
    clear_boutons();

    if (phase < 2) {
        var _labels = [
            { fr: "★ Dresseur", eng: "★ Trainer", jap: "★ トレーナー" },
            { fr: "Créature 1", eng: "Creature 1", jap: "生物 1" },
            { fr: "Créature 2", eng: "Creature 2", jap: "生物 2" },
            { fr: "Créature 3", eng: "Creature 3", jap: "生物 3" }
        ];
        for (var _si = 0; _si < 4; _si++) {
            var _type = (_si == 0) ? "dresseur" : "creature";
            var _sid = (_si == 0)
                ? camp_data(camp_edit()).dresseur
                : camp_data(camp_edit()).equipe[_si - 1];
            var _nom = combat_libre_nom(_type, _sid);
            var b_slot = instance_create_layer(0, 0, "Instances", bouton_parent);
            b_slot.sprite_index    = spr_rpg_proto_menu;
            b_slot.sprite_initial  = spr_rpg_proto_menu;
            b_slot.sprite_hover    = spr_rpg_proto_menu_hover;
            b_slot.sprite_selected = spr_rpg_proto_menu_clicked;
            b_slot.texte = {
                fr:  _labels[_si].fr + " : " + _nom,
                eng: _labels[_si].eng + ": " + _nom,
                jap: _labels[_si].jap + " : " + _nom
            };
            b_slot.x_offset = -220;
            b_slot.y_offset = -200 + _si * 52;
            b_slot.is_slot = true;
            b_slot.slot_idx = _si;
            array_push(boutons, b_slot);
        }

        var _ids = combat_libre_liste_ids(liste_type());
        var _start = liste_scroll;
        var _end = min(_start + liste_visible, array_length(_ids));
        for (var _pi = _start; _pi < _end; _pi++) {
            var _pid = _ids[_pi];
            var _ptype = liste_type();
            var _pnom = combat_libre_nom(_ptype, _pid);
            var _ptype_txt = (_ptype == "creature") ? combat_libre_type_aff(_pid) : "";
            var b_pick = instance_create_layer(0, 0, "Instances", bouton_parent);
            b_pick.sprite_index    = spr_rpg_proto_menu;
            b_pick.sprite_initial  = spr_rpg_proto_menu;
            b_pick.sprite_hover    = spr_rpg_proto_menu_hover;
            b_pick.sprite_selected = spr_rpg_proto_menu_clicked;
            b_pick.texte = {
                fr:  _pnom + (_ptype_txt != "" ? "  [" + _ptype_txt + "]" : ""),
                eng: _pnom + (_ptype_txt != "" ? "  [" + _ptype_txt + "]" : ""),
                jap: _pnom
            };
            b_pick.x_offset = 200;
            b_pick.y_offset = -220 + (_pi - _start) * 44;
            b_pick.is_pick = true;
            b_pick.pick_id = _pid;
            array_push(boutons, b_pick);
        }

        var b_vider = instance_create_layer(0, 0, "Instances", bouton_parent);
        b_vider.sprite_index    = spr_rpg_proto_menu;
        b_vider.sprite_initial  = spr_rpg_proto_menu;
        b_vider.sprite_hover    = spr_rpg_proto_menu_hover;
        b_vider.sprite_selected = spr_rpg_proto_menu_clicked;
        b_vider.texte = { fr: "Vider le slot", eng: "Clear slot", jap: "クリア" };
        b_vider.x_offset = 200;
        b_vider.y_offset = -220 + liste_visible * 44 + 8;
        b_vider.is_clear = true;
        array_push(boutons, b_vider);
    } else {
        var _modes = ["p1_ia", "ia_p1", "p1_p2"];
        for (var _mi = 0; _mi < array_length(_modes); _mi++) {
            var _ml = combat_libre_libelle_mode(_modes[_mi]);
            var _sel = (global.combat_libre.mode == _modes[_mi]) ? " ◀" : "";
            var b_mode = instance_create_layer(0, 0, "Instances", bouton_parent);
            b_mode.sprite_index    = spr_rpg_proto_menu;
            b_mode.sprite_initial  = spr_rpg_proto_menu;
            b_mode.sprite_hover    = spr_rpg_proto_menu_hover;
            b_mode.sprite_selected = spr_rpg_proto_menu_clicked;
            b_mode.texte = {
                fr:  variable_struct_get(_ml, "fr") + _sel,
                eng: variable_struct_get(_ml, "eng") + _sel,
                jap: variable_struct_get(_ml, "jap") + _sel
            };
            b_mode.x_offset = -40;
            b_mode.y_offset = -120 + _mi * 52;
            b_mode.is_mode = true;
            b_mode.mode_id = _modes[_mi];
            array_push(boutons, b_mode);
        }

        if (global.combat_libre.mode != "p1_p2") {
            var _camps = ["joueur", "ennemi"];
            for (var _ci = 0; _ci < 2; _ci++) {
                var _cl = combat_libre_libelle_camp(_camps[_ci]);
                var _csel = (global.combat_libre.camp_humain == _camps[_ci]) ? " ◀" : "";
                var b_camp = instance_create_layer(0, 0, "Instances", bouton_parent);
                b_camp.sprite_index    = spr_rpg_proto_menu;
                b_camp.sprite_initial  = spr_rpg_proto_menu;
                b_camp.sprite_hover    = spr_rpg_proto_menu_hover;
                b_camp.sprite_selected = spr_rpg_proto_menu_clicked;
                b_camp.texte = {
                    fr:  "Vous : " + variable_struct_get(_cl, "fr") + _csel,
                    eng: "You: " + variable_struct_get(_cl, "eng") + _csel,
                    jap: variable_struct_get(_cl, "jap") + _csel
                };
                b_camp.x_offset = 220;
                b_camp.y_offset = -80 + _ci * 52;
                b_camp.is_camp = true;
                b_camp.camp_id = _camps[_ci];
                array_push(boutons, b_camp);
            }

            var _ias = ["aleatoire", "agressive", "defensive"];
            for (var _ii = 0; _ii < array_length(_ias); _ii++) {
                var _il = combat_libre_libelle_ia(_ias[_ii]);
                var _isel = (global.combat_libre.ia_type == _ias[_ii]) ? " ◀" : "";
                var b_ia = instance_create_layer(0, 0, "Instances", bouton_parent);
                b_ia.sprite_index    = spr_rpg_proto_menu;
                b_ia.sprite_initial  = spr_rpg_proto_menu;
                b_ia.sprite_hover    = spr_rpg_proto_menu_hover;
                b_ia.sprite_selected = spr_rpg_proto_menu_clicked;
                b_ia.texte = {
                    fr:  variable_struct_get(_il, "fr") + _isel,
                    eng: variable_struct_get(_il, "eng") + _isel,
                    jap: variable_struct_get(_il, "jap") + _isel
                };
                b_ia.x_offset = -40;
                b_ia.y_offset = 80 + _ii * 52;
                b_ia.is_ia = true;
                b_ia.ia_id = _ias[_ii];
                array_push(boutons, b_ia);
            }
        }
    }

    var b_retour = instance_create_layer(0, 0, "Instances", bouton_parent);
    b_retour.sprite_index    = spr_rpg_proto_menu;
    b_retour.sprite_initial  = spr_rpg_proto_menu;
    b_retour.sprite_hover    = spr_rpg_proto_menu_hover;
    b_retour.sprite_selected = spr_rpg_proto_menu_clicked;
    b_retour.texte = { fr: "< Retour", eng: "< Back", jap: "もどる" };
    b_retour.x_offset = -160;
    b_retour.y_offset = 220;
    b_retour.is_back = true;
    array_push(boutons, b_retour);

    var _next_txt = (phase < 2)
        ? { fr: "Suivant >", eng: "Next >", jap: "次へ >" }
        : { fr: "▶ Lancer le combat", eng: "▶ Start battle", jap: "▶ 開始" };
    var b_next = instance_create_layer(0, 0, "Instances", bouton_parent);
    b_next.sprite_index    = spr_rpg_proto_menu;
    b_next.sprite_initial  = spr_rpg_proto_menu;
    b_next.sprite_hover    = spr_rpg_proto_menu_hover;
    b_next.sprite_selected = spr_rpg_proto_menu_clicked;
    b_next.texte = _next_txt;
    b_next.x_offset = 160;
    b_next.y_offset = 220;
    b_next.is_next = true;
    array_push(boutons, b_next);

    index = 0;
    preview_id = slot_id_actuel();
};

quitter = function() {
    if (parent != noone && instance_exists(parent)) {
        parent.tjrs_visible = true;
        parent.activer();
    }
    instance_destroy();
};

rebuild_boutons();
activer_sous_menu();
