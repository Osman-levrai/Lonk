visible = false;
shield_lag =0
shield_duration = 120;
shield_timer = shield_duration;
ennemie = obj_ennemie_TestD1;
margin_x = 0;
margin_y = 0

infini = false;
casser = false;

function activer_shield(){
	if(!casser){
		visible = true;
	}
}
function desactiver_shield(){
	visible = false;

}