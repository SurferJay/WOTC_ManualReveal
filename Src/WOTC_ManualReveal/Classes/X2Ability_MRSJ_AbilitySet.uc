// X2Ability_MRSJ_AbilitySet.uc
class X2Ability_MRSJ_AbilitySet extends X2Ability config(ManualReveal);

var config int  ManualReveal_HUDPriority,
			    ManualReveal_APCost,
			    SquadToggleOn_HUDPriority,
			    SquadToggleOff_HUDPriority,
			    UnitToggleOn_HUDPriority,
			    UnitToggleOff_HUDPriority;
var config bool ManualReveal_IsFreeAction;

static function array<X2DataTemplate> CreateTemplates() {
	local array<X2DataTemplate> Templates;
    
	Templates.AddItem(ManualReveal());
	Templates.Additem(SquadShootConcealed());
	Templates.AddItem(SquadShootRevealed());
	Templates.AddItem(UnitShootConcealed());
	Templates.AddItem(UnitShootRevealed());
	Templates.AddItem(ConcealedOverwatchPenalty());
    
	return Templates;
}

static function X2AbilityTemplate ManualReveal() {
	local X2AbilityTemplate                Template;
	local X2AbilityCost_ActionPoints       ActionPointCost;
	local X2Condition_UnitProperty         UnitPropertyCondition;
	local X2Condition_MRSJ_RuntimeEvaluator  RuntimeEvaluator;
	local X2Effect_BreakUnitConcealment    BreakConcealmentEffect;
    
	`CREATE_X2ABILITY_TEMPLATE(Template, 'MRSJ_ManualReveal');
    
	Template.bDontDisplayInAbilitySummary = true;
	Template.IconImage = "img:///UILibrary_ManualReveal.Ability_ManualReveal";
	Template.AbilitySourceName = 'eAbilitySource_Perk';
	Template.eAbilityIconBehaviorHUD = eAbilityIconBehavior_ShowIfAvailable;
	Template.Hostility = eHostility_Neutral;
	Template.ShotHUDPriority = default.ManualReveal_HUDPriority;
    
	Template.AbilityToHitCalc = default.DeadEye;
	Template.AbilityTargetStyle = default.SelfTarget;
	Template.AbilityTriggers.AddItem(default.PlayerInputTrigger);
    
	// Configure action point cost from config
	ActionPointCost = new class'X2AbilityCost_ActionPoints';
	ActionPointCost.iNumPoints = default.ManualReveal_APCost;
	ActionPointCost.bFreeCost = default.ManualReveal_IsFreeAction;
	Template.AbilityCosts.AddItem(ActionPointCost);
    
	Template.AbilityShooterConditions.AddItem(default.LivingShooterProperty);
	UnitPropertyCondition = new class'X2Condition_UnitProperty';
	UnitPropertyCondition.ExcludeDead = true;
	Template.AbilityShooterConditions.AddItem(UnitPropertyCondition);

	// Hide if ability disabled
	RuntimeEvaluator = class'X2Condition_MRSJ_RuntimeEvaluator'.static.CreateBlocker("ManualReveal.AbilityEnabled");
	RuntimeEvaluator.AddBoolCheck(`Utils.IsManualRevealAbilityEnabled, false); // block if option is disabled
	Template.AbilityShooterConditions.AddItem(RuntimeEvaluator);
	
	// Hide if the unit is revealed
	RuntimeEvaluator = class'X2Condition_MRSJ_RuntimeEvaluator'.static.CreateBlocker("ManualReveal.UnitRevealed");
	RuntimeEvaluator.AddUnitCheck(`Utils.IsUnitConcealed                     , false); //block if unit is revealed
	RuntimeEvaluator.AddBoolCheck(`Utils.IsManualRevealHidingWhenUnitRevealed, true ); // AND the option is enabled
	Template.AbilityShooterConditions.AddItem(RuntimeEvaluator);

	// Only show for StayConcealed units, if applicable
	RuntimeEvaluator = class'X2Condition_MRSJ_RuntimeEvaluator'.static.CreateBlocker("ManualReveal.StayConcealed");
	RuntimeEvaluator.AddUnitCheck(`Utils.IsStayConcealedUnitSimple            , false); // block if the unit is not SC
	RuntimeEvaluator.AddBoolCheck(`Utils.IsManualRevealLimitingToStayConcealed, true ); // AND the option is enabled
	Template.AbilityShooterConditions.AddItem(RuntimeEvaluator);

	// Only show if squad is concealed, if applicable
	RuntimeEvaluator = class'X2Condition_MRSJ_RuntimeEvaluator'.static.CreateBlocker("ManualReveal.SquadConcealed");
	RuntimeEvaluator.AddUnitCheck(`Utils.IsSquadConcealed                     , false); // block if the squad is revealed
	RuntimeEvaluator.AddBoolCheck(`Utils.IsManualRevealHidingWhenSquadRevealed, true ); // AND the option is enabled
	Template.AbilityShooterConditions.AddItem(RuntimeEvaluator);
    
	// Break unit's concealment when used
	BreakConcealmentEffect = new class'X2Effect_BreakUnitConcealment';
	Template.AddShooterEffect(BreakConcealmentEffect);
    
	// Use custom targeting method for conditional prompt
	Template.TargetingMethod = class'X2TargetingMethod_MRSJ_ConfirmReveal';
    
	Template.bSkipFireAction = true;
	Template.BuildNewGameStateFn = TypicalAbility_BuildGameState;
	Template.BuildVisualizationFn = TypicalAbility_BuildVisualization;
    
	return Template;
}

