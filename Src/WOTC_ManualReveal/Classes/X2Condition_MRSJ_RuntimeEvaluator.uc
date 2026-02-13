// X2Condition_MRSJ_RuntimeEvaluator.uc
// PURPOSE: Universal runtime MCM + UnitValue condition checker
// CHECKS : bools, UnitValue, ints, UnitStates, strings, floats, AbilityStates
// Author : SurferJay 02.11.2026
class X2Condition_MRSJ_RuntimeEvaluator extends X2Condition config(NullConfig);

// == Evaluation Mode =========================================================
var bool bIsEnabler;    // If true: pass=success. If false: pass=block (default)
var name PassCode;      // Code to return when checks pass (default: AA_Success)
var name FailCode;      // Code to return when checks fail (default: AA_AbilityUnavailable)
var bool bUseORMode;    // If false: all checks must pass (AND). If true: any check can pass (OR) (default: false/AND)
var bool bForceAbility; // If true: always evaluate CallAbilityMeetsCondition. If false: skip if no ability checks (default: false)

// == Debug Vars ==============================================================
var        string MyLabel;      // The label for any given evaluator condition
var        bool   bDoLog;       // If true, the condition logs its result by label
var config bool   bDoLogMaster; // If true, all evaluators will log

// == Bool Check Vars =========================================================
struct BoolCheck {
    var delegate<GetBoolFn> Fn;           // bool getter function
    var bool                bRequireTrue; // Pass if Fn() returns true, else pass if returns false
};
var array<BoolCheck>        BoolChecks;   // Array for all bool checks

// == Unit Value Check Vars ===================================================
struct CheckValue {
    var name          UnitValue;       // Defines what tag to check for
    var CheckConfig   ConfigValue;     // Defines what value to check for
    var bool          bRequireDefined; // Requires the UV be defined
    var bool          bRequireTrue;    // Pass if Fn() returns true, else pass if returns false (NEW)
};
var array<CheckValue> UnitValueChecks; // Array for all the CheckValues

// == Int Check Vars ==========================================================
struct IntCheck {
    var delegate<GetIntFn> Fn;             // int getter function
    var int                CompareValue;   // Value to compare against
    var int                ValueMin;       // Min value for range checks
    var int                ValueMax;       // Max value for range checks
    var EValueCheck        ComparisonType; // Comparison operator
    var bool               bRequireTrue;   // Pass if Fn() returns true, else pass if returns false (NEW)
};
var array<IntCheck>        IntChecks;      // Array for all int checks

// == Unit Check Vars =========================================================
struct UnitCheck {
    var delegate<GetUnitCheckFn> Fn;           // UnitState evaluation function
    var bool                     bRequireTrue; // Pass if Fn() returns true, else pass if returns false
};
var array<UnitCheck>             UnitChecks; // Array for all unit checks

// == String Check Vars =======================================================
struct StringCheck {
    var delegate<GetStringFn> Fn;             // string getter function
    var string                CompareValue;   // Value to compare against
    var bool                  bCaseSensitive; // Case-sensitive comparison
    var bool                  bRequireTrue;   // Pass if matches, else pass if doesn't match
};
var array<StringCheck>        StringChecks;   // Array for all string checks

// == Float Check Vars ========================================================
struct FloatCheck {
    var delegate<GetFloatFn> Fn;             // float getter function
    var float                CompareValue;   // Value to compare against
    var float                ValueMin;       // Min value for range checks
    var float                ValueMax;       // Max value for range checks
    var EValueCheck          ComparisonType; // Comparison operator
    var bool                 bRequireTrue;   // Pass if comparison succeeds
};
var array<FloatCheck>        FloatChecks;    // Array for all float checks

// == Ability Check Vars ======================================================
struct AbilityCheck {
    var delegate<GetAbilityCheckFn> Fn;           // Ability evaluation function
    var bool                        bRequireTrue; // Pass if matches, else pass if doesn't match
};
var array<AbilityCheck> AbilityChecks;            // Array for all ability checks

