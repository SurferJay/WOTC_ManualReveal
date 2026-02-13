// X2EventListener_ManualReveal.uc
class X2EventListener_ManualReveal extends X2EventListener;

static function array<X2DataTemplate> CreateTemplates() {
	local array<X2DataTemplate> Templates;
    
	Templates.AddItem(CreateTacticalListeners());
    
	return Templates;
}

static function X2EventListenerTemplate CreateTacticalListeners() {
	local CHEventListenerTemplate ListenerTemplate;
    
	`CREATE_X2TEMPLATE(class'CHEventListenerTemplate', ListenerTemplate, 'MRSJ_ManualReveal_TacticalListeners');
    
	ListenerTemplate.RegisterInStrategy = false;
	ListenerTemplate.RegisterInTactical = true;
    
	// Initialize defaults when unit spawns
	ListenerTemplate.AddCHEvent('OnUnitBeginPlay', OnUnitBeginPlay_SetDefaultUnitToggle, ELD_OnStateSubmitted, 0);
    
	return ListenerTemplate;
}

static function EventListenerReturn OnUnitBeginPlay_SetDefaultUnitToggle(Object EventData, Object EventSource, XComGameState GameState, Name Event, Object CallbackData) {
	local XComGameState_Unit UnitState;
	local XComGameState      NewGameState;
	local bool               bUnitValueExists;
	local int                GoalUnitValue;
	local UnitValue          CurrentUnitValue;
    
	UnitState = XComGameState_Unit(EventData);
	if (UnitState == none || !UnitState.IsSoldier()) return ELR_NoInterrupt;
	
	GoalUnitValue    = `Utils.GetUnitToggleDefaultStateIndex();
	bUnitValueExists = UnitState.GetUnitValue(`UnitToggleTag, CurrentUnitValue);
	
	// Skip if unitvalue exists, if persisting
	if (`Utils.IsUnitTogglePersisting() && bUnitValueExists) return ELR_NoInterrupt;
	
	// Skip if unitvalue matches goal
	if (CurrentUnitValue.fValue == GoalUnitValue) return ELR_NoInterrupt;

	// Skip if not a StayConcealed unit, if applicable
	if (`Utils.IsUnitToggleLimitingToStayConcealed() && !`Utils.IsStayConcealedUnit(UnitState, false)) return ELR_NoInterrupt;

	// Update unitvalue to goal
	NewGameState = class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("Setting Default WOTC_ManualReveal Unit Toggle");
	UnitState = XComGameState_Unit(NewGameState.ModifyStateObject(class'XComGameState_Unit', UnitState.ObjectID));
	UnitState.SetUnitFloatValue(`UnitToggleTag, GoalUnitValue, eCleanup_BeginTactical);
	`Utils.SubmitOrCleanupGameState(NewGameState);

	return ELR_NoInterrupt;
}