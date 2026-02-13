// XComGameState_MRSJ_SquadToggle.uc
class XComGameState_MRSJ_SquadToggle extends XComGameState_BaseObject;

var int ToggleState; // 0 = disabled, 1 = enabled

static final function SetToggle(int newState, optional XComGameState GameState, optional bool bIsReset) {
	local bool                           bWasCreated;
	local XComGameState_MRSJ_SquadToggle SquadToggle;
	local XComGameState                  NewGameState;

	// Skip if toggle already set. Skip reset if it exists and is persisting.
	bWasCreated = GetOrCreateToggle(SquadToggle, GameState);
	if (SquadToggle.ToggleState == newState || (bIsReset && !bWasCreated && `Utils.IsSquadTogglePersisting())) return;

	// Set toggle to new state
	NewGameState = (GameState != none) ? GameState : class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("Adding WOTC_ManualReveal Squad Toggle");
	SquadToggle = XComGameState_MRSJ_SquadToggle(NewGameState.ModifyStateObject(class'XComGameState_MRSJ_SquadToggle', SquadToggle.ObjectID));
	SquadToggle.ToggleState = newState;
	if (GameState == none) `Utils.SubmitOrCleanupGameState(NewGameState);
}

static final function bool GetOrCreateToggle(optional out XComGameState_MRSJ_SquadToggle outSquadToggle, optional XComGameState GameState) {
	if (GameState != none) foreach GameState.IterateByClassType(class'XComGameState_MRSJ_SquadToggle', outSquadToggle) break;
	if (outSquadToggle == none) outSquadToggle = XComGameState_MRSJ_SquadToggle(`XCOMHISTORY.GetSingleGameStateObjectForClass(class'XComGameState_MRSJ_SquadToggle', true));
	if (outSquadToggle == none) {outSquadToggle = CreateToggle(GameState); return true;}
	return false;
}

static final private function XComGameState_MRSJ_SquadToggle CreateToggle(optional XComGameState GameState) {
	local XComGameState                  NewGameState;
	local XComGameState_MRSJ_SquadToggle SquadToggle;

	NewGameState = (GameState != none) ? GameState : class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("Adding WOTC_ManualReveal Squad Toggle");
	SquadToggle = XComGameState_MRSJ_SquadToggle(NewGameState.CreateNewStateObject(class'XComGameState_MRSJ_SquadToggle'));
	SquadToggle.ToggleState = `Utils.GetSquadToggleDefaultStateIndex();
	if (GameState == none) `Utils.SubmitOrCleanupGameState(NewGameState);
	return SquadToggle;
}