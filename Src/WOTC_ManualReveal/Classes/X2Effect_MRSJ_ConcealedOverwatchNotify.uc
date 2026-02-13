// X2Effect_MRSJ_ConcealedOverwatchNotify.uc
class X2Effect_MRSJ_ConcealedOverwatchNotify extends X2Effect;

var localized string FlyoverText;

simulated function AddX2ActionsForVisualization(XComGameState VisualizeGameState, out VisualizationActionMetadata ActionMetadata, const name EffectApplyResult) {
	local XComGameState_Unit           ShooterUnit, TargetUnit;
	local XComGameStateContext_Ability AbilityContext;
	local int                          Penalty;
	local X2Action_PlaySoundAndFlyOver SoundAndFlyOver;
    
	if (EffectApplyResult != 'AA_Success') return;

	// Skip if flyover disabled at runtime
	if (!`Utils.IsShowingPenaltyFlyover()) return;
    
	// Get the shooter from the ability context, not from ActionMetadata (which is the target)
	AbilityContext = XComGameStateContext_Ability(VisualizeGameState.GetContext());
	if (AbilityContext == none) return;
    
	ShooterUnit = XComGameState_Unit(ActionMetadata.StateObject_NewState);
	TargetUnit = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(AbilityContext.InputContext.PrimaryTarget.ObjectID));
	if (ShooterUnit == none || TargetUnit == none) return;
    
	// Read penalty from the static penalty effect class
	if (!class'X2Effect_MRSJ_ConcealedOverwatchPenalty'.static.GetPenaltyForShooter(ShooterUnit.ObjectID, TargetUnit.ObjectID, Penalty)) return;
	SoundAndFlyOver = X2Action_PlaySoundAndFlyOver(class'X2Action_PlaySoundAndFlyOver'.static.AddToVisualizationTree(ActionMetadata, VisualizeGameState.GetContext(), false, ActionMetadata.LastActionAdded));
	SoundAndFlyOver.SetSoundAndFlyOverParameters(none, string(Penalty) $ "%" @ FlyoverText, '', eColor_Bad,, 4);
}

defaultproperties
{
	bApplyOnHit  = true
	bApplyOnMiss = true
}