// Enable Squad Concealed Overwatch
static function X2AbilityTemplate SquadShootConcealed() {
	local X2AbilityTemplate                 Template;
	local X2AbilityCost_ActionPoints        ActionPointCost;
	local X2Condition_MRSJ_RuntimeEvaluator   RuntimeEvaluator;
	local X2Effect_MRSJ_SetSquadToggleState SetEffect;
    
	`CREATE_X2ABILITY_TEMPLATE(Template, 'MRSJ_SquadShootConcealed');
    
	Template.bDontDisplayInAbilitySummary = true;
	Template.IconImage = "img:///UILibrary_ManualReveal.Ability_OverwatchConcealed";
	Template.AbilitySourceName = 'eAbilitySource_Perk';
	Template.eAbilityIconBehaviorHUD = eAbilityIconBehavior_ShowIfAvailable;
	Template.Hostility = eHostility_Neutral;
	Template.ShotHUDPriority = default.SquadToggleOn_HUDPriority;
    
	Template.AbilityToHitCalc = default.DeadEye;
	Template.AbilityTargetStyle = default.SelfTarget;
	Template.AbilityTriggers.AddItem(default.PlayerInputTrigger);
    
	ActionPointCost = new class'X2AbilityCost_ActionPoints';
	ActionPointCost.iNumPoints = 1;
	ActionPointCost.bFreeCost = true;
	Template.AbilityCosts.AddItem(ActionPointCost);

	// Hide if ability disabled
	RuntimeEvaluator = class'X2Condition_MRSJ_RuntimeEvaluator'.static.CreateBlocker("SquadToggleA.AbilityEnabled");
	RuntimeEvaluator.AddBoolCheck  (`Utils.IsSquadToggleAbilitiesEnabled, false); // block if option is disabled
	Template.AbilityShooterConditions.AddItem(RuntimeEvaluator);

	// Only show if squad is concealed, if applicable
	RuntimeEvaluator = class'X2Condition_MRSJ_RuntimeEvaluator'.static.CreateBlocker("SquadToggleA.SquadConcealed");
	RuntimeEvaluator.AddUnitCheck(`Utils.IsSquadConcealed                    , false); // if the squad is revealed
	RuntimeEvaluator.AddBoolCheck(`Utils.IsSquadToggleHidingWhenSquadRevealed, true ); // and the option is enabled
	Template.AbilityShooterConditions.AddItem(RuntimeEvaluator);                       // block the ability (bIsEnabler=false)
    
	// Only available when squad toggle is disabled (value = 0 or doesn't exist)
	RuntimeEvaluator = class'X2Condition_MRSJ_RuntimeEvaluator'.static.CreateBlocker("SquadToggleA.SquadToggleState");
	RuntimeEvaluator.AddBoolCheck(`Utils.IsSquadToggleEnabled, true); // block if the toggle is enabled
	Template.AbilityShooterConditions.AddItem(RuntimeEvaluator);
    
	// Set the value to 1 for all squad members
	SetEffect = new class'X2Effect_MRSJ_SetSquadToggleState';
	SetEffect.NewValueToSet = 1;
	Template.AddShooterEffect(SetEffect);
    
	Template.bSkipFireAction = true;
	Template.bShowActivation = true;
	Template.BuildNewGameStateFn = TypicalAbility_BuildGameState;
	Template.BuildVisualizationFn = TypicalAbility_BuildVisualization;
    
	return Template;
}

// Disable Squad Concealed Overwatch
static function X2AbilityTemplate SquadShootRevealed() {
	local X2AbilityTemplate                 Template;
	local X2AbilityCost_ActionPoints        ActionPointCost;
	local X2Condition_MRSJ_RuntimeEvaluator   RuntimeEvaluator;
	local X2Effect_MRSJ_SetSquadToggleState SetEffect;
    
	`CREATE_X2ABILITY_TEMPLATE(Template, 'MRSJ_SquadShootRevealed');
    
	Template.bDontDisplayInAbilitySummary = true;
	Template.IconImage = "img:///UILibrary_ManualReveal.Ability_OverwatchRevealed";
	Template.AbilitySourceName = 'eAbilitySource_Perk';
	Template.eAbilityIconBehaviorHUD = eAbilityIconBehavior_ShowIfAvailable;
	Template.Hostility = eHostility_Neutral;
	Template.ShotHUDPriority = default.SquadToggleOff_HUDPriority;
    
	Template.AbilityToHitCalc = default.DeadEye;
	Template.AbilityTargetStyle = default.SelfTarget;
	Template.AbilityTriggers.AddItem(default.PlayerInputTrigger);
    
	ActionPointCost = new class'X2AbilityCost_ActionPoints';
	ActionPointCost.iNumPoints = 1;
	ActionPointCost.bFreeCost = true;
	Template.AbilityCosts.AddItem(ActionPointCost);

	// Hide if ability disabled
	RuntimeEvaluator = class'X2Condition_MRSJ_RuntimeEvaluator'.static.CreateBlocker("SquadToggleB.AbilityEnabled");
	RuntimeEvaluator.AddBoolCheck  (`Utils.IsSquadToggleAbilitiesEnabled, false); // block if option is disabled
	Template.AbilityShooterConditions.AddItem(RuntimeEvaluator);

	// Only show if squad is concealed, if applicable
	RuntimeEvaluator = class'X2Condition_MRSJ_RuntimeEvaluator'.static.CreateBlocker("SquadToggleB.SquadConcealed");
	RuntimeEvaluator.AddUnitCheck(`Utils.IsSquadConcealed                    , false); // if the squad is revealed
	RuntimeEvaluator.AddBoolCheck(`Utils.IsSquadToggleHidingWhenSquadRevealed, true ); // and the option is enabled
	Template.AbilityShooterConditions.AddItem(RuntimeEvaluator);                       // block the ability (bIsEnabler=false)
    
	// Only available when squad toggle is enabled (value = 1)
	RuntimeEvaluator = class'X2Condition_MRSJ_RuntimeEvaluator'.static.CreateBlocker("SquadToggleB.SquadToggleState");
	RuntimeEvaluator.AddBoolCheck(`Utils.IsSquadToggleEnabled, false); // block if the toggle is disabled
	Template.AbilityShooterConditions.AddItem(RuntimeEvaluator);
    
	// Set the value to 0 for all squad members
	SetEffect = new class'X2Effect_MRSJ_SetSquadToggleState';
	SetEffect.NewValueToSet = 0;
	Template.AddShooterEffect(SetEffect);
    
	Template.bSkipFireAction = true;
	Template.bShowActivation = true;
	Template.BuildNewGameStateFn = TypicalAbility_BuildGameState;
	Template.BuildVisualizationFn = TypicalAbility_BuildVisualization;
    
	return Template;
}

