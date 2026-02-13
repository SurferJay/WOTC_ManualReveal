// Utils.uc
class Utils extends Object abstract config(ManualReveal);

var config bool bLogsEnabled;

var localized string AndItsSquad, StayConcealed;

// ==============================================================================================================================================================================
// Start AbilityTagExpandHandler_CHProxy Section (Handles <Ability:Tag> expansion in localization entries. My DLCInfo's AbilityTagExpandHandler_CH proxies to this function.)
// ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

static function bool AbilityTagExpandHandler_CHProxy(string Tag, out string OutString, Object ParseObj, Object StrategyParseObj, XComGameState GameState) {
	local XComGameState_Unit   UnitState;
	local XComGameState_Player PlayerState;

	UnitState   = GetSourceUnitFromParseObj(ParseObj, StrategyParseObj, GameState);

	// =========================================================================================================================================================================
	// Static Keys (ex: configKeys, property names)
	// =========================================================================================================================================================================
	switch(Tag) {
		// == Manual Reveal ==================================================================================================================================
		case "MRSJ_RevealDescriptionEnd":
			PlayerState = XComGameState_Player(`XCOMHISTORY.GetGameStateForObjectID(UnitState.ControllingPlayer.ObjectID));
			OutString = (PlayerState == none || !PlayerState.bSquadIsConcealed) ? "" : " " $ default.AndItsSquad; return true;

		// == Unit Overwatch Toggle ==========================================================================================================================
		case "MRSJ_StayConcealedUnit": OutString = IsUnitToggleLimitingToStayConcealed() ? ColorizeText(default.StayConcealed, "yellow") $ " " : ""; return true;
	}

	return false;
}

// Source: Merist's Perk Pack
static private function XComGameState_Unit GetSourceUnitFromParseObj(Object ParseObj, Object StrategyParseObj, XComGameState GameState) {
	local XComGameState_Effect   EffectState;
	local XComGameState_Ability  AbilityState;
	
	// == Strategy context: unit is directly provided ==============================================================
	if (StrategyParseObj != none) return XComGameState_Unit(StrategyParseObj);
 
	// == Tactical context: resolve from effect or ability =========================================================
	AbilityState = XComGameState_Ability(ParseObj);                         // for when ParseObj is an ability (can use it directly)
	if (AbilityState == none) EffectState = XComGameState_Effect(ParseObj); // for when ParseObj is an effect (must grab its source ability)
	if (EffectState  != none) AbilityState = XComGameState_Ability(`XCOMHISTORY.GetGameStateForObjectID(EffectState.ApplyEffectParameters.AbilityStateObjectRef.ObjectID));
	if (AbilityState != none) return XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(AbilityState.OwnerStateObject.ObjectID));
    
	return none;
}

static function string ColorizeText(coerce string str, string colorStr) {
	local int ColorState;
    
	switch(Locs(colorStr)) {
		case ""         : return str; // No color
		case "red"      :
		case "bad"      : ColorState = eUIState_Bad;      break;
		case "yellow"   :
		case "warning"  : ColorState = eUIState_Warning;  break;
		case "orange"   :
		case "warning2" : ColorState = eUIState_Warning2; break;
		case "green"    :
		case "good"     : ColorState = eUIState_Good;     break;
		case "grey"     :
		case "gray"     :
		case "disabled" : ColorState = eUIState_Disabled; break;
		case "cyan"     :
		case "normal"   : ColorState = eUIState_Normal;   break;
		case "cash"     : ColorState = eUIState_Cash;     break;
		case "beige"    :
		case "header"   : ColorState = eUIState_Header;   break;
		case "purple"   :
		case "psionic"  : ColorState = eUIState_Psyonic;  break;
		case "faded"    : ColorState = eUIState_Faded;    break;
		default         : ColorState = eUIState_Normal;   break;
	}
    
	return class'UIUtilities_Text'.static.GetColoredText(str, ColorState);
}

