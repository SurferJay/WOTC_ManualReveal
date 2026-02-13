// X2Condition_CHConditionWrapper.uc
//
// NAMING: "CH" prefix used so that if CHL opts to adopt this class, existing mods referencing it will continue to
// work without changes. I have no plans to solicit CHL on this, since wrapping is an alien concept in this scene.
//
// Version 1.0.0 - 2026.01.28 - SurferJay 
//
// CHANGELOG:
// v1.0.0 Initial release in [WOTC] Manual Reveal+. Contains: WrapConditionByDelegate, WrapCondition, FindConditionByDelegate,
//        GetTopCondition, GetWrapperDepth, FindInnerConditionByClass, ReplaceInnerCondition, DumpWrapperChain, GetAPIVersion
//
// GENERIC CONDITION WRAPPER:
// Evaluates InnerCondition first, then falls through to OuterCondition if needed.
// This allows layering multiple condition checks without modifying existing logic.
//
// DESIGN PHILOSOPHY:
// This wrapper provides a standardized chaining API for cross-mod compatibility. By preserving
// OuterConditionTop and exposing helpers (WrapCondition, GetTopCondition, FindInnerConditionByClass),
// mods can inspect vanilla properties, detect existing logic, and layer new conditions without
// destructive overwrites. OPTCs can safely coexist - each adding to the stack, not replacing it.
//
// VALIDATION LIMITATION:
// Chain validation (bValidateChain=true) ONLY works if all wrappers in the chain are
// X2Condition_CHConditionWrapper. UnrealScript lacks reflection, so unknown wrapper classes
// cannot be traversed. Validation may return -1 (broken chain) even when the chain is valid
// if other mods use different wrapper implementations.
//
// CROSS-MOD COMPATIBILITY REQUIREMENT:
// ALL mods must use X2Condition_CHConditionWrapper (this exact class) for wrapping.
// If another mod copies this class and renames it (e.g., X2Condition_TheirMod_Wrapper),
// WrapCondition() will NOT recognize their wrapper, and OuterConditionTop will break.
//
// When wrapping a condition already wrapped by another mod:
// - If they used X2Condition_CHConditionWrapper: OuterConditionTop preserved correctly (GOOD)
// - If they used a renamed copy: OuterConditionTop will point to the prior wrapper, not true top (BAD!)
//
// SOLUTION: All mods should reference/copy this class directly, not change/rename it.

class X2Condition_CHConditionWrapper extends X2Condition;

const API_VERSION_MAJOR = 1;
const API_VERSION_MINOR = 0;
const API_VERSION_PATCH = 0;

var X2Condition OuterConditionTop; // The topmost (likely vanilla) condition (lookup)
var X2Condition OuterCondition;    // The original condition (fallback)
var X2Condition InnerCondition;    // Our new condition (priority check)

var bool bWrapMeetsCondition;              // If false, skip InnerCondition for MeetsCondition
var bool bWrapAbilityMeetsCondition;       // If false, skip InnerCondition for AbilityMeetsCondition  
var bool bWrapMeetsConditionWithSource;    // If false, skip InnerCondition for MeetsConditionWithSource

// Delegate type for condition evaluation
delegate static bool ConditionEvaluator(X2Condition Condition);

