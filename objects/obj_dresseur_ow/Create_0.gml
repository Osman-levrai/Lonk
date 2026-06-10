// obj_dresseur_ow — dresseur ennemi dans l'overworld (défini dans zones.json)
// Approcher + ACCEPTER → lance sa cinématique (si définie) ou directement son combat TB.

ow_id          = "";   // identifiant unique dans la zone (mémoire de victoire)
dresseur_id    = "";   // id dans dresseurs.json (nom, sprite)
combat_id      = "";   // id dans combats.json
cinematique_id = "";   // id dans cinematiques.json (optionnel)

nom = { fr: "", eng: "", jap: "" };
vaincu = false;
cooldown = 0;
portee_interaction = 80;

/// Appelé par obj_zone après avoir posé les variables ci-dessus.
configurer = function() {
    data_init();
    if (is_struct(global.data_dresseurs) && variable_struct_exists(global.data_dresseurs, dresseur_id)) {
        var _d = global.data_dresseurs[$ dresseur_id];
        nom = _d.nom;
        var _spr = data_sprite_from_string(_d.sprite);
        if (_spr != -1) sprite_index = _spr;
        if (variable_struct_exists(_d, "scale")) {
            image_xscale = _d.scale;
            image_yscale = _d.scale;
        }
    }
    vaincu = ow_est_vaincu(ow_id);
    if (vaincu) { image_alpha = 0.5; image_blend = c_gray; }
};
