class MRSJ_MCM_Defaults extends Object;

var int VERSION_CFG; // Increment on MCM config changes


//=======================================================================================
//                             MANUAL REVEAL
//---------------------------------------------------------------------------------------
var bool ManualReveal_bEnableAbility;
var int  ManualReveal_iShowOnUnitsIndex;
var bool ManualReveal_bHideWhenUnitRevealed;
var bool ManualReveal_bHideWhenSquadRevealed;
var bool ManualReveal_bShowAnyPrompt;
var bool ManualReveal_bShowSquadRevealPrompt;
var bool ManualReveal_bShowActivatePodPrompt;
var int  ManualReveal_iCountMethodIndex;

//=======================================================================================
//                             UNIT OVERWATCH TOGGLE
//---------------------------------------------------------------------------------------
var bool UnitToggle_bEnableAbilities;
var int  UnitToggle_iShowOnUnitsIndex;
var bool UnitToggle_bHideWhenUnitRevealed;
var int  UnitToggle_iDefaultStateIndex;
var bool UnitToggle_bPersists;

//=======================================================================================
//                             SQUAD OVERWATCH TOGGLE
//---------------------------------------------------------------------------------------
var bool SquadToggle_bEnableAbilities;
var bool SquadToggle_bHideWhenSquadRevealed;
var int  SquadToggle_iDefaultStateIndex;
var bool SquadToggle_bPersists;
var bool SquadToggle_bPushToSquad;
var int  SquadToggle_iParticipationRuleIndex;

//=======================================================================================
//                             SHOOT CONCEALED PENALTY
//---------------------------------------------------------------------------------------
var bool Penalty_bEnableAny;
var int  Penalty_iWalkingTarget;
var int  Penalty_iDashingTarget;
var int  Penalty_iAdjustmentDiff0;
var int  Penalty_iAdjustmentDiff1;
var int  Penalty_iAdjustmentDiff2;
var int  Penalty_iAdjustmentDiff3;
var bool Penalty_bShowFlyover;

defaultproperties
{
    VERSION_CFG = 2;

    // Manual Reveal
    ManualReveal_bEnableAbility          = true;   // v1
    ManualReveal_iShowOnUnitsIndex       = 0;      // v1
	ManualReveal_bHideWhenUnitRevealed   = true;   // v2
    ManualReveal_bHideWhenSquadRevealed  = false;  // v1
    ManualReveal_bShowAnyPrompt          = true;   // v1
    ManualReveal_bShowSquadRevealPrompt  = true;   // v1
    ManualReveal_bShowActivatePodPrompt  = true;   // v1
	ManualReveal_iCountMethodIndex       = 0;      // v1

    // Squad Overwatch Toggle
    SquadToggle_bEnableAbilities         = true;   // v1
    SquadToggle_bHideWhenSquadRevealed   = false;  // v1
    SquadToggle_iDefaultStateIndex       = 0;      // v1
    SquadToggle_bPersists                = true;   // v1
    SquadToggle_bPushToSquad             = false;  // v1
	SquadToggle_iParticipationRuleIndex  = 1;      // v1

    // Unit Overwatch Toggle
    UnitToggle_bEnableAbilities          = true;   // v1
    UnitToggle_iShowOnUnitsIndex         = 1;      // v1
    UnitToggle_bHideWhenUnitRevealed     = false;  // v1
    UnitToggle_iDefaultStateIndex        = 1;      // v1
    UnitToggle_bPersists                 = true;   // v1

    // Shoot Concealed Penalty
    Penalty_bEnableAny                   = true;   // v1
    Penalty_iWalkingTarget               = 30;     // v1 (this is the vanilla walking penalty)
    Penalty_iDashingTarget               = 40;     // v1 (this is the vanilla dashing penalty)
    Penalty_iAdjustmentDiff0             = -20;    // v1
    Penalty_iAdjustmentDiff1             = -15;    // v1
    Penalty_iAdjustmentDiff2             = -10;    // v1
    Penalty_iAdjustmentDiff3             = -5;     // v1
    Penalty_bShowFlyover                 = true;   // v1
}