//=============================================(my personal favorite)===========
// WrapConditionByDelegate - ENTRYPOINT 1/3 for delegate-based wrapping
//
// Finds and wraps a condition matching custom criteria. Searches only the top
// condition by default, to allow easy access the originals. Returns the index where
// wrapping occurred, allowing wrap verification or other follow-up actions.
// Stack evaluation in filter criteria is critical in a wrapped environment.
// By default, this evaluates the original condition against the filter criteria.
//
// PARAMS:
//   ConditionArray    - The array containing conditions to wrap
//   EvaluatorFn       - Delegate returning true when condition matches
//   NewInnerCondition - Your new condition to inject into the chain
//   bCheckTopOnly     - If true, only checks the original condition         (default=true)
//   bCheckStack       - If true, searches wrapper stacks for nested matches (default=false)
//
// RETURNS: Index where condition was wrapped, or INDEX_NONE if not found
//
// EXAMPLE:
//        i = class'X2Condition_CHConditionWrapper'.static.WrapConditionByDelegate(
//            AbilityTemplate.AbilityShooterConditions, IsExcludeConcealed, new class'X2Condition_Mine', true
//        );
//        if (i == INDEX_NONE)
//            doLog("ERROR: Could not find matching condition");
//        else if (X2Condition_CHConditionWrapper(AbilityTemplate.AbilityShooterConditions[i]) == none)
//            doLog("ERROR: Wrap failed at index" @ i);
//   ...
//   static function bool IsExcludeConcealedCondition(X2Condition Condition) {
//       local X2Condition_UnitProperty UnitPropertyCondition;
//       UnitPropertyCondition = X2Condition_UnitProperty(Condition);
//       return (UnitPropertyCondition != none && UnitPropertyCondition.ExcludeConcealed);
//   }
//==============================================================================
static function int WrapConditionByDelegate(
	out array<X2Condition> ConditionArray, delegate<ConditionEvaluator> EvaluatorFn, X2Condition NewInnerCondition, optional bool bCheckTopOnly = true, optional bool bCheckStack = false,
	optional bool bWrapMeets = true, optional bool bWrapAbility = true, optional bool bWrapSource = true
) {
	local int ConditionIndex;
    
	ConditionIndex = FindConditionByDelegate(ConditionArray, EvaluatorFn, bCheckTopOnly, bCheckStack);
	if (ConditionIndex == INDEX_NONE                                                                            ) return -1; // Condition not found
	if (!WrapCondition(ConditionArray, ConditionIndex, NewInnerCondition, bWrapMeets, bWrapAbility, bWrapSource)) return -2; // Wrap failed
    
	return ConditionIndex;
}

//==============================================================================
// WrapCondition - ENTRYPOINT 2/3 for subscribers
//
// Wraps an existing condition with new logic. Automatically detects and chains
// existing wrappers, preserving OuterConditionTop for property inspection.
// Directly modifies the condition array on success.
// When filtering, beware that you might not be seeing the original condition.
//
// PARAMS:
//   ConditionArray - The array containing conditions to wrap (e.g., AbilityShooterConditions)
//   Index          - The index of the condition to wrap
//   NewInnerCondition - Your new condition to inject into the chain
//
// RETURNS: true if wrapping succeeded, false if inputs were invalid
//
// EXAMPLE:
//   if (!class'X2Condition_CHConditionWrapper'.static.WrapCondition(
//       AbilityTemplate.AbilityShooterConditions, i, new class'X2Condition_YourCondition'
//   )) {
//       doLog("ERROR: Failed to wrap condition at index" @ i);
//   }
//==============================================================================
static function bool WrapCondition(
	out array<X2Condition> ConditionArray, int Index, X2Condition NewInnerCondition, optional bool bWrapMeets = true, optional bool bWrapAbility = true, optional bool bWrapSource = true
) {
	local X2Condition_CHConditionWrapper ExistingWrapper, NewWrapper;
	local X2Condition ExistingCondition;
    
	// Bounds check
	if (Index < 0 || Index >= ConditionArray.Length) {
		doLog("[WrapCondition] ERROR: Index" @ Index @ "out of bounds (array length" @ ConditionArray.Length $ ") - aborting");
		return false;
	}
    
	ExistingCondition = ConditionArray[Index];
    
	// Null safety
	if (ExistingCondition == none) {
		doLog("[WrapCondition] ERROR: Condition at index" @ Index @ "is none - aborting");
		return false;
	}
	if (NewInnerCondition == none) {
		doLog("[WrapCondition] ERROR: NewInnerCondition is none - aborting");
		return false;
	}
    
	NewWrapper = new class'X2Condition_CHConditionWrapper';
	NewWrapper.InnerCondition = NewInnerCondition;
	
	// SET THE WRAP BOOLS
	NewWrapper.bWrapMeetsCondition           = bWrapMeets;
	NewWrapper.bWrapAbilityMeetsCondition    = bWrapAbility;
	NewWrapper.bWrapMeetsConditionWithSource = bWrapSource;
    
	ExistingWrapper = X2Condition_CHConditionWrapper(ExistingCondition);
	if (ExistingWrapper != none) {
		NewWrapper.OuterConditionTop = ExistingWrapper.OuterConditionTop;
		NewWrapper.OuterCondition    = ExistingWrapper;
	} else {
		NewWrapper.OuterConditionTop = ExistingCondition;
		NewWrapper.OuterCondition    = ExistingCondition;
	}
    
	// Perform the mutation
	ConditionArray[Index] = NewWrapper;
	return true;
}

