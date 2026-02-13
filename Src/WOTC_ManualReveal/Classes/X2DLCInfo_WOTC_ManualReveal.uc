// X2DLCInfo_WOTC_ManualReveal.uc
class X2DLCInfo_WOTC_ManualReveal extends X2DownloadableContentInfo config(OverwatchAbilitiesToPatch);

var config array<name> StandardAbilitiesBlacklist;
var config array<name> IrregularAbilitiesList;
var config array<name> UnconcealedAbilitiesList;
var config bool        bLogOverwatchPatchResults;

static event OnPreCreateTemplates() {
	`Utils.EnsureMCMSeededFromAuthorDefaults();
}

static event OnPostTemplatesCreated() {
	GrantManualReveal();
	if (`Utils.GetConflictingMods() != "") {
		`Utils.Log("[X2DLCInfo.OPTC] WARNING: Skipping all overwatch toggles and patching, conflicting mods are present",true);
		return;
	}
	GrantUnitOverwatchToggles();
	GrantSquadOverwatchToggles();
	WrapReactionFireAbilities();
	GrantConcealedOverwatchPenalty();
}

static final private function GrantManualReveal() {
	local X2CharacterTemplateManager CharacterTemplateManager;
	local X2DataTemplate             DataTemplate, DiffDataTemplate;
	local array<X2DataTemplate>      DataTemplates;
	local X2CharacterTemplate        CharacterTemplate;

	CharacterTemplateManager = class'X2CharacterTemplateManager'.static.GetCharacterTemplateManager();
	foreach CharacterTemplateManager.IterateTemplates(DataTemplate, None) {
		CharacterTemplateManager.FindDataTemplateAllDifficulties(DataTemplate.DataName, DataTemplates);
		foreach DataTemplates(DiffDataTemplate) {
			CharacterTemplate = X2CharacterTemplate(DiffDataTemplate);
			if (CharacterTemplate == none || !CharacterTemplate.bIsSoldier) continue;
			
			// Add manual reveal ability
			CharacterTemplate.Abilities.AddItem('MRSJ_ManualReveal');
		}
	}

	`Utils.Log("[X2DLCInfo.OPTC.GrantManualReveal] Granted MRSJ_ManualReveal to all soldier character templates.",true);
}

static final private function GrantUnitOverwatchToggles() {
	local X2CharacterTemplateManager        CharacterTemplateManager;
	local X2DataTemplate                    DataTemplate, DiffDataTemplate;
	local array<X2DataTemplate>             DataTemplates;
	local X2CharacterTemplate               CharacterTemplate;

	CharacterTemplateManager = class'X2CharacterTemplateManager'.static.GetCharacterTemplateManager();
	foreach CharacterTemplateManager.IterateTemplates(DataTemplate, None) {
		CharacterTemplateManager.FindDataTemplateAllDifficulties(DataTemplate.DataName, DataTemplates);
		foreach DataTemplates(DiffDataTemplate) {
			CharacterTemplate = X2CharacterTemplate(DiffDataTemplate);
			if (CharacterTemplate == none || !CharacterTemplate.bIsSoldier) continue;
			
			// Add phantom overwatch abilities
			CharacterTemplate.Abilities.Additem('MRSJ_UnitShootConcealed');
			CharacterTemplate.Abilities.Additem('MRSJ_UnitShootRevealed');
		}
	}

	`Utils.Log("[X2DLCInfo.OPTC.GrantUnitOverwatchToggles] Granted MRSJ_UnitShoot[Concealed/Revealed] to all soldier character templates.",true);
}

static final private function GrantSquadOverwatchToggles() {
	local X2CharacterTemplateManager        CharacterTemplateManager;
	local X2DataTemplate                    DataTemplate, DiffDataTemplate;
	local array<X2DataTemplate>             DataTemplates;
	local X2CharacterTemplate               CharacterTemplate;

	CharacterTemplateManager = class'X2CharacterTemplateManager'.static.GetCharacterTemplateManager();
	foreach CharacterTemplateManager.IterateTemplates(DataTemplate, None) {
		CharacterTemplateManager.FindDataTemplateAllDifficulties(DataTemplate.DataName, DataTemplates);
		foreach DataTemplates(DiffDataTemplate) {
			CharacterTemplate = X2CharacterTemplate(DiffDataTemplate);
			if (CharacterTemplate == none || !CharacterTemplate.bIsSoldier) continue;
			
			// Add phantom overwatch abilities
			CharacterTemplate.Abilities.Additem('MRSJ_SquadShootConcealed');
			CharacterTemplate.Abilities.Additem('MRSJ_SquadShootRevealed');
		}
	}

	`Utils.Log("[X2DLCInfo.OPTC.GrantSquadOverwatchToggles] Granted MRSJ_SquadShoot[Concealed/Revealed] to all soldier character templates.",true);
}

