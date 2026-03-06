parent = noone;
tir_de_parent = false;
ephemere = true; // Pas visible si on arrête de cliquer

function shoot(){
	obj_paint_controller.scr_burn_paint(x, y, parent.parent, 30)
}