//==============================================================================
// FindConditionByDelegate - ENTRYPOINT 3/3 for searching by delegate
//
// Searches for a condition matching custom criteria via delegate. Optionally
// traverses wrapper stacks to find deeply nested conditions. Returns the
// index in ConditionArray where the match was found.
//
// PARAMS:
//   ConditionArray - The array to search (e.g., AbilityShooterConditions)
//   EvaluatorFn    - Delegate returning true when condition matches criteria
//   bCheckTopOnly  - If true, only checks the original condition
//   bCheckStack    - If true, traverses wrapper chains to find nested matches
//
// RETURNS: Index of matching condition, or INDEX_NONE if not found
//
// EXAMPLE:
//        i = class'X2Condition_CHConditionWrapper'.static.FindConditionByDelegate(
//            AbilityTemplate.AbilityShooterConditions, IsExcludeConcealedCondition, true
//        );
//        if (i == INDEX_NONE) doLog("No matching condition found");
//   ...
//   static function bool IsExcludeConcealedCondition(X2Condition Condition) {
//       local X2Condition_UnitProperty UnitPropertyCondition;
//       UnitPropertyCondition = X2Condition_UnitProperty(Condition);
//       return (UnitPropertyCondition != none && UnitPropertyCondition.ExcludeConcealed);
//   }
//==============================================================================
static function int FindConditionByDelegate(
	const out array<X2Condition> ConditionArray, delegate<ConditionEvaluator> EvaluatorFn, optional bool bCheckTopOnly = true, optional bool bCheckStack = false
) {
	local int i;
	local X2Condition_CHConditionWrapper Wrapper;
	local X2Condition CurrentCondition;
    
	for (i = 0; i < ConditionArray.Length; i++) {
		CurrentCondition = ConditionArray[i];
		Wrapper = X2Condition_CHConditionWrapper(CurrentCondition);
        
		// Not a wrapper - check it directly
		if (Wrapper == none) {
			if (EvaluatorFn(CurrentCondition)) return i;
			continue;
		}
        
		// Check only the top condition, if applicable
		if (bCheckTopOnly) {
			if (EvaluatorFn(Wrapper.OuterConditionTop)) return i;
			continue;
		}
        
		// Check only immediate level (OuterCondition and InnerCondition), if applicable
		if (!bCheckStack) {
			if (EvaluatorFn(Wrapper.InnerCondition)) return i;
			if (EvaluatorFn(Wrapper.OuterCondition)) return i;
			continue;
		}
        
		// Check full wrapper stack - traverse all wrappers
		while (Wrapper != none) {
			// Check current wrapper's conditions
			if (EvaluatorFn(Wrapper.InnerCondition)) return i;
			if (EvaluatorFn(Wrapper.OuterCondition)) return i;
            
			// Move down the stack
			Wrapper = X2Condition_CHConditionWrapper(Wrapper.InnerCondition);
		}
	}
    
	return -1;
}

