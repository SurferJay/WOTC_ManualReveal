// MRSJ_MCM_ScreenListener.uc
class MRSJ_MCM_ScreenListener extends UIScreenListener;

event OnInit (UIScreen Screen)
{
	local MRSJ_MCM_Screen MCMScreen;

	if (ScreenClass == None) {
		if (MCM_API(Screen) != none) {ScreenClass = Screen.Class;}
		else {return;}
	}

	MCMScreen = new class'MRSJ_MCM_Screen';
	MCMScreen.OnInit(Screen);
}

defaultproperties
{
    ScreenClass = none;
}