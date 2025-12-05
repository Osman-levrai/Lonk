visible = false;

shield_duration = 120;
shield_timer = shield_duration;
ennemie = obj_ennemie_TestD1;

casser = false;

function activer_shield(){
	if(!casser){
		visible = true;
	}
}
function desactiver_shield(){
	visible = false;

}