//==============================================================================
// GetTopCondition - Unwrap to the original vanilla condition
//
// Returns the top-level (likely vanilla) condition for property inspection.
// Optionally validates the chain by traversing it to ensure integrity.
//
// VALIDATION WARNING: Only works reliably if all wrappers are X2Condition_CHConditionWrapper.
// Unknown wrapper classes will cause validation to fail even if the chain is valid.
// Use bValidateChain=false (default) unless you control the entire wrapper environment.
//
// PARAMS:
//   Condition      - The condition to unwrap (may be wrapped or vanilla)
//   TopCondition   - OUT: The top condition (input if unwrapped, top if wrapped, none if broken)
//   bValidateChain - If true, traverse the chain to verify OuterConditionTop matches reality
//
// RETURNS: 
//   -1 - Validation failed (TopCondition = none) - chain may be broken OR contains unknown wrappers
//    0 - Not wrapped (TopCondition = input, vanilla condition)
//    1 - Wrapped and valid (TopCondition = unwrapped top)
//
// EXAMPLE (fast path - recommended):
//   local X2Condition TopCond;
//   if (class'X2Condition_CHConditionWrapper'.static.GetTopCondition(SomeCondition, TopCond) >= 0) {
//       UnitPropertyCondition = X2Condition_UnitProperty(TopCond);
//   }
//
// EXAMPLE (validation - use only during development):
//   local X2Condition TopCond;
//   local int Status;
//   Status = class'X2Condition_CHConditionWrapper'.static.GetTopCondition(SomeCondition, TopCond, true);
//   if (Status == -1) {
//       doLog("WARNING: Validation failed - chain broken OR unknown wrappers present");
//   }
//==============================================================================
static function int GetTopCondition(X2Condition Condition, out X2Condition TopCondition, optional bool bValidateChain) {
	local X2Condition_CHConditionWrapper Wrapper, CurrentWrapper;
	local X2Condition ActualTop;
    
	Wrapper = X2Condition_CHConditionWrapper(Condition);
    
	// Not wrapped - return input as-is
	if (Wrapper == none) {
		TopCondition = Condition;
		return 0;
	}
    
	// Fast path - trust OuterConditionTop (RECOMMENDED)
	if (!bValidateChain) {
		TopCondition = Wrapper.OuterConditionTop;
		return 1;
	}
    
	// Validation path - traverse the chain to find the actual top
	// WARNING: Only traverses X2Condition_CHConditionWrapper - stops at unknown wrapper classes
	CurrentWrapper = Wrapper;
	while (CurrentWrapper != none) {
		ActualTop = CurrentWrapper.OuterCondition;
		CurrentWrapper = X2Condition_CHConditionWrapper(CurrentWrapper.OuterCondition);
	}
    
	// Verify OuterConditionTop matches reality
	if (ActualTop != Wrapper.OuterConditionTop) {
		if (Wrapper.OuterConditionTop == none || ActualTop == none) {
			doLog("WARNING: Wrapper chain validation failed - OuterConditionTop or ActualTop is none!");
		} else {
			doLog("WARNING: Wrapper chain validation failed - OuterConditionTop mismatch! Expected:" @ Wrapper.OuterConditionTop.Class.Name @ "Actual:" @ ActualTop.Class.Name);
		}
		TopCondition = none;
		return -1;
	}
    
	TopCondition = ActualTop;
	return 1;
}

//==============================================================================
// GetWrapperDepth - Count how many wrappers are chained
//
// Returns the depth of the wrapper chain, with optional validation. Only counts
// X2Condition_CHConditionWrapper instances - stops at unknown wrapper classes.
//
// VALIDATION WARNING: See GetTopCondition() - validation is unreliable with unknown wrappers.
//
// PARAMS:
//   Condition      - The condition to measure
//   bValidateChain - If true, validates chain integrity before counting (unreliable)
//
// RETURNS: 
//   -1 - Validation failed (chain broken OR unknown wrappers present)
//    0 - Not wrapped (vanilla condition)
//   >0 - Number of X2Condition_CHConditionWrapper instances in the chain
//
// EXAMPLE:
//   local int Depth;
//   Depth = class'X2Condition_CHConditionWrapper'.static.GetWrapperDepth(SomeCondition);
//   if (Depth > 3) {
//      doLog("WARNING: Deep wrapper chain (" $ Depth $ ") - possible mod conflict");
//   }
//==============================================================================
static function int GetWrapperDepth(X2Condition Condition, optional bool bValidateChain) {
	local X2Condition TopCond;
	local X2Condition_CHConditionWrapper Wrapper;
	local int Status, Depth;
    
	// Optionally validate chain first
	if (bValidateChain) {
		Status = GetTopCondition(Condition, TopCond, true);
		if (Status == -1) return -1; // Validation failed
		if (Status == 0) return 0;   // Not wrapped
	}
    
	// Count X2Condition_CHConditionWrapper instances
	Depth = 0;
	Wrapper = X2Condition_CHConditionWrapper(Condition);
	while (Wrapper != none) {
		Depth++;
		Wrapper = X2Condition_CHConditionWrapper(Wrapper.OuterCondition);
	}
	return Depth;
}

