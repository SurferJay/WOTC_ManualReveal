// X2Effect_MRSJ_ConcealedOverwatchPenalty.uc
class X2Effect_MRSJ_ConcealedOverwatchPenalty extends X2Effect_Persistent config(NullConfig);
			   
var config array<int> PenalizedShooterIDs; // Part A of shooter/target/penalty hashmap
var config array<int> PenalizedTargetIDs;  // Part B of shooter/target/penalty hashmap
var config array<int> AppliedPenalties;    // Part X of shooter/target/penalty hashmap
var config bool       bNotifiesStarted;    // Indicates that the post-modifier spam notifies have started

function GetToHitModifiers(
	XComGameState_Effect EffectState, XComGameState_Unit Attacker, XComGameState_Unit Target, XComGameState_Ability AbilityState,
	class<X2AbilityToHitCalc> ToHitType, bool bMelee, bool bFlanking, bool bIndirectFire, out array<ShotModifierInfo> ShotModifiers
) {
	local UnitValue                      ConcealedValue, UnitToggle;
	local XComGameStateContext_Ability   AbilityContext;
	local XComGameState_MRSJ_SquadToggle SquadToggle;
	local bool                           bTargetDashing;
	local int                            PathIndex;
	local float                          Penalty;
	local ShotModifierInfo               ShotMod;

	// Bail if penalties are disabled or attacker lacks reserve action points
	if (!`Utils.IsPenaltyEnabled() || Attacker.NumAllReserveActionPoints() <= 0) return;

	// Skip if not concealed (DEPRECATED. Worked when testing with one unit, failed when testing with entire squad in overwatch.)
	//if (!Attacker.IsConcealed()) return;
	
	// Ensure the shooter has a concealed overwatch shot queued (as long as this is set, it's not player-initiated, & our toggles are set, we should be good to go)
	if (!Attacker.GetUnitValue(class'X2Ability_DefaultAbilitySet'.default.ConcealedOverwatchTurn, ConcealedValue) || ConcealedValue.fValue < 1) return;

	// Ignore if shot is player-initiated (ex: queue shot > get AP from Combat Presence > do manual shot) (FYI: Flyovers read from a dummy shot. In those, SourceID != AttackerID)
	AbilityContext = XComGameStateContext_Ability(`XCOMHISTORY.GetGameStateFromHistory().GetContext()); // (This means that we must affect that dummy shot, too!)
	if (AbilityContext != none && AbilityContext.InputContext.SourceObject.ObjectID == Attacker.ObjectID) return; //sourceID == AttackerID only during player-initiated shot. so skip it.
    
	// Ensure a relevant toggle is authorizing this shot
	class'XComGameState_MRSJ_SquadToggle'.static.GetOrCreateToggle(SquadToggle);
	if (SquadToggle.ToggleState == 0 && (!Attacker.GetUnitValue(`UnitToggleTag, UnitToggle) || UnitToggle.fValue == 0)) return;

	// Initialize with difficulty adjustment
	Penalty = `Utils.GetAdjustmentForDifficulty() / 100.0;
	
	// Add walking/dashing penalty, if applicable
	if (`Utils.GetWalkingTargetPenalty() != 0 || `Utils.GetDashingTargetPenalty() != 0) {
		PathIndex = AbilityContext.GetMovePathIndex(Target.ObjectID);
		bTargetDashing = (PathIndex != INDEX_NONE && AbilityContext.InputContext.MovementPaths[PathIndex].CostIncreases.Length != 0);
		Penalty += (bTargetDashing ? `Utils.GetDashingTargetPenalty() : `Utils.GetWalkingTargetPenalty()) / 100.0;
	}
    
	// Apply penalty to shot
	ShotMod.ModType = eHit_Success;
	ShotMod.Value   = Penalty * -100; // convert float to percentage points
	ShotMod.Reason  = "MRSJ Concealed Overwatch";
	ShotModifiers.AddItem(ShotMod);

	// Skip flyover if applicable
	if (!`Utils.IsShowingPenaltyFlyover()) return;
		
	// Note on overwatchshot workflows:
	// WORKFLOW FINDING A: Seen when only one unit goes on overwatch
	// GetToHitModifiers (AbilityContext.InterruptionStatus !=0) > NotifyEffect > DummyShot (AbilityContext.InterruptionStatus == 0)
	// WORKFLOW FINDING B: Seen when squad goes on overwatch (mix of normal and StayConcealed units, if it matters)
	// GetToHitModifiers (variable AbilityContext.InterruptionStatus) > NotifyEffect > DummyShot (variable AbilityContext.InterruptionStatus?)
	// PRELIMINARY CONCLUSION: So, we can't filter for the DummyShot based on InterruptionStatus. (There were other deltas, if we must revisit. See huge log statement.)
	// WORKFLOW FINDING C: The notify effects (patched to the overwatch shots) always fire after the spam.
	// CONCLUSION: We can let the observed values accumulate until the first notify and then, using it as the reset trigger, wipe the cache. Rinse & repeat.

	// Hit modifier spam: Store values
	if (!default.bNotifiesStarted)
		StorePenaltyForVisualization(Attacker.ObjectID, Target.ObjectID, ShotMod.Value);
	// Follow-up dummy shot after notifies: wipe values
	else {
		ClearPenalties();
		default.bNotifiesStarted = false;
	}
	
	//`l//og("[X2Effect_MRSJ_ConcealedOverwatchPenalty]" @ Attacker.GetFullName() @ "=>" @ Target.GetFullName() @ "/ Penalty:" @ ShotMod.Value,,'WOTC_ManualReveal');
}

// In GetToHitModifiers - STORE the penalty per shooter+target
static function StorePenaltyForVisualization(int ShooterObjectID, int TargetObjectID, int Penalty) {
	local int Index;
    
	if (Penalty == 0) return;
    
	// Update existing entry for this shooter+target pair, if one exists
	for (Index = 0; Index < default.PenalizedShooterIDs.Length; Index++)
		if (default.PenalizedShooterIDs[Index] == ShooterObjectID && default.PenalizedTargetIDs[Index] == TargetObjectID) {
			default.AppliedPenalties[Index] = Penalty;
			return;
		}
    
	// Add new entry
	default.PenalizedShooterIDs.AddItem(ShooterObjectID);
	default.PenalizedTargetIDs.AddItem(TargetObjectID);
	default.AppliedPenalties.AddItem(Penalty);
}

// In visualization - GET the penalty for shooter+target
static function bool GetPenaltyForShooter(int ShooterObjectID, int TargetObjectID, out int outPenalty) {
	local int Index;

	// Flag that the notifies have started
	default.bNotifiesStarted = true;
    
	// Find entry for this shooter+target pair
	for (Index = 0; Index < default.PenalizedShooterIDs.Length; Index++)
		if (default.PenalizedShooterIDs[Index] == ShooterObjectID && default.PenalizedTargetIDs[Index] == TargetObjectID && default.AppliedPenalties[Index] != 0) {
			outPenalty = default.AppliedPenalties[Index];
			return true;
		}
    
	return false;
}

static function ClearPenalties() {
	default.PenalizedShooterIDs.Length = 0;
	default.PenalizedTargetIDs.Length = 0;
	default.AppliedPenalties.Length = 0;
}

	/*`l//og("[GetToHitModifiers]"
		@ "Attacker:" @ Attacker.GetFullName()  @ "(" $ Attacker.ObjectID $ ")"
		@ "Target:" @ Target.GetFullName() @ "(" $ Target.ObjectID $ ")"
		@ "Penalty:" @ ShotMod.Value
		@ "AbilityName:" @ AbilityState.GetMyTemplateName()
		@ "HistoryFrame:" @ `XCOMVISUALIZATIONMGR.GetCurrenHistoryFrame() //sometimes differed
		@ "HitResult:" @ AbilityContext.ResultContext.HitResult
		@ "IsResultContextBuilt:" @ (AbilityContext.ResultContext.CalculatedHitChance != 0)
		@ "CalculatedHitChance:" @ AbilityContext.ResultContext.CalculatedHitChance
		@ "AssociatedStateIndex:" @ AbilityContext.AssociatedState.HistoryIndex //sometimes differed
		@ "GameStateIndex:" @ `XCOMHISTORY.GetGameStateFromHistory().HistoryIndex
		@ "EffectStateID:" @ EffectState.ObjectID
		@ "AbilityStateID:" @ AbilityState.ObjectID
		@ "TargetFromContext:" @ AbilityContext.InputContext.PrimaryTarget.ObjectID
		@ "InterruptionStatus:" @ AbilityContext.InterruptionStatus //sometimes differed
		@ "EventChainStartIndex:" @ AbilityContext.EventChainStartIndex //sometimes differed
		@ "bFirstEventInChain:" @ AbilityContext.bFirstEventInChain //sometimes differed
		@ "bMelee:" @ bMelee
		@ "bFlanking:" @ bFlanking
		@ "bIndirectFire:" @ bIndirectFire
		@ "ToHitType:" @ ToHitType
		, , 'WOTC_ManualReveal');*/