// ==============================================================================================================================================================================
// End AbilityTagExpandHandler_CHProxy Section
// ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

// ==============================================================================================================================================================================
// Conditions Helpers 
// ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

// Determine if a unit is a stay-concealed unit
static function bool IsStayConcealedUnit(XComGameState_Unit UnitState, optional bool bCheckIndividuallyConcealed = true) {
	local XComGameState_Effect EffectState;
	local StateObjectReference EffectRef;
	local X2Effect_Persistent  Effect;
    
	if (bCheckIndividuallyConcealed && !UnitState.IsIndividuallyConcealed()) return false; //maybe performance boost. fn returns erroneous result in OnUnitBeginPlay(!)

	foreach UnitState.AffectedByEffects(EffectRef) {
		EffectState = XComGameState_Effect(`XCOMHISTORY.GetGameStateForObjectID(EffectRef.ObjectID));
		if (EffectState != none) Effect = EffectState.GetX2Effect();
		if (Effect != none && Effect.IsA('X2Effect_StayConcealed')                      ) return true; //catch standard stay-concealed effect
		if (Effect != none && Effect.RetainIndividualConcealment(EffectState, UnitState)) return true; //catch mod-added stay-concealed effects
	}
    
	return false;
}

static function bool IsStayConcealedUnitSimple(XComGameState_Unit UnitState) {
	return IsStayConcealedUnit(UnitState);
}

static function bool IsSquadConcealed(XComGameState_Unit UnitState) {
    local XComGameState_Player PlayerState;
    
    if (UnitState == none) return false;

    PlayerState = XComGameState_Player(`XCOMHISTORY.GetGameStateForObjectID(UnitState.ControllingPlayer.ObjectID));
	return (PlayerState != none && PlayerState.bSquadIsConcealed);
}

static function bool IsUnitConcealed(XComGameState_Unit UnitState) {
    return (UnitState != none && UnitState.IsConcealed());
}

static function bool IsSquadToggleEnabled() {
	local XComGameState_MRSJ_SquadToggle SquadToggle;
    
	class'XComGameState_MRSJ_SquadToggle'.static.GetOrCreateToggle(SquadToggle);
	return (SquadToggle != none && SquadToggle.ToggleState == 1) ? true : false;

}

static function bool ShouldAllowConcealedOverwatch(XComGameState_Unit UnitState) {
	local XComGameState_Player           PlayerState;
	local XComGameState_MRSJ_SquadToggle SquadToggle;
	local UnitValue                      UnitToggle;
    
	if (UnitState != none) PlayerState = XComGameState_Player(`XCOMHISTORY.GetGameStateForObjectID(UnitState.ControllingPlayer.ObjectID));
	if (PlayerState == none) return false;

	// Skip if abilities are currently disabled
	if (!IsSquadToggleAbilitiesEnabled() && !IsUnitToggleAbilitiesEnabled()) return false;
    
	// Get toggles
	class'XComGameState_MRSJ_SquadToggle'.static.GetOrCreateToggle(SquadToggle);
	UnitState.GetUnitValue(`UnitToggleTag, UnitToggle);

	// REMINDER: Only the squad toggle authorizes shooting while the squad is concealed. The only thing that changes is whether the unit-toggle makes the phantom unit stand down.
    
	// SCENARIO A: Unit toggle has final say (allows scouts when squad is aggressive) (both toggles always visible/controllable, listen to both)
	if (IsUnitToggleTrumpingSquadToggle()) {
		if (!IsStayConcealedUnit(UnitState)) return SquadToggle.ToggleState > 0 ? true : false; // Non-Phantom/Shadow/etc unit (only if squad toggle on)
		if (UnitToggle.fValue == 0         ) return                                      false; // Unit standing-down          (scouting mode)
		if (PlayerState.bSquadIsConcealed  ) return SquadToggle.ToggleState > 0 ? true : false; // Unit hot & squad concealed  (only if squad toggle on)
		else                                 return                                 true      ; // Unit hot & squad revealed   (fire at will)
	}
	
	// SCENARIO B: Squad toggle has final say (simpler, but less control) (unit toggle hides/uncontrollable while squad toggle on, ignore accordingly)
	if (PlayerState.bSquadIsConcealed) return (SquadToggle.ToggleState > 0                         ) ? true : false; // Squad concealed (only if squad toggle on)
	else                               return (SquadToggle.ToggleState > 0 || UnitToggle.fValue > 0) ? true : false; // Squad revealed  (if either toggle on)
}

// ==============================================================================================================================================================================
// MCM Helpers 
// ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

static final function EnsureMCMSeededFromAuthorDefaults() {
    local int authorVer, userVer, nextVer;

    authorVer = `GET_MCM_DFLT(VERSION_CFG);
    userVer   = `GET_SCR_DFLT(VERSION_CFG);
	
    // Skip entirely when up to date and logging is off
    if (!IsLoggingEnabled() && authorVer == userVer) return;

    Log("========== MRSJ_MCM_Screen Defaults  ==========");

    // CASE A) First install: copy EVERYTHING from author defaults
    if (userVer == 0) {
        // Manual Reveal
        `GET_SCR_DFLT(ManualReveal_bEnableAbility)          = `GET_MCM_DFLT(ManualReveal_bEnableAbility);          // v1
        `GET_SCR_DFLT(ManualReveal_iShowOnUnitsIndex)       = `GET_MCM_DFLT(ManualReveal_iShowOnUnitsIndex);       // v1
        `GET_SCR_DFLT(ManualReveal_bHideWhenUnitRevealed)   = `GET_MCM_DFLT(ManualReveal_bHideWhenUnitRevealed);   // v2
        `GET_SCR_DFLT(ManualReveal_bHideWhenSquadRevealed)  = `GET_MCM_DFLT(ManualReveal_bHideWhenSquadRevealed);  // v1
        `GET_SCR_DFLT(ManualReveal_bShowAnyPrompt)          = `GET_MCM_DFLT(ManualReveal_bShowAnyPrompt);          // v1
        `GET_SCR_DFLT(ManualReveal_bShowSquadRevealPrompt)  = `GET_MCM_DFLT(ManualReveal_bShowSquadRevealPrompt);  // v1
        `GET_SCR_DFLT(ManualReveal_bShowActivatePodPrompt)  = `GET_MCM_DFLT(ManualReveal_bShowActivatePodPrompt);// v1
        `GET_SCR_DFLT(ManualReveal_iCountMethodIndex)       = `GET_MCM_DFLT(ManualReveal_iCountMethodIndex);       // v1
        
        // Squad Overwatch Toggle
        `GET_SCR_DFLT(SquadToggle_bEnableAbilities)         = `GET_MCM_DFLT(SquadToggle_bEnableAbilities);         // v1
        `GET_SCR_DFLT(SquadToggle_bHideWhenSquadRevealed)   = `GET_MCM_DFLT(SquadToggle_bHideWhenSquadRevealed);   // v1
        `GET_SCR_DFLT(SquadToggle_iDefaultStateIndex)       = `GET_MCM_DFLT(SquadToggle_iDefaultStateIndex);       // v1
        `GET_SCR_DFLT(SquadToggle_bPersists)                = `GET_MCM_DFLT(SquadToggle_bPersists);                // v1
        `GET_SCR_DFLT(SquadToggle_iParticipationRuleIndex)  = `GET_MCM_DFLT(SquadToggle_iParticipationRuleIndex);  // v1
        `GET_SCR_DFLT(SquadToggle_bPushToSquad)             = `GET_MCM_DFLT(SquadToggle_bPushToSquad);             // v1
        
        // Unit Overwatch Toggle
        `GET_SCR_DFLT(UnitToggle_bEnableAbilities)          = `GET_MCM_DFLT(UnitToggle_bEnableAbilities);          // v1
        `GET_SCR_DFLT(UnitToggle_iShowOnUnitsIndex)         = `GET_MCM_DFLT(UnitToggle_iShowOnUnitsIndex);         // v1
        `GET_SCR_DFLT(UnitToggle_bHideWhenUnitRevealed)     = `GET_MCM_DFLT(UnitToggle_bHideWhenUnitRevealed);     // v1
        `GET_SCR_DFLT(UnitToggle_iDefaultStateIndex)        = `GET_MCM_DFLT(UnitToggle_iDefaultStateIndex);        // v1
        `GET_SCR_DFLT(UnitToggle_bPersists)                 = `GET_MCM_DFLT(UnitToggle_bPersists);                 // v1
        
        // Shoot Concealed Penalty
        `GET_SCR_DFLT(Penalty_bEnableAny)                   = `GET_MCM_DFLT(Penalty_bEnableAny);                   // v1
        `GET_SCR_DFLT(Penalty_iWalkingTarget)               = `GET_MCM_DFLT(Penalty_iWalkingTarget);               // v1
        `GET_SCR_DFLT(Penalty_iDashingTarget)               = `GET_MCM_DFLT(Penalty_iDashingTarget);               // v1
        `GET_SCR_DFLT(Penalty_iAdjustmentDiff0)             = `GET_MCM_DFLT(Penalty_iAdjustmentDiff0);             // v1
        `GET_SCR_DFLT(Penalty_iAdjustmentDiff1)             = `GET_MCM_DFLT(Penalty_iAdjustmentDiff1);             // v1
        `GET_SCR_DFLT(Penalty_iAdjustmentDiff2)             = `GET_MCM_DFLT(Penalty_iAdjustmentDiff2);             // v1
        `GET_SCR_DFLT(Penalty_iAdjustmentDiff3)             = `GET_MCM_DFLT(Penalty_iAdjustmentDiff3);             // v1
        `GET_SCR_DFLT(Penalty_bShowFlyover)                 = `GET_MCM_DFLT(Penalty_bShowFlyover);                 // v1

        // Workflow Stuff
        `GET_SCR_DFLT(VERSION_CFG) = authorVer;

        class'MRSJ_MCM_Screen'.static.StaticSaveConfig();
        Log("NOTICE: Seeded all defaults for the first install", true);
    }

    // CASE B) Updates: walk missed versions and apply targeted migrations only
    else if (userVer < authorVer) {
        nextVer = userVer + 1;
        while (nextVer <= authorVer) {
            switch (nextVer) {
                 case 2: // Manual reveal hide on revealed units
                     `GET_SCR_DFLT(ManualReveal_bHideWhenUnitRevealed) = `GET_MCM_DFLT(ManualReveal_bHideWhenUnitRevealed);
                     Log("Seeded version 2 settings", true); break;

                default: break;
            }
            nextVer++;
        }

        // Update version and persist
        `GET_SCR_DFLT(VERSION_CFG) = authorVer;
        class'MRSJ_MCM_Screen'.static.StaticSaveConfig();
        Log("NOTICE: Seeded version defaults from version " $ string(userVer) $ " to " $ string(authorVer), true);
    }

    // CASE C) User config is up to date
    else Log("No options seeded, user config already up to date.");

    if (!IsLoggingEnabled()) return;
	
    // Log the current settings
    Log("-- Versions --");
    Log("author.VERSION_CFG="                       $ string(`GET_MCM_DFLT(VERSION_CFG)));
    Log("user  .VERSION_CFG="                       $ string(`GET_SCR_DFLT(VERSION_CFG)));

    Log("-- Manual Reveal --");
    Log("ManualReveal_bEnableAbility="              $ string(`GET_SCR_DFLT(ManualReveal_bEnableAbility)));
    Log("ManualReveal_iShowOnUnitsIndex="           $ string(`GET_SCR_DFLT(ManualReveal_iShowOnUnitsIndex)));
    Log("ManualReveal_bHideWhenUnitRevealed="       $ string(`GET_SCR_DFLT(ManualReveal_bHideWhenUnitRevealed)));
    Log("ManualReveal_bHideWhenSquadRevealed="      $ string(`GET_SCR_DFLT(ManualReveal_bHideWhenSquadRevealed)));
    Log("ManualReveal_bShowAnyPrompt="              $ string(`GET_SCR_DFLT(ManualReveal_bShowAnyPrompt)));
    Log("ManualReveal_bShowSquadRevealPrompt="      $ string(`GET_SCR_DFLT(ManualReveal_bShowSquadRevealPrompt)));
    Log("ManualReveal_bShowActivatePodPrompt="      $ string(`GET_SCR_DFLT(ManualReveal_bShowActivatePodPrompt)));
    Log("ManualReveal_iCountMethodIndex="           $ string(`GET_SCR_DFLT(ManualReveal_iCountMethodIndex)));

    Log("-- Squad Overwatch Toggle --");
    Log("SquadToggle_bEnableAbilities="             $ string(`GET_SCR_DFLT(SquadToggle_bEnableAbilities)));
    Log("SquadToggle_bHideWhenSquadRevealed="       $ string(`GET_SCR_DFLT(SquadToggle_bHideWhenSquadRevealed)));
    Log("SquadToggle_iDefaultStateIndex="           $ string(`GET_SCR_DFLT(SquadToggle_iDefaultStateIndex)));
    Log("SquadToggle_bPersists="                    $ string(`GET_SCR_DFLT(SquadToggle_bPersists)));
    Log("SquadToggle_iParticipationRuleIndex="      $ string(`GET_SCR_DFLT(SquadToggle_iParticipationRuleIndex)));

    Log("-- Unit Overwatch Toggle --");
    Log("UnitToggle_bEnableAbilities="              $ string(`GET_SCR_DFLT(UnitToggle_bEnableAbilities)));
    Log("UnitToggle_iShowOnUnitsIndex="             $ string(`GET_SCR_DFLT(UnitToggle_iShowOnUnitsIndex)));
    Log("UnitToggle_bHideWhenUnitRevealed="         $ string(`GET_SCR_DFLT(UnitToggle_bHideWhenUnitRevealed)));
    Log("UnitToggle_iDefaultStateIndex="            $ string(`GET_SCR_DFLT(UnitToggle_iDefaultStateIndex)));
    Log("UnitToggle_bPersists="                     $ string(`GET_SCR_DFLT(UnitToggle_bPersists)));

    Log("-- Shoot Concealed Penalty --");
    Log("Penalty_bEnableAny="                       $ string(`GET_SCR_DFLT(Penalty_bEnableAny)));
    Log("Penalty_iWalkingTarget="                   $ string(`GET_SCR_DFLT(Penalty_iWalkingTarget)));
    Log("Penalty_iDashingTarget="                   $ string(`GET_SCR_DFLT(Penalty_iDashingTarget)));
    Log("Penalty_iAdjustmentDiff0="                 $ string(`GET_SCR_DFLT(Penalty_iAdjustmentDiff0)));
    Log("Penalty_iAdjustmentDiff1="                 $ string(`GET_SCR_DFLT(Penalty_iAdjustmentDiff1)));
    Log("Penalty_iAdjustmentDiff2="                 $ string(`GET_SCR_DFLT(Penalty_iAdjustmentDiff2)));
    Log("Penalty_iAdjustmentDiff3="                 $ string(`GET_SCR_DFLT(Penalty_iAdjustmentDiff3)));
    Log("Penalty_bShowFlyover="                     $ string(`GET_SCR_DFLT(Penalty_bShowFlyover)));

    Log("====================================================================");
}

// Is used by MCM menu to update the list of buffs and available abilitites after changing a corresponding MCM option
static final function UpdateGameStatesAdHoc() {
    local XComGameState      NewGameState;
    local XComGameState_Unit UnitState;

	NewGameState = class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("MRSJ: Ad Hoc Condition Re-Evaluation");
    foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_Unit', UnitState) {
        if (!UnitState.IsAlive()) continue;
        UnitState = XComGameState_Unit(NewGameState.ModifyStateObject(class'XComGameState_Unit', UnitState.ObjectID)); // makes conditions re-evaluate
	}
    SubmitOrCleanupGameState(NewGameState);
}

