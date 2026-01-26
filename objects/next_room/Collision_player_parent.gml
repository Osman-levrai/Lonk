if(other.actuel){
	if(!prochaine_room){
		room_goto(prochaine_room)
	}else{
		room_goto_next();
	}
}