//==============================================================================
// FindInnerConditionByClass - Search the chain for a specific mod's logic
//
// Traverses X2Condition_CHConditionWrapper instances looking for an inner condition
// matching the specified class. Stops at unknown wrapper classes.
//
// PARAMS:
//   Condition   - The condition to search (may be wrapped)
//   SearchClass - The class to search for
//
// RETURNS: The matching inner condition, or none if not found
//
// EXAMPLE:
//   if (class'X2Condition_CHConditionWrapper'.static.FindInnerConditionByClass(
//       AbilityTemplate.AbilityShooterConditions[i], 
//       RuntimeEvaluator
//   ) != none) {
//       doLog("AllowOverwatch logic already present - skipping");
//       return;
//   }
//==============================================================================
static function X2Condition FindInnerConditionByClass(X2Condition Condition, class<X2Condition> SearchClass) {
	local X2Condition_CHConditionWrapper Wrapper;
    
	Wrapper = X2Condition_CHConditionWrapper(Condition);
	while (Wrapper != none) {
		if (Wrapper.InnerCondition != none && Wrapper.InnerCondition.Class == SearchClass)
			return Wrapper.InnerCondition;
		Wrapper = X2Condition_CHConditionWrapper(Wrapper.OuterCondition);
	}
	return none;
}

//==============================================================================
// ReplaceInnerCondition - Hot-swap logic in an existing wrapper chain
//
// Finds and replaces an inner condition matching TargetClass with NewInner.
// Only searches X2Condition_CHConditionWrapper instances.
//
// PARAMS:
//   Condition   - The condition to search (may be wrapped)
//   TargetClass - The class of the inner condition to replace
//   NewInner    - The new condition to swap in
//
// RETURNS: true if replacement succeeded, false if TargetClass not found
//
// EXAMPLE:
//   class'X2Condition_CHConditionWrapper'.static.ReplaceInnerCondition(
//       AbilityTemplate.AbilityShooterConditions[i],
//       RuntimeEvaluator,
//       new class'YourMod_ModifiedAllowOverwatch'
//   );
//==============================================================================
static function bool ReplaceInnerCondition(X2Condition Condition, class<X2Condition> TargetClass, X2Condition NewInner) {
	local X2Condition_CHConditionWrapper Wrapper;
    
	// Null safety
	if (NewInner == none) {
		doLog("[ReplaceInnerCondition] ERROR: NewInner is none - aborting");
		return false;
	}
    
	Wrapper = X2Condition_CHConditionWrapper(Condition);
	while (Wrapper != none) {
		if (Wrapper.InnerCondition != none && Wrapper.InnerCondition.Class == TargetClass) {
			Wrapper.InnerCondition = NewInner;
			return true;
		}
		Wrapper = X2Condition_CHConditionWrapper(Wrapper.OuterCondition);
	}
	return false;
}

//==============================================================================
// DumpWrapperChain - Log the entire wrapper chain for debugging
//
// Outputs a formatted log showing every X2Condition_CHConditionWrapper and inner condition
// in the chain. Optionally validates and warns if broken (unreliable with unknown wrappers).
//
// PARAMS:
//   Condition      - The condition to dump
//   Label          - Optional label for context in logs
//   bValidateChain - If true, validates chain and warns if broken
//
// EXAMPLE:
//   class'X2Condition_CHConditionWrapper'.static.DumpWrapperChain(
//       AbilityTemplate.AbilityShooterConditions[i],
//       string(AbilityTemplate.DataName),
//       true
//   );
//==============================================================================
static function DumpWrapperChain(X2Condition Condition, optional string Label, optional bool bValidateChain) {
	local X2Condition_CHConditionWrapper Wrapper;
	local X2Condition TopCond;
	local int Depth, Status;
	local name TopName, InnerName;
    
	doLog("[DumpWrapperChain] === Wrapper Chain " $ (Label == "" ? "" : "for" @ Label) @ "===");
    
	Wrapper = X2Condition_CHConditionWrapper(Condition);
	if (Wrapper == none) {
		doLog("[DumpWrapperChain]  [NOT WRAPPED]" @ Condition.Class.Name);
		return;
	}
    
	// Optionally validate chain
	TopName = (Wrapper.OuterConditionTop == none) ? 'NONE' : Wrapper.OuterConditionTop.Class.Name; //avoid CTDs trying to get Class from none
	if (bValidateChain) {
		Status = GetTopCondition(Condition, TopCond, true);
		if (Status == -1) {
			doLog("[DumpWrapperChain]  [VALIDATION FAILED] - Chain broken OR unknown wrappers present");
		}
		doLog("[DumpWrapperChain]  TopCondition:" @ TopName @ (Status == -1 ? "(UNVERIFIED)" : "(VERIFIED)"));
	} else {
		doLog("[DumpWrapperChain]  TopCondition:" @ TopName @ "(UNVALIDATED)");
	}
    
	Depth = 0;
	while (Wrapper != none) {
		InnerName = (Wrapper.InnerCondition == none) ? 'NONE' : Wrapper.InnerCondition.Class.Name; //avoid CTDs trying to get Class from none
		doLog("[DumpWrapperChain]  Depth" @ Depth $ ":");
		doLog("[DumpWrapperChain]    Inner:" @ InnerName);
		Depth++;
		Wrapper = X2Condition_CHConditionWrapper(Wrapper.OuterCondition);
	}
    
	doLog("[DumpWrapperChain] === End Chain (traversed" @ Depth @ "X2Condition_CHConditionWrapper instances) ===");
}