//=======================================================================================
//                           MANUAL REVEAL GETTERS
//---------------------------------------------------------------------------------------
static final function bool IsManualRevealAbilityEnabled() {
    return `GET_SCR_DFLT(ManualReveal_bEnableAbility);
}

static final function int GetManualRevealShowOnUnitsIndex() {
    return `GET_SCR_DFLT(ManualReveal_iShowOnUnitsIndex);
}

static final function bool IsManualRevealLimitingToStayConcealed() {
	return GetManualRevealShowOnUnitsIndex() == 1;
}

static final function bool IsManualRevealHidingWhenUnitRevealed() {
    return `GET_SCR_DFLT(ManualReveal_bHideWhenUnitRevealed);
}

static final function bool IsManualRevealHidingWhenSquadRevealed() {
    return `GET_SCR_DFLT(ManualReveal_bHideWhenSquadRevealed);
}

static final function bool IsManualRevealShowingAnyPrompts() {
    return `GET_SCR_DFLT(ManualReveal_bShowAnyPrompt);
}

static final function bool IsManualRevealShowingSquadRevealPrompt() {
    return `GET_SCR_DFLT(ManualReveal_bShowSquadRevealPrompt);
}

static final function bool IsManualRevealShowingActivatePodPrompt() {
    return `GET_SCR_DFLT(ManualReveal_bShowActivatePodPrompt);
}

static final function int GetManualRevealCountMethodIndex() {
    return `GET_SCR_DFLT(ManualReveal_iCountMethodIndex);
}

