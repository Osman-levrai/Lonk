#macro RALENTISSEMENT 3
#macro RALENTISSEMENT_CHOIX 9

#macro distance_combo_zone 100

#macro obj_collision_parent [obj_colision, obj_box]
#macro obj_collision_box [obj_colision]


enum TYPE {
	ENFER,
	ZODIAQUE,
	CELESTE,
	TENEBRES,
	HEROIQUE,
	CHAOS,
	OCEAN,
	MAUDIT,
	ARCANE,
	SYLVESTRE,
	TELLURIQUE,
	BRASIER,
	NOTHING
}
enum TYPE_MOOV {
	PHYSIQUE,
	SPECIAL,
	NON_OFFENSIF,
	STATS, // alias historique = NON_OFFENSIF
	TERRAIN,
	NOTHING
}
enum COMPORTEMENT_BOT {
	OFFENSIF,
	DEFENSIF,
	NEUTRE,
	NOTHING 
}

enum ETAT_UI {
    HUD,
    CAPACITES,
    DETAIL,
    EQUIPE
}

enum COMBAT_HOOK {
    ON_TURN_START,
    BEFORE_ATTACK,
    ON_DAMAGE_TAKEN,
    ON_SWITCH,
    ON_DEATH,
    ON_DEATH_FRIEND,
    ON_DEATH_FRIEND_AND_PRESENT,
    ON_STAT_QUERY,
    HAS_STATUT,
    IN_TERRAIN,
    ENTER_TERRAIN,
    LEAVE_TERRAIN,
    // Hooks du moteur d'effets (docs/14-effets.md) — toujours ajouter en fin d'enum
    ON_TURN_END,
    AFTER_ATTACK,
    ON_HIT_DEALT,
    ON_KO_DEALT,
    ON_DAMAGE_DEALT,
    ON_BOOST,
    ON_MOVE
}

