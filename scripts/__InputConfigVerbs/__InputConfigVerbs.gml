function __InputConfigVerbs()
{
    enum INPUT_VERB
    {
        //Add your own verbs here!
        UP,
        DOWN,
        LEFT,
        RIGHT,
		UP_RA,
        DOWN_RA,
        LEFT_RA,
        RIGHT_RA,
        ACCEPT,
        CANCEL,
        ACTION,
        SPECIAL,
        PAUSE,
		SELECT,
        MAP,
		DODGE,
		GRAB,
		ATTACK,
		SWITCH,
		RALENTI,
		SHIELD,
		DASH,
		INSTRUCTION,
		CHANGEARME,
    }
    
    enum INPUT_CLUSTER
    {
        //Add your own clusters here!
        //Clusters are used for two-dimensional checkers (InputDirection() etc.)
        NAVIGATION,
    }
    
    InputDefineVerb(INPUT_VERB.UP,      "up",         [vk_up,    "W", "Z"],    [-gp_axislv, gp_padu]);
    InputDefineVerb(INPUT_VERB.DOWN,    "down",       [vk_down,  "S"],    [ gp_axislv, gp_padd]);
    InputDefineVerb(INPUT_VERB.LEFT,    "left",       [vk_left,  "A", "Q"],    [-gp_axislh, gp_padl]);
    InputDefineVerb(INPUT_VERB.RIGHT,   "right",      [vk_right, "D"],    [ gp_axislh, gp_padr]);
	InputDefineVerb(INPUT_VERB.UP_RA,    "up_ra",         [vk_up],    [-gp_axisrv, gp_padu]);
    InputDefineVerb(INPUT_VERB.DOWN_RA,    "down_ra",    [vk_down],    [ gp_axisrv, gp_padd]);
    InputDefineVerb(INPUT_VERB.LEFT_RA,    "left_ra",    [vk_left],    [-gp_axisrh, gp_padl]);
    InputDefineVerb(INPUT_VERB.RIGHT_RA,   "right_ra",   [vk_right],    [ gp_axisrh, gp_padr]);
    InputDefineVerb(INPUT_VERB.ACTION,  "action",      vk_enter,            gp_face3);
    InputDefineVerb(INPUT_VERB.SPECIAL, "special",     "F",            gp_face4);
	InputDefineVerb(INPUT_VERB.ACCEPT,  "accept",      vk_space,            gp_face1);
    InputDefineVerb(INPUT_VERB.CANCEL,  "cancel",      vk_backspace,        gp_face2);
    InputDefineVerb(INPUT_VERB.ACTION,  "action",      vk_enter,            gp_face3);
    InputDefineVerb(INPUT_VERB.PAUSE,   "pause",       vk_escape,           gp_start);
	InputDefineVerb(INPUT_VERB.SELECT,  "select",      vk_enter,           gp_select);
	InputDefineVerb(INPUT_VERB.DODGE,   "dodge",       vk_alt,              gp_padl);
	InputDefineVerb(INPUT_VERB.GRAB,    "grab",        "E",                 gp_shoulderrb);
	InputDefineVerb(INPUT_VERB.ATTACK,  "attack",     [mb_left, vk_space],  gp_face1);
	InputDefineVerb(INPUT_VERB.SWITCH,  "switch",      vk_tab,              gp_face2);
	InputDefineVerb(INPUT_VERB.RALENTI, "ralenti",   [mb_right, "C"],     gp_face3);
	InputDefineVerb(INPUT_VERB.SHIELD,  "shield",      "R",                gp_shoulderlb);
	InputDefineVerb(INPUT_VERB.DASH,    "dash",         vk_shift,           gp_shoulderr);
	InputDefineVerb(INPUT_VERB.INSTRUCTION,"instruction","X",           gp_shoulderl);
	InputDefineVerb(INPUT_VERB.CHANGEARME,"changeArme",  "G",           gp_padd);
    
    if (INPUT_ON_SWITCH)
    {
        //Flip A/B over on Switch
        InputDefineVerb(INPUT_VERB.ACCEPT, "accept", undefined, gp_face2); // !!
        InputDefineVerb(INPUT_VERB.CANCEL, "cancel", undefined, gp_face1); // !!
    }
    else
    {
        InputDefineVerb(INPUT_VERB.ACCEPT, "accept", vk_space,     gp_face1);
        InputDefineVerb(INPUT_VERB.CANCEL, "cancel", vk_backspace, gp_face2);
    }
    
    if (INPUT_ON_PS5)
    {
        //`gp_select` is inaccessible on PS5
        InputDefineVerb(INPUT_VERB.MAP, "map", vk_backspace, gp_touchpadbutton);
    }
    else
    {
        InputDefineVerb(INPUT_VERB.MAP, "map", vk_backspace, gp_select);
    }
    
    
    //Define a cluster of verbs for moving around
    InputDefineCluster(INPUT_CLUSTER.NAVIGATION, INPUT_VERB.UP, INPUT_VERB.RIGHT, INPUT_VERB.DOWN, INPUT_VERB.LEFT);
}