static final function bool IsManualRevealCountingHiddenEnemies() {
	return GetManualRevealCountMethodIndex() == 1;
}

//=======================================================================================
//                           SQUAD TOGGLE GETTERS
//---------------------------------------------------------------------------------------
static final function bool IsSquadToggleAbilitiesEnabled() {
    return `GET_SCR_DFLT(SquadToggle_bEnableAbilities);
}

static final function bool IsSquadToggleHidingWhenSquadRevealed() {
    return `GET_SCR_DFLT(SquadToggle_bHideWhenSquadRevealed);
}

static final function int GetSquadToggleDefaultStateIndex() {
    return `GET_SCR_DFLT(SquadToggle_iDefaultStateIndex);
}

static final function bool IsSquadTogglePersisting() {
    return `GET_SCR_DFLT(SquadToggle_bPersists);
}

static final function bool IsUnitToggleTrumpingSquadToggle() {
	return GetParticipationRuleIndex() == 1;
}

static final function int GetParticipationRuleIndex() {
    return `GET_SCR_DFLT(SquadToggle_iParticipationRuleIndex);
}

static final function bool IsSquadToggleSyncingToSquad() {
    return `GET_SCR_DFLT(SquadToggle_bPushToSquad);
}

//=======================================================================================
//                           UNIT TOGGLE GETTERS
//---------------------------------------------------------------------------------------
static final function bool IsUnitToggleAbilitiesEnabled() {
    return `GET_SCR_DFLT(UnitToggle_bEnableAbilities);
}

static final function bool IsUnitToggleLimitingToStayConcealed() {
	return GetUnitToggleShowOnUnitsIndex() == 1;
}

static final function int GetUnitToggleShowOnUnitsIndex() {
    return `GET_SCR_DFLT(UnitToggle_iShowOnUnitsIndex);
}