//==============================================================================
// GetAPIVersion - Query the wrapper API version
//
// Returns the semantic version of this wrapper API. Use this to detect
// breaking changes or check compatibility with other mods.
//
// RETURNS: Version string in format "Major.Minor.Patch"
//
// EXAMPLE:
//   doLog("Using ConditionWrapper API version" @ 
//        class'X2Condition_CHConditionWrapper'.static.GetAPIVersion());
//==============================================================================
static function string GetAPIVersion() {
	return API_VERSION_MAJOR $ "." $ API_VERSION_MINOR $ "." $ API_VERSION_PATCH;
}

// Proxy function for reducing my ctrl+shift+f results for log statements
static function doLog(string message) {
	`log(message,,'X2Condition_CHConditionWrapper');
}

//==============================================================================
// CallMeetsCondition - Integration point with game logic
//==============================================================================
event name CallMeetsCondition(XComGameState_BaseObject kTarget) {
	local name InnerResult;
    
	// Check inner condition first (our new logic)
	if (bWrapMeetsCondition && InnerCondition != none) {
		InnerResult = InnerCondition.MeetsCondition(kTarget);
        
		// If inner explicitly allows (AA_Success) or denies (NOT AA_NotApplicable), use that. Else, fall through to outer.
		if (InnerResult == 'AA_Success' || InnerResult != 'AA_NotApplicable') return InnerResult;
	}
    
	// Use outer condition
	if (OuterCondition != none) return OuterCondition.MeetsCondition(kTarget);
    
	// No outer condition - fail safe
	return 'AA_Success';
}

//==============================================================================
// CallMeetsCondition - Integration point with game logic
//==============================================================================
function name CallAbilityMeetsCondition(XComGameState_Ability kAbility, XComGameState_BaseObject kTarget) {
	local name InnerResult;
    
	// Check inner condition first (our new logic)
	if (bWrapAbilityMeetsCondition && InnerCondition != none) {
		InnerResult = InnerCondition.AbilityMeetsCondition(kAbility, kTarget);
        
		// If inner explicitly allows (AA_Success) or denies (NOT AA_NotApplicable), use that. Else, fall through to outer.
		if (InnerResult == 'AA_Success' || InnerResult != 'AA_NotApplicable') return InnerResult;
	}
    
	// Use outer condition
	if (OuterCondition != none) return OuterCondition.AbilityMeetsCondition(kAbility, kTarget);
    
	// No outer condition - fail safe
	return 'AA_Success';
}

//==============================================================================
// CallMeetsCondition - Integration point with game logic
//==============================================================================
function name CallMeetsConditionWithSource(XComGameState_BaseObject kTarget, XComGameState_BaseObject kSource) {
	local name InnerResult;
    
	// Check inner condition first (our new logic)
	if (bWrapMeetsConditionWithSource && InnerCondition != none) {
		InnerResult = InnerCondition.MeetsConditionWithSource(kTarget, kSource);
        
		// If inner explicitly allows (AA_Success) or denies (NOT AA_NotApplicable), use that. Else, fall through to outer.
		if (InnerResult == 'AA_Success' || InnerResult != 'AA_NotApplicable') return InnerResult;
	}
    
	// Use outer condition
	if (OuterCondition != none) return OuterCondition.MeetsConditionWithSource(kTarget, kSource);
    
	// No outer condition - fail safe
	return 'AA_Success';
}

DefaultProperties
{
	bWrapMeetsCondition = true
	bWrapAbilityMeetsCondition = true
	bWrapMeetsConditionWithSource = true
}