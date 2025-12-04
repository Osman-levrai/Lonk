function scr_point_ennemie_lv1(){

    var dist = point_distance(x, y, obj_enfant_irreel.x, obj_enfant_irreel.y);
    var _speed = point_distance(0,0,obj_enfant_irreel.hspeed,obj_enfant_irreel.vspeed);

    // Scores basés sur TES variables
    var score_attack     = point_attack;
    var score_defense    = point_defense;
    var score_dodge      = point_dodge;
    var score_nothing    = point_nothing;
    var score_dash_back  = point_dash_back;
    var score_dash_in    = point_dash_in;


    /// ---------------------------------------
    /// 1 — Distance
    /// ---------------------------------------
    
    // S'il est confortable (spacing)
    if (dist > spacing) {
        score_dash_in += 2;
        score_nothing += 1;
    }

    // Trop proche → panique / dodge / defense
    if (dist < spacing) {
        score_defense += 2;
        score_dodge += 2;
        score_dash_back += 1;
    }

    // Très proche → attaque ou shield
    if (dist < spacing * 0.7) {
        score_attack += 2;
        score_defense += 1;
    }


    /// ---------------------------------------
    /// 2 — Activité / Mouvement
    /// ---------------------------------------
    if (_speed > 3) {
        score_dodge += 2;
        score_dash_in += 1;
    }

    if (_speed < 1) {
        score_defense += 1;
        score_nothing += 1;
    }


    /// ---------------------------------------
    /// 3 — Historique (modéré)
    /// ---------------------------------------
	var len = array_length(obj_enfant_irreel.historique_option);
	
    var h1 = (len >= 1) ? obj_enfant_irreel.historique_option[len-1] : "NONE";
	var h2 = (len >= 2) ? obj_enfant_irreel.historique_option[len-2] : "NONE";
	var h3 = (len >= 3) ? obj_enfant_irreel.historique_option[len-3] : "NONE";

    switch(h1) {
	    case "ATTACK":    score_attack    += 1; break;
	    case "SHIELD":    score_defense   += 1; break;
	    case "DODGE":     score_dodge     += 1; break;
	    case "NOTHING":   score_nothing   += 1; break;
	    case "DASH_BACK": score_dash_back += 1; break;
	    case "DASH_IN":   score_dash_in   += 1; break;
	}

	switch(h2) {
	    case "ATTACK":    score_attack    += 1; break;
	    case "SHIELD":    score_defense   += 1; break;
	    case "DODGE":     score_dodge     += 1; break;
	    case "NOTHING":   score_nothing   += 1; break;
	    case "DASH_BACK": score_dash_back += 1; break;
	    case "DASH_IN":   score_dash_in   += 1; break;
	}

	switch(h3) {
	    case "ATTACK":    score_attack    += 1; break;
	    case "SHIELD":    score_defense   += 1; break;
	    case "DODGE":     score_dodge     += 1; break;
	    case "NOTHING":   score_nothing   += 1; break;
	    case "DASH_BACK": score_dash_back += 1; break;
	    case "DASH_IN":   score_dash_in   += 1; break;
	}


    /// ---------------------------------------
    /// 4 — Choix final
    /// ---------------------------------------
    var best = score_attack;
    var choice = "ATTACK";

    if (score_defense > best) { best = score_defense; choice = "DEFENSE"; }
    if (score_dodge   > best) { best = score_dodge;   choice = "DODGE"; }
    if (score_nothing > best) { best = score_nothing; choice = "NOTHING"; }
    if (score_dash_back > best) { best = score_dash_back; choice = "DASH_BACK"; }
    if (score_dash_in > best) { best = score_dash_in; choice = "DASH_IN"; }

    return choice;

}