static final function bool IsUnitToggleHidingWhenUnitRevealed() {
    return `GET_SCR_DFLT(UnitToggle_bHideWhenUnitRevealed);
}

static final function int GetUnitToggleDefaultStateIndex() {
    return `GET_SCR_DFLT(UnitToggle_iDefaultStateIndex);
}

static final function bool IsUnitTogglePersisting() {
    return `GET_SCR_DFLT(UnitToggle_bPersists);
}

//=======================================================================================
//                           PENALTY GETTERS
//---------------------------------------------------------------------------------------
static final function bool IsPenaltyEnabled() {
    return `GET_SCR_DFLT(Penalty_bEnableAny);
}

static final function int GetWalkingTargetPenalty() {
    return `GET_SCR_DFLT(Penalty_iWalkingTarget);
}

static final function int GetDashingTargetPenalty() {
    return `GET_SCR_DFLT(Penalty_iDashingTarget);
}

static final function int GetAdjustmentForDifficulty() {
    switch (Max(0,`TACTICALDIFFICULTYSETTING)) {
        case 0: return `GET_SCR_DFLT(Penalty_iAdjustmentDiff0);
        case 1: return `GET_SCR_DFLT(Penalty_iAdjustmentDiff1);
        case 2: return `GET_SCR_DFLT(Penalty_iAdjustmentDiff2);
        case 3: return `GET_SCR_DFLT(Penalty_iAdjustmentDiff3);
        default: return 0;
    }
}

static final function bool IsShowingPenaltyFlyover() {
    return `GET_SCR_DFLT(Penalty_bShowFlyover);
}


// ==============================================================================================================================================================================
// Universal Helpers 
// ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

// Used by OPTC to gate overwatch toggles and wrapper & by shell listener to show warning to 
static final function string GetConflictingMods() {
	local array<string> ConflictingMods;
	local string Result;
	local int i;
    
	// Check for known conflicting mods
	if (`Utils.IsModActive('OverwatchIgnoresConcealment'        )) ConflictingMods.AddItem("Overwatch Ignores Concealment"         );
	if (`Utils.IsModActive('OverwatchDisrespectsConcealment'    )) ConflictingMods.AddItem("Overwatch Disrespects Concealment"     );
	if (`Utils.IsModActive('OverwatchIgnoresConcealmentWotc'    )) ConflictingMods.AddItem("Overwatch Ignores Concealment Wotc"    );
	if (`Utils.IsModActive('OverwatchDisrespectsConcealmentWotc')) ConflictingMods.AddItem("Overwatch Disrespects Concealment Wotc");

	if (ConflictingMods.Length == 0) return "";
    
	// Build CSV string
	Result = "   • <font color='#bf1e2e'>" $ ConflictingMods[0] $ "</font>";
	for (i = 1; i < ConflictingMods.Length; i++)
		Result $= "<br/>   • <font color='#bf1e2e'>" $ ConflictingMods[i] $ "</font>";
    
	return Result;
}

static final function bool IsModActive(name ModName) {
	local XComOnlineEventMgr    EventManager;
	local int                   Index;

	EventManager = `ONLINEEVENTMGR;
	for (Index = EventManager.GetNumDLC() - 1; Index >= 0; Index--)
		if (EventManager.GetDLCNames(Index) == ModName)
			return true;

	return false;
}

static final function bool AreModsActive(const array<name> ModNames) {
	local name ModName;

	foreach ModNames(ModName)
		if (!IsModActive(ModName))
			return false;
    
	return true;
}

static final function SubmitOrCleanupGameState(XComGameState GameState, optional bool bForceCleanup) {
	if      (GameState == none)                                        return;
	else if (bForceCleanup || gameState.GetNumGameStateObjects() <= 0) `XCOMHISTORY.CleanupPendingGameState(GameState);
	else if (`GAMERULES != none)                                       `GAMERULES.SubmitGameState(GameState);
	else                                                               `XCOMHISTORY.AddGameStateToHistory(GameState);
}

static function bool IsLoggingEnabled() {
	return default.bLogsEnabled;
}

static function Log(string message, optional bool bOverride = false) {
	if (!IsLoggingEnabled() && !bOverride) return;
	`log(message,,'WOTC_ManualReveal');
}