delegate bool GetAbilityCheckFn(XComGameState_Ability Ability, XComGameState_Unit UnitState);

// == Delegates ===============================================================
delegate bool   GetBoolFn();
delegate int    GetIntFn();
delegate bool   GetUnitCheckFn(XComGameState_Unit UnitState);
delegate string GetStringFn();
delegate float  GetFloatFn();

// == Event Hooks =============================================================
event name CallMeetsCondition(XComGameState_BaseObject kTarget) {
    return EvaluateCheck(XComGameState_Unit(kTarget), none, none, "CallMeetsCondition");
}

event name CallMeetsConditionWithSource(XComGameState_BaseObject kTarget, XComGameState_BaseObject kSource) {
    return EvaluateCheck(XComGameState_Unit(kTarget), kSource, none, "CallMeetsConditionWithSource");
}

event name CallAbilityMeetsCondition(XComGameState_Ability kAbility, XComGameState_BaseObject kTarget) {
	local XComGameState_Unit UnitState;

	// Skip if applicable (XComGameState_Ability.GetAvailabilityErrors checks BOTH CallMeetsCondition and this. Deferring here when applicable cuts our processing in half)
	if (!DoAbilityCheck()) return 'AA_Success'; // FYI: you would use ability checks when you need to do stuff like evaluate an AbilityState's target

	UnitState = XComGameState_Unit(kTarget);
	if (UnitState == none && kAbility != none) UnitState = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(kAbility.OwnerStateObject.ObjectID));
    return EvaluateCheck(UnitState, none, kAbility, "CallAbilityMeetsCondition");
}

