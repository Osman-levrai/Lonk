function scr_point_ennemie_defensive(){

    var dist = point_distance(x, y, obj_enfant_irreel.x, obj_enfant_irreel.y);
    var _speed = point_distance(0,0,obj_enfant_irreel.hspeed,obj_enfant_irreel.vspeed);

    // Scores basés sur TES variables
    var score_attack     = point_attack;
    var score_defense    = point_defense;
    var score_dodge      = point_dodge;
    var score_nothing    = point_nothing;
    var score_dash_back  = point_dash_back;
    var score_dash_in    = point_dash_in;
	var score_fuir    = point_fuir;
	var score_grab    = point_grab;


    /// ---------------------------------------
    /// 1 — Distance
    /// ---------------------------------------
    
    // S'il est confortable (spacing)
    if (dist > spacing) {
        score_nothing += 2;
    }

    // Trop proche → panique / dodge / defense
    if (dist < spacing) {
		score_fuir += 2;
        score_defense += 1;
        
    }

    // Très proche → attaque ou shield
    if (dist < spacing * 0.7) {
        score_dash_back += 2;
		score_dodge += 2;
        score_defense += 2;
		score_attack += 1;
    }


    /// ---------------------------------------
    /// 2 — Activité / Mouvement
    /// ---------------------------------------
    if (_speed > 3) {
        score_defense += 1;
        score_dash_back += 1;
    }

    if (_speed < 1) {
        score_fuir += 1;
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
	    case "ATTACK":    score_defense    += 1;break;
	    case "SHIELD":    score_grab   += 1; break;
	    case "DODGE":     score_attack     += 1; break;
	    case "IDLE":   score_attack   += 1; break;
	    case "DASH_BACK": score_nothing += 1; break;
	    case "DASH_IN":   score_dash_back   += 1; break;
	}

	switch(h2) {
	    case "ATTACK":    score_defense    += 1;break;
	    case "SHIELD":    score_grab   += 1; break;
	    case "DODGE":     score_attack     += 1; break;
	    case "IDLE":   score_attack   += 1; break;
	    case "DASH_BACK": score_nothing += 1; break;
	    case "DASH_IN":   score_dash_back   += 1; break;
	}

	switch(h3) {
	    case "ATTACK":    score_defense    += 1; break;
	    case "SHIELD":    score_grab   += 1; break;
	    case "DODGE":     score_attack     += 3; break;
	    case "IDLE":   score_attack   += 1; break;
	    case "DASH_BACK": score_nothing += 1; break;
	    case "DASH_IN":   score_dash_back   += 1; break;
	}


    /// ---------------------------------------------------
    /// 4 — Rassemblement des options dans une structure
    /// ---------------------------------------------------
    var choices = [
        ["COMBAT_TRIGGERED",    score_attack],
        ["DEFENSE",   score_defense],
        ["DODGE",     score_dodge+5],
        ["NOTHING",   score_nothing],
        ["DASH_BACK", score_dash_back],
        ["DASH_IN",   score_dash_in],
        ["FLEE",      score_fuir],
        ["GRAB",      score_grab]
    ];

    // Tri descendant par score
    array_sort(choices, function(a,b){
        return b[1] - a[1];
    });
	show_debug_message(choices);
    /// ---------------------------------------------------
    /// 5 — Boucle aléatoire en cascade
    /// ---------------------------------------------------
    for (var i = 0; i < array_length(choices)-1; i++){
        
        var score1 = choices[0][1];
        var score2 = choices[i+1][1];
        var diff = score1 - score2;

        // Si égalité → aucun aléatoire → choisir le suivant directement
        if (diff <= 0){
            if (random(1) >= 1/2){
				return choices[i][0];
			} else{
				return choices[i+1][0];
			}
        }

        var proba = 1 / (diff*2);
		show_debug_message(proba);
		show_debug_message(random(1));

        if (random(1) >= proba){
            // On garde ce choix
            return choices[i][0];
        }
        else {
            // On passe au suivant dans la boucle
            continue;
        }
    }

    // Si on arrive au dernier choix
    return choices[array_length(choices)-1][0];

}