// Wrap vanilla & mod-added overwatch abilities (filter criteria credit: Divine Lucubration & Zelfana)
static final private function WrapReactionFireAbilities() {
	local X2AbilityTemplateManager       AbilityTemplateManager;
	local X2DataTemplate                 DataTemplate;
	local X2AbilityTemplate              AbilityTemplate;
	local X2AbilityToHitCalc_StandardAim StandardAim;
	local bool                           bIsReactionFire, bIsUnconcealed, bIsBlacklisted, bIsIrregular;
	local int                            WrapState, SuccessCount, ErrorCount, SkipCount, IgnoreCount, BlacklistCount;
    
	AbilityTemplateManager = class'X2AbilityTemplateManager'.static.GetAbilityTemplateManager();
	if (AbilityTemplateManager == none) {
		`Utils.Log("[X2DLCInfo.OPTC.WrapReactionFireAbilities] ERROR: Could not get AbilityTemplateManager");
		return;
	}
    
	`Utils.Log("[X2DLCInfo.OPTC.WrapReactionFireAbilities] Starting ability patching...");
    
	foreach AbilityTemplateManager.IterateTemplates(DataTemplate, none) {
		AbilityTemplate = X2AbilityTemplate(DataTemplate);
		if (AbilityTemplate == none) continue;
        
		// Determine if this is a reaction fire ability
		StandardAim = X2AbilityToHitCalc_StandardAim(AbilityTemplate.AbilityToHitCalc);
		bIsReactionFire = (StandardAim != none && StandardAim.bReactionFire);
        
		// Check if it's a blacklisted bIsReactionFire ability
		bIsBlacklisted = (default.StandardAbilitiesBlacklist.Find(AbilityTemplate.DataName) != INDEX_NONE);
		if (bIsBlacklisted) {
			BlacklistCount++;
			`Utils.Log("[X2DLCInfo.OPTC.WrapReactionFireAbilities] BLACKLIST:" @ AbilityTemplate.DataName);
			continue;
		}

		// Check if it doesn't require concealment
		bIsUnconcealed = (default.UnconcealedAbilitiesList.Find(AbilityTemplate.DataName) != INDEX_NONE);
		if (bIsUnconcealed) {
			IgnoreCount++;
			`Utils.Log("[X2DLCInfo.OPTC.WrapReactionFireAbilities] IGNORE:" @ AbilityTemplate.DataName @ "- known to not require concealment");
			continue;
		}
        
		// Check if it's in the irregular list
		bIsIrregular = (default.IrregularAbilitiesList.Find(AbilityTemplate.DataName) != INDEX_NONE);
        
		// Decide if we should process this ability
		if (!bIsReactionFire && !bIsIrregular) continue; //~4,200 for me
        
		// Attempt to wrap the ability
		WrapState = WrapAbilityExcludeConcealed(AbilityTemplate);
		if (WrapState == 1) {
			SuccessCount++;
			`Utils.Log("[X2DLCInfo.OPTC.WrapReactionFireAbilities] SUCCESS:" @ AbilityTemplate.DataName);
		} else if (WrapState == -1) {
			ErrorCount++;
			`Utils.Log("[X2DLCInfo.OPTC.WrapReactionFireAbilities] ERROR:" @ AbilityTemplate.DataName @ "- failed to wrap ExcludeConcealed condition");
		} else {
			SkipCount++;
			`Utils.Log("[X2DLCInfo.OPTC.WrapReactionFireAbilities] FAILED:" @ AbilityTemplate.DataName @ "- no ExcludeConcealed condition found");
		}
	}
    
	`Utils.Log("[X2DLCInfo.OPTC.WrapReactionFireAbilities] Complete. Patched:" @ SuccessCount @ "/ Errors:" @ ErrorCount @ "/ Skipped:" @ SkipCount @ "/ Ignored:" @ IgnoreCount @ "/ Blacklisted:" @ BlacklistCount,true);
}

static final private function int WrapAbilityExcludeConcealed(X2AbilityTemplate AbilityTemplate) {
	local X2Condition_MRSJ_RuntimeEvaluator RuntimeEvaluator;
	local int                             WrappedIndex;
	
	RuntimeEvaluator = class'X2Condition_MRSJ_RuntimeEvaluator'.static.CreateBlocker(AbilityTemplate.DataName @ ".ExcludeConcealed");
    RuntimeEvaluator.AddUnitCheck(`Utils.ShouldAllowConcealedOverwatch, false); // Block if NOT allowing
    RuntimeEvaluator.SetFailureCode('AA_NotApplicable');                        // Convert block to skip (deferral)
    
	// Find and wrap the ExcludeConcealed condition (WrapConditionByDelegate only checks original condition, by default(can set two optional bools, take a look))
	WrappedIndex = class'X2Condition_CHConditionWrapper'.static.WrapConditionByDelegate(
		AbilityTemplate.AbilityShooterConditions, // The conditions array to filter through
		IsExcludeConcealedCondition,              // Our delegate filter function for identifying the target condition (returns first match)
		RuntimeEvaluator,                         // The new X2Condition to wrap the filtered condition with
	);
    
	// Matching condition not found
	if (WrappedIndex == -1) return 0; 

	// API-reported error
	if (WrappedIndex == -2) {
		`Utils.Log("[X2DLCInfo.OPTC.WrapAbilityExcludeConcealed] [ERROR] API ERROR CODE: -2 (" $ string(AbilityTemplate.DataName) $ ")", true);
		return -1;
	}
    
	// Verify wrap succeeded (should be a wrapper now)
	if (X2Condition_CHConditionWrapper(AbilityTemplate.AbilityShooterConditions[WrappedIndex]) == none) {
		`Utils.Log("[X2DLCInfo.OPTC.WrapAbilityExcludeConcealed] [ERROR] API wrap validation failed for" @ string(AbilityTemplate.DataName), true);
		return -1; // Found but wrap failed
	}
    
	// Add flyover visualization effect
	AbilityTemplate.AddShooterEffect(new class'X2Effect_MRSJ_ConcealedOverwatchNotify');
    
	return 1; // Success
}


static function bool IsExcludeConcealedCondition(X2Condition Condition) {
	local X2Condition_UnitProperty UnitPropertyCondition;

	UnitPropertyCondition = X2Condition_UnitProperty(Condition);
	return (UnitPropertyCondition != none && UnitPropertyCondition.ExcludeConcealed);
}

static final private function GrantConcealedOverwatchPenalty() {
	local X2CharacterTemplateManager        CharacterTemplateManager;
	local X2DataTemplate                    DataTemplate, DiffDataTemplate;
	local array<X2DataTemplate>             DataTemplates;
	local X2CharacterTemplate               CharacterTemplate;

	CharacterTemplateManager = class'X2CharacterTemplateManager'.static.GetCharacterTemplateManager();
	foreach CharacterTemplateManager.IterateTemplates(DataTemplate, None) {
		CharacterTemplateManager.FindDataTemplateAllDifficulties(DataTemplate.DataName, DataTemplates);
		foreach DataTemplates(DiffDataTemplate) {
			CharacterTemplate = X2CharacterTemplate(DiffDataTemplate);
			if (CharacterTemplate == none || !CharacterTemplate.bIsSoldier) continue;
			
			// Add concealed overwatch penalty ability
			CharacterTemplate.Abilities.Additem('MRSJ_ConcealedOverwatchPenalty');
		}
	}

	`Utils.Log("[X2DLCInfo.OPTC.GrantConcealedOverwatchPenalty] Granted MRSJ_ConcealedOverwatchPenalty to all soldier character templates.",true);
}

// CHL Ability Tag expansion fn (FYI: Ability localizations with <Ability:SomeTag> send their SomeTags here as "Token"s for us to replace the <> tag with.)
static function bool AbilityTagExpandHandler_CH(string Token, out string OutString, Object ParseObj, Object StrategyParseOb, XComGameState GameState) {
	return `Utils.AbilityTagExpandHandler_CHProxy(Token, OutString, ParseObj, StrategyParseOb, GameState);
}

// Ensure squad toggle exists (start of campaign)
static event InstallNewCampaign(XComGameState StartState) {
	class'XComGameState_MRSJ_SquadToggle'.static.GetOrCreateToggle(,StartState);
}

// Ensure squad toggle exists (loading a save w/the mod for the first time)
static event OnLoadedSavedGame() {
	class'XComGameState_MRSJ_SquadToggle'.static.GetOrCreateToggle();
}

// Ensure squad toggle exists (loading a save with the mod, requires CHL)
static event OnLoadedSavedGameWithDLCExisting() {
	class'XComGameState_MRSJ_SquadToggle'.static.GetOrCreateToggle();
}

// Reset squad toggle to default @ mission start if not persistent
static event OnPreMission(XComGameState StartGameState, XComGameState_MissionSite MissionState) {
	class'XComGameState_MRSJ_SquadToggle'.static.SetToggle(`Utils.GetSquadToggleDefaultStateIndex(), StartGameState, true);
}

// Console command: MRSJEnableConditionLogs 0|1|""
exec function MRSJEnableConditionLogs(optional string Mode) {
	class'X2Condition_MRSJ_RuntimeEvaluator'.static.EnableLoggingMaster(Mode == "" ? !class'X2Condition_MRSJ_RuntimeEvaluator'.static.IsLoggingMaster() : Mode == "1");
	class'Helpers'.static.OutputMsg("X2Condition_MRSJ_RuntimeEvaluator: Debug logging set to" @ string(class'X2Condition_MRSJ_RuntimeEvaluator'.static.IsLoggingMaster()));
}