// Specify unit concealed overwatch
static function X2AbilityTemplate UnitShootConcealed() {
	local X2AbilityTemplate               Template;
	local X2AbilityCost_ActionPoints      ActionPointCost;
	local X2Condition_UnitProperty        UnitPropertyCondition;
	local X2Condition_MRSJ_RuntimeEvaluator RuntimeEvaluator;
	local X2Condition_UnitValue           ValueCondition;
	local X2Effect_SetUnitValue           UnitValueEffect;
    
	`CREATE_X2ABILITY_TEMPLATE(Template, 'MRSJ_UnitShootConcealed');
    
	Template.bDontDisplayInAbilitySummary = true;
	Template.IconImage = "img:///UILibrary_ManualReveal.Ability_OverwatchConcealed";
	Template.AbilitySourceName = 'eAbilitySource_Perk';
	Template.eAbilityIconBehaviorHUD = eAbilityIconBehavior_ShowIfAvailable;
	Template.Hostility = eHostility_Neutral;
	Template.ShotHUDPriority = default.UnitToggleOn_HUDPriority;
    
	Template.AbilityToHitCalc = default.DeadEye;
	Template.AbilityTargetStyle = default.SelfTarget;
	Template.AbilityTriggers.AddItem(default.PlayerInputTrigger);
    
	ActionPointCost = new class'X2AbilityCost_ActionPoints';
	ActionPointCost.iNumPoints = 1;
	ActionPointCost.bFreeCost = true;
	Template.AbilityCosts.AddItem(ActionPointCost);
	
	Template.AbilityShooterConditions.AddItem(default.LivingShooterProperty);
	UnitPropertyCondition = new class'X2Condition_UnitProperty';
	UnitPropertyCondition.ExcludeDead = true;
	Template.AbilityShooterConditions.AddItem(UnitPropertyCondition);

	// Hide if ability disabled
	RuntimeEvaluator = class'X2Condition_MRSJ_RuntimeEvaluator'.static.CreateBlocker("UnitToggleA.AbilityEnabled");
	RuntimeEvaluator.AddBoolCheck  (`Utils.IsUnitToggleAbilitiesEnabled, false); // block if option is disabled
	Template.AbilityShooterConditions.AddItem(RuntimeEvaluator);
    
    // Only show for StayConcealed units, if applicable
	RuntimeEvaluator = class'X2Condition_MRSJ_RuntimeEvaluator'.static.CreateBlocker("UnitToggleA.StayConcealed");
    RuntimeEvaluator.AddUnitCheck(`Utils.IsStayConcealedUnitSimple          , false); // Block if NOT StayConcealed
    RuntimeEvaluator.AddBoolCheck(`Utils.IsUnitToggleLimitingToStayConcealed, true ); // AND option enabled
    Template.AbilityShooterConditions.AddItem(RuntimeEvaluator);
    
    // Hide when unit is revealed, if applicable
	RuntimeEvaluator = class'X2Condition_MRSJ_RuntimeEvaluator'.static.CreateBlocker("UnitToggleA.UnitRevealed");
    RuntimeEvaluator.AddUnitCheck(`Utils.IsUnitConcealed                   , false); // Block if revealed
    RuntimeEvaluator.AddBoolCheck(`Utils.IsUnitToggleHidingWhenUnitRevealed, true ); // AND option enabled
    Template.AbilityShooterConditions.AddItem(RuntimeEvaluator);
    
    // Hide if squad toggle is active (unless unit trumps squad)
	RuntimeEvaluator = class'X2Condition_MRSJ_RuntimeEvaluator'.static.CreateBlocker("UnitToggleA.SquadToggle");
	RuntimeEvaluator.AddBoolCheck(`Utils.IsSquadToggleEnabled           , true ); // Block if squad toggle ON
	RuntimeEvaluator.AddBoolCheck(`Utils.IsUnitToggleTrumpingSquadToggle, false); // AND unit doesn't trump
    Template.AbilityShooterConditions.AddItem(RuntimeEvaluator);
    
	// Only available when unit has the unit toggle disabled
	ValueCondition = new class'X2Condition_UnitValue';
	ValueCondition.AddCheckValue(`UnitToggleTag, 0, eCheck_Exact);
	Template.AbilityShooterConditions.AddItem(ValueCondition);
    
	// Set UnitValue to mark willing to participate
	UnitValueEffect = new class'X2Effect_SetUnitValue';
	UnitValueEffect.UnitName = `UnitToggleTag;
	UnitValueEffect.NewValueToSet = 1;
	UnitValueEffect.CleanupType = `Utils.IsUnitTogglePersisting() ? eCleanup_Never : eCleanup_BeginTactical;
	Template.AddShooterEffect(UnitValueEffect);
    
	Template.bSkipFireAction = true;
	Template.bShowActivation = true;
	Template.BuildNewGameStateFn = TypicalAbility_BuildGameState;
	Template.BuildVisualizationFn = TypicalAbility_BuildVisualization;
    
	return Template;
}

// Specify unit revealed overwatch
static function X2AbilityTemplate UnitShootRevealed() {
	local X2AbilityTemplate               Template;
	local X2AbilityCost_ActionPoints      ActionPointCost;
	local X2Condition_UnitProperty        UnitPropertyCondition;
	local X2Condition_MRSJ_RuntimeEvaluator RuntimeEvaluator;
	local X2Condition_UnitValue           ValueCondition;
	local X2Effect_SetUnitValue           UnitValueEffect;
    
	`CREATE_X2ABILITY_TEMPLATE(Template, 'MRSJ_UnitShootRevealed');
    
	Template.bDontDisplayInAbilitySummary = true;
	Template.IconImage = "img:///UILibrary_ManualReveal.Ability_OverwatchRevealed";
	Template.AbilitySourceName = 'eAbilitySource_Perk';
	Template.eAbilityIconBehaviorHUD = eAbilityIconBehavior_ShowIfAvailable;
	Template.Hostility = eHostility_Neutral;
	Template.ShotHUDPriority = default.UnitToggleOff_HUDPriority;
    
	Template.AbilityToHitCalc = default.DeadEye;
	Template.AbilityTargetStyle = default.SelfTarget;
	Template.AbilityTriggers.AddItem(default.PlayerInputTrigger);
    
	ActionPointCost = new class'X2AbilityCost_ActionPoints';
	ActionPointCost.iNumPoints = 1;
	ActionPointCost.bFreeCost = true;
	Template.AbilityCosts.AddItem(ActionPointCost);
	
	Template.AbilityShooterConditions.AddItem(default.LivingShooterProperty);
	UnitPropertyCondition = new class'X2Condition_UnitProperty';
	UnitPropertyCondition.ExcludeDead = true;
	Template.AbilityShooterConditions.AddItem(UnitPropertyCondition);

	// Hide if ability disabled
	RuntimeEvaluator = class'X2Condition_MRSJ_RuntimeEvaluator'.static.CreateBlocker("UnitToggleB.AbilityEnabled");
	RuntimeEvaluator.AddBoolCheck  (`Utils.IsUnitToggleAbilitiesEnabled, false); // block if option is disabled
	Template.AbilityShooterConditions.AddItem(RuntimeEvaluator);
    
    // Only show for StayConcealed units, if applicable
	RuntimeEvaluator = class'X2Condition_MRSJ_RuntimeEvaluator'.static.CreateBlocker("UnitToggleB.StayConcealed");
    RuntimeEvaluator.AddUnitCheck(`Utils.IsStayConcealedUnitSimple          , false); // Block if NOT StayConcealed
    RuntimeEvaluator.AddBoolCheck(`Utils.IsUnitToggleLimitingToStayConcealed, true ); // AND option enabled
    Template.AbilityShooterConditions.AddItem(RuntimeEvaluator);
    
    // Only show when unit is concealed, if applicable
	RuntimeEvaluator = class'X2Condition_MRSJ_RuntimeEvaluator'.static.CreateBlocker("UnitToggleB.UnitRevealed");
    RuntimeEvaluator.AddUnitCheck(`Utils.IsUnitConcealed                   , false); // Block if revealed
    RuntimeEvaluator.AddBoolCheck(`Utils.IsUnitToggleHidingWhenUnitRevealed, true ); // AND option enabled
    Template.AbilityShooterConditions.AddItem(RuntimeEvaluator);
    
    // Hide if squad toggle is active (unless unit trumps squad)
	RuntimeEvaluator = class'X2Condition_MRSJ_RuntimeEvaluator'.static.CreateBlocker("UnitToggleB.SquadToggle");
	RuntimeEvaluator.AddBoolCheck(`Utils.IsSquadToggleEnabled           , true ); // Block if squad toggle ON
	RuntimeEvaluator.AddBoolCheck(`Utils.IsUnitToggleTrumpingSquadToggle, false); // AND unit doesn't trump
    Template.AbilityShooterConditions.AddItem(RuntimeEvaluator);
    
	// Only available when unit has unit toggle enabled
	ValueCondition = new class'X2Condition_UnitValue';
	ValueCondition.AddCheckValue(`UnitToggleTag, 1, eCheck_Exact);
	Template.AbilityShooterConditions.AddItem(ValueCondition);
    
	// Clear the UnitValue
	UnitValueEffect = new class'X2Effect_SetUnitValue';
	UnitValueEffect.UnitName = `UnitToggleTag;
	UnitValueEffect.NewValueToSet = 0;
	UnitValueEffect.CleanupType = `Utils.IsUnitTogglePersisting() ? eCleanup_Never : eCleanup_BeginTactical;
	Template.AddShooterEffect(UnitValueEffect);
    
	Template.bSkipFireAction = true;
	Template.bShowActivation = true;
	Template.BuildNewGameStateFn = TypicalAbility_BuildGameState;
	Template.BuildVisualizationFn = TypicalAbility_BuildVisualization;
    
	return Template;
}

