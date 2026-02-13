// MRSJ_UI_ShellListener.uc
class MRSJ_UI_ShellListener extends UIScreenListener config(NullConfig);

var localized string ConflictTitle, ConflictBody, NeverShowAgain;
var config bool bSuppressConflict;

event OnInit(UIScreen Screen) {
	// Ignore all screens except main menu
	if(UIShell(Screen) == None) return; // this captures UIShell and UIFinalShell
	
	Screen.SetTimer(1.0, false, nameof(ShowConflictMessage), self);
}

static final function ShowConflictMessage() {
	local string ConflictString;
	local TDialogueBoxData Dialog;

	ConflictString = `Utils.GetConflictingMods();
	if (ConflictString == "" || default.bSuppressConflict) return;

	Dialog.eType      = eDialog_Normal;
	Dialog.strTitle   = default.ConflictTitle;
	Dialog.strText    = Repl(default.ConflictBody, "{LIST}", ConflictString);
	Dialog.strAccept  = class'UIUtilities_Text'.default.m_strGenericOK;
	Dialog.strCancel  = default.NeverShowAgain;
	Dialog.fnCallback = CloseDialog;

	`PRESBASE.UIRaiseDialog(Dialog);
}

static final function CloseDialog(name eAction) {
	if (eAction == 'eUIAction_Accept') return;
	default.bSuppressConflict = true;
	StaticSaveConfig();
}