// Inherit the parent event
event_inherited();


// --- 1. STATS SPECIFIQUES ---
hp = 200; // Très résistant
max_hp = 200;
shield.ennemie = id;

point_defense = 100;
shield.infini = true;
// Variable pour détecter les dégâts
hp_precedent = hp;

logic_tactique = function() {
    return "DEFENSE"
}
