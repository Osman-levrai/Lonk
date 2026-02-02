if(actuel){
	var inst = instance_place(x, y, next_room);
	if (inst != noone) {
	    room_goto(inst.prochaine_room);
	}
}
