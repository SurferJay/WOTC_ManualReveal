// X2Effect_MRSJ_SetSquadToggleState.uc
class X2Effect_MRSJ_SetSquadToggleState extends X2Effect;

var float NewValueToSet; // The value to set (1 for enable, 0 for disable, etc.)

simulated protected function OnEffectAdded(
	const out EffectAppliedData ApplyEffectParameters, XComGameState_BaseObject kNewTargetState, XComGameState NewGameState, XComGameState_Effect NewEffectState
) {
	local XComGameState_Unit UnitState, IterateUnit;
    
	// Set squad toggle
	class'XComGameState_MRSJ_SquadToggle'.static.SetToggle(NewValueToSet, NewGameState);
    
	// Sync all units on the same team to match squad toggle, if feature enabled
	UnitState = XComGameState_Unit(kNewTargetState);
	if (UnitState != none && `Utils.IsSquadToggleSyncingToSquad()) {
		foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_Unit', IterateUnit) {
			if (IterateUnit.ControllingPlayer.ObjectID != UnitState.ControllingPlayer.ObjectID || !IterateUnit.IsAlive()) continue;
            
			IterateUnit = XComGameState_Unit(NewGameState.ModifyStateObject(class'XComGameState_Unit', IterateUnit.ObjectID));
			IterateUnit.SetUnitFloatValue(`UnitToggleTag, NewValueToSet, eCleanup_BeginTactical);
		}
	}
    
	super.OnEffectAdded(ApplyEffectParameters, kNewTargetState, NewGameState, NewEffectState);
}