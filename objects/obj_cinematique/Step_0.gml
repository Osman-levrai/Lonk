// obj_cinematique — déroulé des étapes

// Étape combat en cours : on attend d'être revenu dans la room d'origine
if (attendre_combat) {
    if (room == rm_test_tbRPG) exit;
    attendre_combat = false;
}

// Étape en cours ?
switch (etat) {
    case "dialogue":
        if (instance_exists(obj_dialogue_manager) && obj_dialogue_manager.active) exit;
        etat = "";
        etape_index += 1;
        break;

    case "attente":
        timer -= 1;
        if (timer > 0) exit;
        message = "";
        etat = "";
        etape_index += 1;
        break;
}
if (etat != "") exit;

// Fin de la cinématique
if (etape_index >= array_length(etapes)) {
    instance_destroy();
    exit;
}

// Lance l'étape suivante
var _e = etapes[etape_index];
switch (_e.action) {

    case "dialogue":
        dialogue_lancer(_e.id);
        etat = "dialogue";
        break;

    case "combat":
        global.combat_id  = _e.id;
        global.combat_pvp = false;
        global.combat_retour_room = room;
        attendre_combat = true;
        etape_index += 1; // on reprendra à l'étape suivante au retour
        room_goto(rm_test_tbRPG);
        break;

    case "message":
        message = "";
        if (variable_struct_exists(_e, "texte")) {
            message = is_struct(_e.texte) ? (_e.texte[$ global.langue] ?? "") : string(_e.texte);
        }
        timer = variable_struct_exists(_e, "duree") ? _e.duree : 120;
        etat = "attente";
        break;

    case "attendre":
        timer = variable_struct_exists(_e, "duree") ? _e.duree : 60;
        etat = "attente";
        break;

    case "ost":
        var _s = asset_get_index(variable_struct_exists(_e, "son") ? _e.son : "");
        if (_s != -1) audio_play_sound(_s, 1, variable_struct_exists(_e, "boucle") ? _e.boucle : false);
        etape_index += 1;
        break;

    default:
        show_debug_message("[CINE] Action inconnue : " + string(_e.action));
        etape_index += 1;
}