// == Core Evaluation Logic ===================================================
private function name EvaluateCheck(XComGameState_Unit UnitState, XComGameState_BaseObject kSource, XComGameState_Ability kAbility, string Channel) {
    local name Result;
	
	// Get OR vs AND result (will be in the enabler perspective)
	if (bUseORMode) Result = EvaluateORCheck (UnitState, kSource, kAbility);
	else            Result = EvaluateANDCheck(UnitState, kSource, kAbility);
    
    // Flip result if blocker mode
    if (!bIsEnabler) Result = (Result == PassCode) ? FailCode : PassCode;

	// Log if applicable
	if (IsLogging() || IsLoggingMaster())
		`log(MyLabel $ ": Unit" @ UnitState.ObjectID $ ":" @ UnitState.GetFullName() @ "/ Result:" @ Result @ "/ bUseORMode:" @ string(bUseORMode) @ "/ Channel:" @ Channel,,'X2Condition_MRSJ_RuntimeEvaluator');

	return Result;
}

private function name EvaluateANDCheck(XComGameState_Unit UnitState, optional XComGameState_BaseObject kSource, optional XComGameState_Ability kAbility) {
    local name Result;

    // AND mode: fail (and stop evaluating) once ANY check types fails
    Result = PassCode;
	if (UnitState == none                                                                                ) return FailCode;
    if (                      BoolChecks     .Length > 0 && !EvaluateBoolChecks     (                   )) Result = FailCode;
    if (Result == PassCode && UnitValueChecks.Length > 0 && !EvaluateUnitValueChecks(          UnitState)) Result = FailCode;
    if (Result == PassCode && IntChecks      .Length > 0 && !EvaluateIntChecks      (                   )) Result = FailCode;
    if (Result == PassCode && UnitChecks     .Length > 0 && !EvaluateUnitChecks     (          UnitState)) Result = FailCode;
    if (Result == PassCode && StringChecks   .Length > 0 && !EvaluateStringChecks   (                   )) Result = FailCode;
    if (Result == PassCode && FloatChecks    .Length > 0 && !EvaluateFloatChecks    (                   )) Result = FailCode;
    if (Result == PassCode && AbilityChecks  .Length > 0 && !EvaluateAbilityChecks  (kAbility, UnitState)) Result = FailCode;

    return Result;
}

private function name EvaluateORCheck(XComGameState_Unit UnitState, optional XComGameState_BaseObject kSource, optional XComGameState_Ability kAbility) {
    local name Result;
	
    // OR mode: succeed (and stop evaluating) once ANY check type passes
    Result = FailCode;
	if (UnitState == none                                                                               ) return FailCode;
    if (                      BoolChecks     .Length > 0 && EvaluateBoolChecks     (                   )) Result = PassCode;
    if (Result == FailCode && UnitValueChecks.Length > 0 && EvaluateUnitValueChecks(          UnitState)) Result = PassCode;
    if (Result == FailCode && IntChecks      .Length > 0 && EvaluateIntChecks      (                   )) Result = PassCode;
    if (Result == FailCode && UnitChecks     .Length > 0 && EvaluateUnitChecks     (          UnitState)) Result = PassCode;
    if (Result == FailCode && StringChecks   .Length > 0 && EvaluateStringChecks   (                   )) Result = PassCode;
    if (Result == FailCode && FloatChecks    .Length > 0 && EvaluateFloatChecks    (                   )) Result = PassCode;
    if (Result == FailCode && AbilityChecks  .Length > 0 && EvaluateAbilityChecks  (kAbility, UnitState)) Result = PassCode;

    return Result;
}

// == Bool Checks =============================================================
private function bool EvaluateBoolChecks() {
    local int                 i;
    local delegate<GetBoolFn> CurrentDelegate;
	local bool                bPassed;
    
    for (i = 0; i < BoolChecks.Length; i++) {
        CurrentDelegate = BoolChecks[i].Fn;
        if (CurrentDelegate == none) return false;
		
        bPassed = CurrentDelegate();
        
        // Apply !bRequireTrue inversion logic, if applicable
        if (!BoolChecks[i].bRequireTrue) bPassed = !bPassed;

		// Process AND vs OR checks
		if (!bUseORMode && !bPassed) return false; // AND logic: abort on any failure
		if ( bUseORMode &&  bPassed) return true;  // OR  logic: pass on any success
    }

	// If AND got here, all passed. If OR got here, none passed.
    return !bUseORMode; // only AND route succeeds here
}

// == UnitValue Checks ========================================================
private function bool EvaluateUnitValueChecks(XComGameState_Unit UnitState) {
    local bool      bIsDefined, bPassed;
    local UnitValue ActualValue;
    local int       i, Actual, Goal, Min, Max;
    
    for (i = 0; i < UnitValueChecks.Length; ++i) {
        bIsDefined = UnitState.GetUnitValue(UnitValueChecks[i].UnitValue, ActualValue);
        
        // If must be defined but isn't, treat as failed check
        if (UnitValueChecks[i].bRequireDefined && !bIsDefined) {
            bPassed = false;
        } else {
            Actual = bIsDefined ? int(ActualValue.fValue) : 0;
            Goal   = UnitValueChecks[i].ConfigValue.Value;
            Min    = UnitValueChecks[i].ConfigValue.ValueMin;
            Max    = UnitValueChecks[i].ConfigValue.ValueMax;
            
            switch (UnitValueChecks[i].ConfigValue.CheckType) {
                case eCheck_Exact:              bPassed = (Actual == Goal);                 break;
                case eCheck_GreaterThan:        bPassed = (Actual >  Goal);                 break;
                case eCheck_GreaterThanOrEqual: bPassed = (Actual >= Goal);                 break;
                case eCheck_LessThan:           bPassed = (Actual <  Goal);                 break;
                case eCheck_LessThanOrEqual:    bPassed = (Actual <= Goal);                 break;
                case eCheck_RangeInclusive:     bPassed = (Actual >= Min && Actual <= Max); break;
                case eCheck_RangeExclusive:     bPassed = (Actual >  Min && Actual <  Max); break;
                default:                        bPassed = false;                            break;
            }
        }
        
        // Apply !bRequireTrue inversion logic, if applicable
        if (!UnitValueChecks[i].bRequireTrue) bPassed = !bPassed;
        
		// Process AND vs OR checks
		if (!bUseORMode && !bPassed) return false; // AND logic: abort on any failure
		if ( bUseORMode &&  bPassed) return true;  // OR  logic: pass on any success
    }
    
	// If AND got here, all passed. If OR got here, none passed.
    return !bUseORMode; // only AND route succeeds here
}

// == Int Checks ==============================================================
private function bool EvaluateIntChecks() {
    local int                i, ActualValue;
    local delegate<GetIntFn> CurrentDelegate;
    local bool               bPassed;
    
    for (i = 0; i < IntChecks.Length; i++) {
        CurrentDelegate = IntChecks[i].Fn;
        if (CurrentDelegate == none) return false;
        
        ActualValue = CurrentDelegate();
        
        switch (IntChecks[i].ComparisonType) {
            case eCheck_Exact:              bPassed = (ActualValue == IntChecks[i].CompareValue);                                     break;
            case eCheck_GreaterThan:        bPassed = (ActualValue >  IntChecks[i].CompareValue);                                     break;
            case eCheck_GreaterThanOrEqual: bPassed = (ActualValue >= IntChecks[i].CompareValue);                                     break;
            case eCheck_LessThan:           bPassed = (ActualValue <  IntChecks[i].CompareValue);                                     break;
            case eCheck_LessThanOrEqual:    bPassed = (ActualValue <= IntChecks[i].CompareValue);                                     break;
            case eCheck_RangeInclusive:     bPassed = (ActualValue >= IntChecks[i].ValueMin && ActualValue <= IntChecks[i].ValueMax); break;
            case eCheck_RangeExclusive:     bPassed = (ActualValue >  IntChecks[i].ValueMin && ActualValue <  IntChecks[i].ValueMax); break;
            default:                        bPassed = false;                                                                          break;
        }
        
        // Apply !bRequireTrue inversion logic, if applicable
        if (!IntChecks[i].bRequireTrue) bPassed = !bPassed;
        
		// Process AND vs OR checks
		if (!bUseORMode && !bPassed) return false; // AND logic: abort on any failure
		if ( bUseORMode &&  bPassed) return true;  // OR  logic: pass on any success
    }
    
	// If AND got here, all passed. If OR got here, none passed.
    return !bUseORMode; // only AND route succeeds here
}

// == Unit Checks =============================================================
private function bool EvaluateUnitChecks(XComGameState_Unit UnitState) {
    local int                      i;
    local delegate<GetUnitCheckFn> CurrentDelegate;
    local bool                     bPassed;
    
    for (i = 0; i < UnitChecks.Length; i++) {
        CurrentDelegate = UnitChecks[i].Fn;
        if (CurrentDelegate == none) return false;
        
        bPassed = CurrentDelegate(UnitState);
        
        // Apply !bRequireTrue inversion logic, if applicable
        if (!UnitChecks[i].bRequireTrue) bPassed = !bPassed;
        
		// Process AND vs OR checks
		if (!bUseORMode && !bPassed) return false; // AND logic: abort on any failure
		if ( bUseORMode &&  bPassed) return true;  // OR  logic: pass on any success
    }
    
	// If AND got here, all passed. If OR got here, none passed.
    return !bUseORMode; // only AND route succeeds here
}

// == String Checks ===========================================================
private function bool EvaluateStringChecks() {
    local int                   i;
    local string                ActualValue;
    local delegate<GetStringFn> CurrentDelegate;
    local bool                  bPassed;
    
    for (i = 0; i < StringChecks.Length; i++) {
        CurrentDelegate = StringChecks[i].Fn;
        if (CurrentDelegate == none) return false;
        
        ActualValue = CurrentDelegate();
        
        if (StringChecks[i].bCaseSensitive) bPassed = (ActualValue == StringChecks[i].CompareValue);
        else                                bPassed = (ActualValue ~= StringChecks[i].CompareValue);
        
        // Apply !bRequireTrue inversion logic, if applicable
        if (!StringChecks[i].bRequireTrue) bPassed = !bPassed;
        
		// Process AND vs OR checks
		if (!bUseORMode && !bPassed) return false; // AND logic: abort on any failure
		if ( bUseORMode &&  bPassed) return true;  // OR  logic: pass on any success
    }
    
	// If AND got here, all passed. If OR got here, none passed.
    return !bUseORMode; // only AND route succeeds here
}

// == Float Checks ============================================================
private function bool EvaluateFloatChecks() {
    local int                  i;
    local float                ActualValue;
    local delegate<GetFloatFn> CurrentDelegate;
    local bool                 bPassed;
    
    for (i = 0; i < FloatChecks.Length; i++) {
        CurrentDelegate = FloatChecks[i].Fn;
        if (CurrentDelegate == none) return false;
        
        ActualValue = CurrentDelegate();
        
        switch (FloatChecks[i].ComparisonType) {
            case eCheck_Exact:              bPassed = (ActualValue == FloatChecks[i].CompareValue);                                       break;
            case eCheck_GreaterThan:        bPassed = (ActualValue >  FloatChecks[i].CompareValue);                                       break;
            case eCheck_GreaterThanOrEqual: bPassed = (ActualValue >= FloatChecks[i].CompareValue);                                       break;
            case eCheck_LessThan:           bPassed = (ActualValue <  FloatChecks[i].CompareValue);                                       break;
            case eCheck_LessThanOrEqual:    bPassed = (ActualValue <= FloatChecks[i].CompareValue);                                       break;
            case eCheck_RangeInclusive:     bPassed = (ActualValue >= FloatChecks[i].ValueMin && ActualValue <= FloatChecks[i].ValueMax); break;
            case eCheck_RangeExclusive:     bPassed = (ActualValue >  FloatChecks[i].ValueMin && ActualValue <  FloatChecks[i].ValueMax); break;
            default:                        bPassed = false;                                                                              break;
        }
        
        // Apply !bRequireTrue inversion logic, if applicable
        if (!FloatChecks[i].bRequireTrue) bPassed = !bPassed;
        
		// Process AND vs OR checks
		if (!bUseORMode && !bPassed) return false; // AND logic: abort on any failure
		if ( bUseORMode &&  bPassed) return true;  // OR  logic: pass on any success
    }
    
	// If AND got here, all passed. If OR got here, none passed.
    return !bUseORMode; // only AND route succeeds here
}

// == Ability Checks ===========================================================
private function bool EvaluateAbilityChecks(XComGameState_Ability Ability, XComGameState_Unit UnitState) {
    local int i;
    local delegate<GetAbilityCheckFn> CurrentDelegate;
    local bool bPassed;
    
    // If no ability provided, treat as failure (ability checks require ability context)
    if (Ability == none) return false;
    
    for (i = 0; i < AbilityChecks.Length; i++) {
        CurrentDelegate = AbilityChecks[i].Fn;
        if (CurrentDelegate == none) return false;
        
        bPassed = CurrentDelegate(Ability, UnitState);
        
        // Apply !bRequireTrue inversion logic, if applicable
        if (!AbilityChecks[i].bRequireTrue) bPassed = !bPassed;
        
		// Process AND vs OR checks
		if (!bUseORMode && !bPassed) return false; // AND logic: abort on any failure
		if ( bUseORMode &&  bPassed) return true;  // OR  logic: pass on any success
    }
    
	// If AND got here, all passed. If OR got here, none passed.
    return !bUseORMode; // only AND route succeeds here
}

function bool DoAbilityCheck() {
	return (bForceAbility || AbilityChecks.Length > 0);
}

// == Entry Points ============================================================
static function X2Condition_MRSJ_RuntimeEvaluator CreateBlocker(optional string Label = "RuntimeEvaluator", optional bool bLog = false) {
    local X2Condition_MRSJ_RuntimeEvaluator Evaluator;
    
    Evaluator = new class'X2Condition_MRSJ_RuntimeEvaluator';
    Evaluator.bIsEnabler = false;
    Evaluator.SetName(Label);
    Evaluator.EnableLogging(bLog);
    return Evaluator;
}

static function X2Condition_MRSJ_RuntimeEvaluator CreateEnabler(optional string Label = "RuntimeEvaluator", optional bool bLog = false) {
    local X2Condition_MRSJ_RuntimeEvaluator Evaluator;
    
    Evaluator = new class'X2Condition_MRSJ_RuntimeEvaluator';
    Evaluator.bIsEnabler = true;
    if (Label != "") Evaluator.SetName(Label);
    if (bLog) Evaluator.EnableLogging();
    return Evaluator;
}

// == Fluent Instance Methods =================================================
function X2Condition_MRSJ_RuntimeEvaluator AddBoolCheck(delegate<GetBoolFn> CheckFn, bool bTrue) {
    local BoolCheck NewCheck;
    
    NewCheck.Fn           = CheckFn;
    NewCheck.bRequireTrue = bTrue;
    BoolChecks.AddItem(NewCheck);
    return self;
}

function X2Condition_MRSJ_RuntimeEvaluator AddUVCheck(name Tag, int Value, optional EValueCheck Type = eCheck_Exact, optional int Max, optional int Min, optional bool bDefined, optional bool bTrue) {
    local CheckValue AddValue;
    
    AddValue.UnitValue             = Tag;
    AddValue.ConfigValue.CheckType = Type;
    AddValue.ConfigValue.Value     = Value;
    AddValue.ConfigValue.ValueMin  = Min;
    AddValue.ConfigValue.ValueMax  = Max;
    AddValue.bRequireDefined       = bDefined;
	AddValue.bRequireTrue          = bTrue;
    
    UnitValueChecks.AddItem(AddValue);
    return self;
}

function X2Condition_MRSJ_RuntimeEvaluator AddIntCheck(delegate<GetIntFn> CheckFn, int Value, EValueCheck Type, optional bool bTrue) {
    local IntCheck NewCheck;
    
    NewCheck.Fn             = CheckFn;
    NewCheck.CompareValue   = Value;
    NewCheck.ComparisonType = Type;
	NewCheck.bRequireTrue   = bTrue;
    IntChecks.AddItem(NewCheck);
    return self;
}

function X2Condition_MRSJ_RuntimeEvaluator AddRangeCheck(delegate<GetIntFn> CheckFn, int Min, int Max, optional bool bInclusive = true, optional bool bTrue) {
    local IntCheck NewCheck;
    
    NewCheck.Fn             = CheckFn;
    NewCheck.ValueMin       = Min;
    NewCheck.ValueMax       = Max;
    NewCheck.ComparisonType = bInclusive ? eCheck_RangeInclusive : eCheck_RangeExclusive;
	NewCheck.bRequireTrue   = bTrue;
    IntChecks.AddItem(NewCheck);
    return self;
}

function X2Condition_MRSJ_RuntimeEvaluator AddUnitCheck(delegate<GetUnitCheckFn> CheckFn, optional bool bTrue = true) {
    local UnitCheck NewCheck;
    
    NewCheck.Fn           = CheckFn;
    NewCheck.bRequireTrue = bTrue;
    UnitChecks.AddItem(NewCheck);
    return self;
}

function X2Condition_MRSJ_RuntimeEvaluator AddStringCheck(delegate<GetStringFn> CheckFn, string Value, optional bool bCaseSensitive = false, optional bool bTrue = true) {
    local StringCheck NewCheck;
    
    NewCheck.Fn             = CheckFn;
    NewCheck.CompareValue   = Value;
    NewCheck.bCaseSensitive = bCaseSensitive;
    NewCheck.bRequireTrue   = bTrue;
    StringChecks.AddItem(NewCheck);
    return self;
}

function X2Condition_MRSJ_RuntimeEvaluator AddFloatCheck(delegate<GetFloatFn> CheckFn, float Value, EValueCheck Type, optional bool bTrue = true) {
    local FloatCheck NewCheck;
    
    NewCheck.Fn             = CheckFn;
    NewCheck.CompareValue   = Value;
    NewCheck.ComparisonType = Type;
    NewCheck.bRequireTrue   = bTrue;
    FloatChecks.AddItem(NewCheck);
    return self;
}

function X2Condition_MRSJ_RuntimeEvaluator AddFloatRangeCheck(delegate<GetFloatFn> CheckFn, float Min, float Max, optional bool bInclusive = true, optional bool bTrue = true) {
    local FloatCheck NewCheck;
    
    NewCheck.Fn             = CheckFn;
    NewCheck.ValueMin       = Min;
    NewCheck.ValueMax       = Max;
    NewCheck.ComparisonType = bInclusive ? eCheck_RangeInclusive : eCheck_RangeExclusive;
    NewCheck.bRequireTrue   = bTrue;
    FloatChecks.AddItem(NewCheck);
    return self;
}

function X2Condition_MRSJ_RuntimeEvaluator AddAbilityCheck(delegate<GetAbilityCheckFn> CheckFn, optional bool bTrue = true) {
    local AbilityCheck NewCheck;
    
    NewCheck.Fn           = CheckFn;
    NewCheck.bRequireTrue = bTrue;
    AbilityChecks.AddItem(NewCheck);
    return self;
}

function X2Condition_MRSJ_RuntimeEvaluator SetToBlocker() {
    bIsEnabler = false;
    return self;
}

function X2Condition_MRSJ_RuntimeEvaluator SetToEnabler() {
    bIsEnabler = true;
    return self;
}

function X2Condition_MRSJ_RuntimeEvaluator SetFailureCode(name MyFailCode) {
    FailCode = MyFailCode;
    return self;
}

function X2Condition_MRSJ_RuntimeEvaluator SetSuccessCode(name MyPassCode) {
    PassCode = MyPassCode;
    return self;
}

function X2Condition_MRSJ_RuntimeEvaluator SetANDMode() {
    bUseORMode = false; // AND mode
    return self;
}

function X2Condition_MRSJ_RuntimeEvaluator SetORMode() {
    bUseORMode = true; // OR mode
    return self;
}

function X2Condition_MRSJ_RuntimeEvaluator AlwaysCheckAbility(optional bool bForce = true) {
    bForceAbility = bForce;
    return self;
}

// == Debug Methods ===========================================================
function X2Condition_MRSJ_RuntimeEvaluator SetName(optional string Label) {
	if (Label == "") return self;
	MyLabel = Label;
	return self;
}

function X2Condition_MRSJ_RuntimeEvaluator EnableLogging(optional bool bEnabled = true) {
	bDoLog = bEnabled;
	return self;
}

function bool IsLogging() {
	return bDoLog;
}

static function EnableLoggingMaster(optional bool bEnabled = true) {
	default.bDoLogMaster = bEnabled;
}

static function bool IsLoggingMaster() {
	return default.bDoLogMaster;
}

defaultproperties
{
	bIsEnabler    = false
	bUseORMode    = false
	bForceAbility = false
	PassCode      = "AA_Success"
	FailCode      = "AA_AbilityUnavailable"
	MyLabel       = "RuntimeEvaluator"
	bDoLog        = false
}