// Persistent effect for applying concealed overwatch toggle when applicable
static function X2AbilityTemplate ConcealedOverwatchPenalty() {
	local X2AbilityTemplate                       Template;
	local X2Effect_MRSJ_ConcealedOverwatchPenalty PenaltyEffect;
    
	`CREATE_X2ABILITY_TEMPLATE(Template, 'MRSJ_ConcealedOverwatchPenalty');
    
	Template.IconImage = "img:///UILibrary_PerkIcons.UIPerk_overwatch";
	Template.AbilitySourceName = 'eAbilitySource_Perk';
	Template.eAbilityIconBehaviorHUD = eAbilityIconBehavior_NeverShow;
	Template.Hostility = eHostility_Neutral;
	Template.bDisplayInUITacticalText = false;
	Template.bDisplayInUITooltip = false;
	Template.bDontDisplayInAbilitySummary = true;
    
	Template.AbilityToHitCalc = default.DeadEye;
	Template.AbilityTargetStyle = default.SelfTarget;
	Template.AbilityTriggers.AddItem(default.UnitPostBeginPlayTrigger);
    
	// Passive effect that modifies toggled concealed overwatch shots
	PenaltyEffect = new class'X2Effect_MRSJ_ConcealedOverwatchPenalty';
	PenaltyEffect.BuildPersistentEffect(1, true, false, false);
	PenaltyEffect.SetDisplayInfo(ePerkBuff_Passive, "", "", "", false);
	Template.AddTargetEffect(PenaltyEffect);
    
	Template.BuildNewGameStateFn = TypicalAbility_BuildGameState;
    
	return Template;
}