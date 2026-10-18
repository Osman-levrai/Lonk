// Le contrôleur est persistant. Hors des rooms tactiques, son menu ne se pose pas.
var _aventure = aventure_room_mode() && (room == aventure_room_cible());
if (_aventure && !instance_exists(obj_aventure)) {
    instance_create_layer(0, 0, aventure_couche(), obj_aventure);
}
if (_aventure || !layer_exists("Instances_1") || !layer_exists("Instances")) {
    interface_fils = noone;
    _maman = instance_find(obj_maman_irreel, 0);
    _enfant = instance_find(obj_enfant_irreel, 0);
    exit;
}

interface_fils = instance_create_layer(0, 0, "Instances_1", obj_menu_tactical);

_maman = instance_find(obj_maman_irreel, 0);

_enfant = instance_find(obj_enfant_irreel, 0);
