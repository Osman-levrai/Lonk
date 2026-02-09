if(!visible){exit;}
if(InputPressed(INPUT_VERB.PAUSE)){
	parent.activer();
    parent.tjrs_visible = false;
    actif = false;
    visible = false; 
}
// Navigation
if (InputPressed(INPUT_VERB.UP)) {
    selection--;
    if (selection < 0) selection = array_length(verb_list) - 1;
}

if (InputPressed(INPUT_VERB.DOWN)) {
    selection++;
    if (selection >= array_length(verb_list)) selection = 0;
}
var _device = InputPlayerGetDevice();
// Validation
if ((InputPressed(INPUT_VERB.ACCEPT))) {
    
    InputDeviceSetRebinding(_device, true);
}

//Check every frame to see if we've gotten a response from the rebinding system
if (InputDeviceGetRebinding(_device))
{
	verb_being_mapped = verb_list[selection];
	
    var _result = InputDeviceGetRebindingResult(_device);
    if (_result != undefined)
    {
        //Rebind the jump verb once we get a response
        InputBindingSetSafe(InputDeviceIsGamepad(_device), verb_being_mapped, _result);
		

        //Make sure we turn off rebinding once a binding has been found
        InputDeviceSetRebinding(_device, false);
    }

}