function init_memory() {
    if (!variable_global_exists("npc_memory")) {
        global.npc_memory = {};
    }
}

// Vérifie si on a déjà parlé au PNJ (Retourne true/false)
function check_npc_state(_id) {
    init_memory();
    if (_id == "") return false;
    return variable_struct_exists(global.npc_memory, _id);
}

// Sauvegarde l'état du PNJ
function save_npc_state(_id) {
    init_memory();
    if (_id != "") {
        global.npc_memory[$ _id] = true;
    }
}