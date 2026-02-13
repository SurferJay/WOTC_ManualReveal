class MRSJ_MCM_Screen extends Object config(ManualReveal_MCM_UserConfig);

//=======================================================================================
//                           VERSION & LOCALIZATION
//---------------------------------------------------------------------------------------
var bool bNeedsGSUpdate;
var config int VERSION_CFG;
var localized string ModName, PageTitle;
var localized string Group1Header, Group3Header, Group2Header, Group4Header;
var localized string Group1Label0, Group1Label1, Group2Label0, Group2Label1, Group2Label2, Group2Label3, Group2Label4;
var localized string Group2Label5, Group2Label6, Group3Label0, Group3Label1, Group3Label2, Group3Label3, Group4Label0, Group4Label1;
var localized array<string> PodCountMethods;

//=======================================================================================
//                                 INCLUDES & VARS
//---------------------------------------------------------------------------------------
`include(WOTC_ManualReveal\Src\ModConfigMenuAPI\MCM_API_Includes.uci)

// Manual Reveal
`MCM_API_AutoCheckBoxVars     (ManualReveal_bEnableAbility);
`MCM_API_AutoIndexDropdownVars(ManualReveal_iShowOnUnitsIndex);
`MCM_API_AutoCheckBoxVars     (ManualReveal_bHideWhenUnitRevealed);
`MCM_API_AutoCheckBoxVars     (ManualReveal_bHideWhenSquadRevealed);
`MCM_API_AutoCheckBoxVars     (ManualReveal_bShowAnyPrompt);
`MCM_API_AutoCheckBoxVars     (ManualReveal_bShowSquadRevealPrompt);
`MCM_API_AutoCheckBoxVars     (ManualReveal_bShowActivatePodPrompt);
`MCM_API_AutoIndexDropdownVars(ManualReveal_iCountMethodIndex);

// Squad Toggle
`MCM_API_AutoCheckBoxVars     (SquadToggle_bEnableAbilities);
`MCM_API_AutoCheckBoxVars     (SquadToggle_bHideWhenSquadRevealed);
`MCM_API_AutoIndexDropdownVars(SquadToggle_iDefaultStateIndex);
`MCM_API_AutoCheckBoxVars     (SquadToggle_bPersists);
`MCM_API_AutoCheckBoxVars     (SquadToggle_bPushToSquad);
`MCM_API_AutoIndexDropdownVars(SquadToggle_iParticipationRuleIndex);

// Unit Toggle
`MCM_API_AutoCheckBoxVars     (UnitToggle_bEnableAbilities);
`MCM_API_AutoIndexDropdownVars(UnitToggle_iShowOnUnitsIndex);
`MCM_API_AutoCheckBoxVars     (UnitToggle_bHideWhenUnitRevealed);
`MCM_API_AutoIndexDropdownVars(UnitToggle_iDefaultStateIndex);
`MCM_API_AutoCheckBoxVars     (UnitToggle_bPersists);

// Penalty
`MCM_API_AutoCheckBoxVars     (Penalty_bEnableAny);
`MCM_API_AutoSliderVars       (Penalty_iWalkingTarget);
`MCM_API_AutoSliderVars       (Penalty_iDashingTarget);
`MCM_API_AutoSliderVars       (Penalty_iAdjustmentDiff0);
`MCM_API_AutoSliderVars       (Penalty_iAdjustmentDiff1);
`MCM_API_AutoSliderVars       (Penalty_iAdjustmentDiff2);
`MCM_API_AutoSliderVars       (Penalty_iAdjustmentDiff3);
`MCM_API_AutoCheckBoxVars     (Penalty_bShowFlyover);

//=======================================================================================
//                           HELPERS & FUNCTIONS
//---------------------------------------------------------------------------------------
`include(WOTC_ManualReveal\Src\ModConfigMenuAPI\MCM_API_CfgHelpers.uci)

// Manual Reveal
`MCM_API_AutoCheckBoxFns     (ManualReveal_bEnableAbility        , 1);
`MCM_API_AutoIndexDropdownFns(ManualReveal_iShowOnUnitsIndex     , 1);
`MCM_API_AutoCheckBoxFns     (ManualReveal_bHideWhenUnitRevealed , 1);
`MCM_API_AutoCheckBoxFns     (ManualReveal_bHideWhenSquadRevealed, 1);
`MCM_API_AutoCheckBoxFns     (ManualReveal_bShowAnyPrompt        , 1);
`MCM_API_AutoCheckBoxFns     (ManualReveal_bShowSquadRevealPrompt, 1);
`MCM_API_AutoCheckBoxFns     (ManualReveal_bShowActivatePodPrompt  , 1);
`MCM_API_AutoIndexDropdownFns(ManualReveal_iCountMethodIndex     , 1);

// Squad Toggle
`MCM_API_AutoCheckBoxFns     (SquadToggle_bEnableAbilities       , 1);
`MCM_API_AutoCheckBoxFns     (SquadToggle_bHideWhenSquadRevealed , 1);
`MCM_API_AutoIndexDropdownFns(SquadToggle_iDefaultStateIndex     , 1);
`MCM_API_AutoCheckBoxFns     (SquadToggle_bPersists              , 1);
`MCM_API_AutoIndexDropdownFns(SquadToggle_iParticipationRuleIndex, 1);
`MCM_API_AutoCheckBoxFns     (SquadToggle_bPushToSquad           , 1);

// Unit Toggle
`MCM_API_AutoCheckBoxFns     (UnitToggle_bEnableAbilities        , 1);
`MCM_API_AutoIndexDropdownFns(UnitToggle_iShowOnUnitsIndex       , 1);
`MCM_API_AutoCheckBoxFns     (UnitToggle_bHideWhenUnitRevealed   , 1);
`MCM_API_AutoIndexDropdownFns(UnitToggle_iDefaultStateIndex      , 1);
`MCM_API_AutoCheckBoxFns     (UnitToggle_bPersists               , 1);

// Penalty
`MCM_API_AutoCheckBoxFns(Penalty_bEnableAny                      , 1);
`MCM_API_AutoSliderFns  (Penalty_iWalkingTarget,            int  , 1);
`MCM_API_AutoSliderFns  (Penalty_iDashingTarget,            int  , 1);
`MCM_API_AutoSliderFns  (Penalty_iAdjustmentDiff0,          int  , 1);
`MCM_API_AutoSliderFns  (Penalty_iAdjustmentDiff1,          int  , 1);
`MCM_API_AutoSliderFns  (Penalty_iAdjustmentDiff2,          int  , 1);
`MCM_API_AutoSliderFns  (Penalty_iAdjustmentDiff3,          int  , 1);
`MCM_API_AutoCheckBoxFns(Penalty_bShowFlyover                    , 1);

//=======================================================================================
//                           MCM SCREEN SETUP
//---------------------------------------------------------------------------------------
event OnInit(UIScreen Screen) {
	`MCM_API_Register(Screen, ClientModCallback);
}

simulated function ClientModCallback(MCM_API_Instance ConfigAPI, int GameMode) {
	local MCM_API_SettingsPage Page;
	local MCM_API_SettingsGroup Group1, Group3, Group2, Group4;

	bNeedsGSUpdate = false;
	LoadSavedSettings();

	Page = ConfigAPI.NewSettingsPage(ModName);
	Page.SetPageTitle(PageTitle);
	Page.SetSaveHandler(SaveButtonClicked);
	Page.EnableResetButton(ResetButtonClicked);

	// Group 1: Manual Reveal
	Group1 = Page.AddGroup       ('Group1', `YELLOW(Group1Header));
	Group1.AddLabel              ('G1L0', `CENTER(`BEIGE(Group1Label0))             , ""                                               );
	`MCM_API_AutoAddCheckBox     (Group1, ManualReveal_bEnableAbility               , ManualReveal_bEnableAbility_ChangeHandler        );
	`MCM_API_AutoAddIndexDropdown(Group1, ManualReveal_iShowOnUnitsIndex            , ManualReveal_iShowOnUnitsIndex_ChangeHandler     );
	`MCM_API_AutoAddCheckBox     (Group1, ManualReveal_bHideWhenUnitRevealed        , ManualReveal_bHideWhenUnitRevealed_ChangeHandler );
	`MCM_API_AutoAddCheckBox     (Group1, ManualReveal_bHideWhenSquadRevealed       , ManualReveal_bHideWhenSquadRevealed_ChangeHandler);
	Group1.AddLabel              ('G1L1', `CENTER(`BEIGE(Group1Label1))             , ""                                               );
	`MCM_API_AutoAddCheckBox     (Group1, ManualReveal_bShowAnyPrompt               , ManualReveal_bShowAnyPrompt_ChangeHandler        );
	`MCM_API_AutoAddCheckBox     (Group1, ManualReveal_bShowSquadRevealPrompt       , ManualReveal_bShowSquadRevealPrompt_ChangeHandler);
	`MCM_API_AutoAddCheckBox     (Group1, ManualReveal_bShowActivatePodPrompt       , ManualReveal_bShowActivatePodPrompt_ChangeHandler);
	`MCM_API_AutoAddIndexDropdown(Group1, ManualReveal_iCountMethodIndex            , ManualReveal_iCountMethodIndex_ChangeHandler     );

	// Group 2: Squad Toggle
	Group2 = Page.AddGroup       ('Group2', `YELLOW(Group2Header));
	Group2.AddLabel              ('G2L0', `CENTER(`BEIGE(Group2Label0))             , ""                                               );
	`MCM_API_AutoAddCheckBox     (Group2, SquadToggle_bEnableAbilities              , SquadToggle_bEnableAbilities_ChangeHandler       );
	`MCM_API_AutoAddCheckBox     (Group2, SquadToggle_bHideWhenSquadRevealed        , SquadToggle_bHideWhenSquadRevealed_ChangeHandler );
	Group2.AddLabel              ('G2L1', `CENTER(`BEIGE(Group2Label1))             , ""                                               );
	`MCM_API_AutoAddIndexDropdown(Group2, SquadToggle_iDefaultStateIndex            , SquadToggle_iDefaultStateIndex_ChangeHandler     );
	`MCM_API_AutoAddCheckBox     (Group2, SquadToggle_bPersists                     , SquadToggle_bPersists_ChangeHandler              );
	Group2.AddLabel              ('G2L2', `BEIGE(Group2Label2)                      , ""                                               );
	Group2.AddLabel              ('G2L3', `CENTER(`BEIGE(Group2Label3))             , ""                                               );
	`MCM_API_AutoAddIndexDropdown(Group2, SquadToggle_iParticipationRuleIndex       , SquadToggle_iParticipationRuleIndex_ChangeHandler);
	Group2.AddLabel              ('G2L4', `BEIGE(Group2Label4)                      , ""                                               );
	Group2.AddLabel              ('G2L5', `BEIGE(Group2Label5)                      , ""                                               );
	`MCM_API_AutoAddCheckBox     (Group2, SquadToggle_bPushToSquad                  , SquadToggle_bPushToSquad_ChangeHandler           );
	Group2.AddLabel              ('G2L4', `BEIGE(Group2Label6)                      , ""                                               );

	// Group 3: Unit Toggle
	Group3 = Page.AddGroup       ('Group3', `YELLOW(Group3Header));
	Group3.AddLabel              ('G3L0', `CENTER(`BEIGE(Group3Label0))             , ""                                               );
	`MCM_API_AutoAddCheckBox     (Group3, UnitToggle_bEnableAbilities               , UnitToggle_bEnableAbilities_ChangeHandler        );
	`MCM_API_AutoAddIndexDropdown(Group3, UnitToggle_iShowOnUnitsIndex              , UnitToggle_iShowOnUnitsIndex_ChangeHandler       );
	`MCM_API_AutoAddCheckBox     (Group3, UnitToggle_bHideWhenUnitRevealed          , UnitToggle_bHideWhenUnitRevealed_ChangeHandler   );
	Group3.AddLabel              ('G3L1', `CENTER(`BEIGE(Group3Label1))             , ""                                               );
	`MCM_API_AutoAddIndexDropdown(Group3, UnitToggle_iDefaultStateIndex             , UnitToggle_iDefaultStateIndex_ChangeHandler      );
	`MCM_API_AutoAddCheckBox     (Group3, UnitToggle_bPersists                      , UnitToggle_bPersists_ChangeHandler               );
	Group3.AddLabel              ('G3L2', `BEIGE(Group3Label2)                      , ""                                               );

	// Group 4: Penalty
	Group4 = Page.AddGroup       ('Group4', `YELLOW(Group4Header));
	Group4.AddLabel              ('G4L0', `BEIGE(Group4Label0)                      , ""                                               );
	`MCM_API_AutoAddCheckBox     (Group4, Penalty_bEnableAny                        , Penalty_bEnableAny_ChangeHandler                 );
	`MCM_API_AutoAddSlider       (Group4, Penalty_iWalkingTarget,   -50, 50, 1      , Penalty_iWalkingTarget_ChangeHandler             );
	`MCM_API_AutoAddSlider       (Group4, Penalty_iDashingTarget,   -50, 50, 1      , Penalty_iDashingTarget_ChangeHandler             );
	`MCM_API_AutoAddSlider       (Group4, Penalty_iAdjustmentDiff0, -50, 50, 1      , Penalty_iAdjustmentDiff0_ChangeHandler           );
	`MCM_API_AutoAddSlider       (Group4, Penalty_iAdjustmentDiff1, -50, 50, 1      , Penalty_iAdjustmentDiff1_ChangeHandler           );
	`MCM_API_AutoAddSlider       (Group4, Penalty_iAdjustmentDiff2, -50, 50, 1      , Penalty_iAdjustmentDiff2_ChangeHandler           );
	`MCM_API_AutoAddSlider       (Group4, Penalty_iAdjustmentDiff3, -50, 50, 1      , Penalty_iAdjustmentDiff3_ChangeHandler           );
	Group4.AddLabel              ('G4L1', `BEIGE(Group4Label1)                      , ""                                               );
	`MCM_API_AutoAddCheckBox     (Group4, Penalty_bShowFlyover                      , Penalty_bShowFlyover_ChangeHandler               );

	UpdateOptionEditability();
	Page.ShowSettings();
}

//=======================================================================================
//                           CHANGE HANDLERS
//---------------------------------------------------------------------------------------

// Manual Reveal
simulated function ManualReveal_bEnableAbility_ChangeHandler(MCM_API_Setting _Setting, bool _SettingValue) {
	ManualReveal_bEnableAbility = _SettingValue;
	UpdateOptionEditability();
	bNeedsGSUpdate = true;
}

simulated function ManualReveal_iShowOnUnitsIndex_ChangeHandler(MCM_API_Setting _Setting, string _SettingValue) {
    ManualReveal_iShowOnUnitsIndex = ManualReveal_iShowOnUnitsIndex_Strings.Find(_SettingValue);
	bNeedsGSUpdate = true;
}

simulated function ManualReveal_bHideWhenSquadRevealed_ChangeHandler(MCM_API_Setting _Setting, bool _SettingValue) {
	ManualReveal_bHideWhenSquadRevealed = _SettingValue;
	bNeedsGSUpdate = true;
}

simulated function ManualReveal_bHideWhenUnitRevealed_ChangeHandler(MCM_API_Setting _Setting, bool _SettingValue) {
	ManualReveal_bHideWhenUnitRevealed = _SettingValue;
	bNeedsGSUpdate = true;
}

simulated function ManualReveal_bShowAnyPrompt_ChangeHandler(MCM_API_Setting _Setting, bool _SettingValue) {
	ManualReveal_bShowAnyPrompt = _SettingValue;
	UpdateOptionEditability();
}

simulated function ManualReveal_bShowSquadRevealPrompt_ChangeHandler(MCM_API_Setting _Setting, bool _SettingValue) {
	ManualReveal_bShowSquadRevealPrompt = _SettingValue;
}

simulated function ManualReveal_bShowActivatePodPrompt_ChangeHandler(MCM_API_Setting _Setting, bool _SettingValue) {
	ManualReveal_bShowActivatePodPrompt = _SettingValue;
}

simulated function ManualReveal_iCountMethodIndex_ChangeHandler(MCM_API_Setting _Setting, string _SettingValue) {
    ManualReveal_iCountMethodIndex = ManualReveal_iCountMethodIndex_Strings.Find(_SettingValue);
}

// Squad Toggle
simulated function SquadToggle_bEnableAbilities_ChangeHandler(MCM_API_Setting _Setting, bool _SettingValue) {
	SquadToggle_bEnableAbilities = _SettingValue;
	UpdateOptionEditability();
	bNeedsGSUpdate = true;
}

simulated function SquadToggle_bHideWhenSquadRevealed_ChangeHandler(MCM_API_Setting _Setting, bool _SettingValue) {
	SquadToggle_bHideWhenSquadRevealed = _SettingValue;
	bNeedsGSUpdate = true;
}

simulated function SquadToggle_iDefaultStateIndex_ChangeHandler(MCM_API_Setting _Setting, string _SettingValue) {
    SquadToggle_iDefaultStateIndex = SquadToggle_iDefaultStateIndex_Strings.Find(_SettingValue);
}

simulated function SquadToggle_bPersists_ChangeHandler(MCM_API_Setting _Setting, bool _SettingValue) {
	SquadToggle_bPersists = _SettingValue;
}

// Unit Toggle
simulated function UnitToggle_bEnableAbilities_ChangeHandler(MCM_API_Setting _Setting, bool _SettingValue) {
	UnitToggle_bEnableAbilities = _SettingValue;
	UpdateOptionEditability();
	bNeedsGSUpdate = true;
}

simulated function UnitToggle_iShowOnUnitsIndex_ChangeHandler(MCM_API_Setting _Setting, string _SettingValue) {
    UnitToggle_iShowOnUnitsIndex = UnitToggle_iShowOnUnitsIndex_Strings.Find(_SettingValue);
	bNeedsGSUpdate = true;
}

simulated function UnitToggle_bHideWhenUnitRevealed_ChangeHandler(MCM_API_Setting _Setting, bool _SettingValue) {
	UnitToggle_bHideWhenUnitRevealed = _SettingValue;
	bNeedsGSUpdate = true;
}

simulated function UnitToggle_iDefaultStateIndex_ChangeHandler(MCM_API_Setting _Setting, string _SettingValue) {
    UnitToggle_iDefaultStateIndex = UnitToggle_iDefaultStateIndex_Strings.Find(_SettingValue);
}

simulated function UnitToggle_bPersists_ChangeHandler(MCM_API_Setting _Setting, bool _SettingValue) {
	UnitToggle_bPersists = _SettingValue;
}

// Toggle Behavior
simulated function SquadToggle_iParticipationRuleIndex_ChangeHandler(MCM_API_Setting _Setting, string _SettingValue) {
    SquadToggle_iParticipationRuleIndex = SquadToggle_iParticipationRuleIndex_Strings.Find(_SettingValue);
	bNeedsGSUpdate = true;
}

simulated function SquadToggle_bPushToSquad_ChangeHandler(MCM_API_Setting _Setting, bool _SettingValue) {
	SquadToggle_bPushToSquad = _SettingValue;
}

// Penalty
simulated function Penalty_bEnableAny_ChangeHandler(MCM_API_Setting _Setting, bool _SettingValue) {
	Penalty_bEnableAny = _SettingValue;
	UpdateOptionEditability();
}

simulated function Penalty_iWalkingTarget_ChangeHandler(MCM_API_Setting _Setting, float _SettingValue) {
	Penalty_iWalkingTarget = int(_SettingValue);
}

simulated function Penalty_iDashingTarget_ChangeHandler(MCM_API_Setting _Setting, float _SettingValue) {
	Penalty_iDashingTarget = int(_SettingValue);
}

simulated function Penalty_iAdjustmentDiff0_ChangeHandler(MCM_API_Setting _Setting, float _SettingValue) {
	Penalty_iAdjustmentDiff0 = int(_SettingValue);
}

simulated function Penalty_iAdjustmentDiff1_ChangeHandler(MCM_API_Setting _Setting, float _SettingValue) {
	Penalty_iAdjustmentDiff1 = int(_SettingValue);
}

simulated function Penalty_iAdjustmentDiff2_ChangeHandler(MCM_API_Setting _Setting, float _SettingValue) {
	Penalty_iAdjustmentDiff2 = int(_SettingValue);
}

simulated function Penalty_iAdjustmentDiff3_ChangeHandler(MCM_API_Setting _Setting, float _SettingValue) {
	Penalty_iAdjustmentDiff3 = int(_SettingValue);
}

simulated function Penalty_bShowFlyover_ChangeHandler(MCM_API_Setting _Setting, bool _SettingValue) {
	Penalty_bShowFlyover = _SettingValue;
}

//=======================================================================================
//                           LOADER, RESET, & SAVE FUNCTIONS
//---------------------------------------------------------------------------------------
simulated function LoadSavedSettings() {
	// Manual Reveal
	ManualReveal_bEnableAbility          = `GETMCMVAR(ManualReveal_bEnableAbility);
	ManualReveal_iShowOnUnitsIndex       = `GETMCMVAR(ManualReveal_iShowOnUnitsIndex);
	ManualReveal_bHideWhenUnitRevealed   = `GETMCMVAR(ManualReveal_bHideWhenUnitRevealed);
	ManualReveal_bHideWhenSquadRevealed  = `GETMCMVAR(ManualReveal_bHideWhenSquadRevealed);
	ManualReveal_bShowAnyPrompt          = `GETMCMVAR(ManualReveal_bShowAnyPrompt);
	ManualReveal_bShowSquadRevealPrompt  = `GETMCMVAR(ManualReveal_bShowSquadRevealPrompt);
	ManualReveal_bShowActivatePodPrompt  = `GETMCMVAR(ManualReveal_bShowActivatePodPrompt);
	ManualReveal_iCountMethodIndex       = `GETMCMVAR(ManualReveal_iCountMethodIndex);

	// Squad Toggle
	SquadToggle_bEnableAbilities         = `GETMCMVAR(SquadToggle_bEnableAbilities);
	SquadToggle_bHideWhenSquadRevealed   = `GETMCMVAR(SquadToggle_bHideWhenSquadRevealed);
	SquadToggle_iDefaultStateIndex       = `GETMCMVAR(SquadToggle_iDefaultStateIndex);
	SquadToggle_bPersists                = `GETMCMVAR(SquadToggle_bPersists);
	SquadToggle_iParticipationRuleIndex  = `GETMCMVAR(SquadToggle_iParticipationRuleIndex);
	SquadToggle_bPushToSquad             = `GETMCMVAR(SquadToggle_bPushToSquad);

	// Unit Toggle
	UnitToggle_bEnableAbilities          = `GETMCMVAR(UnitToggle_bEnableAbilities);
	UnitToggle_iShowOnUnitsIndex         = `GETMCMVAR(UnitToggle_iShowOnUnitsIndex);
	UnitToggle_bHideWhenUnitRevealed     = `GETMCMVAR(UnitToggle_bHideWhenUnitRevealed);
	UnitToggle_iDefaultStateIndex        = `GETMCMVAR(UnitToggle_iDefaultStateIndex);
	UnitToggle_bPersists                 = `GETMCMVAR(UnitToggle_bPersists);

	// Penalty
	Penalty_bEnableAny                   = `GETMCMVAR(Penalty_bEnableAny);
	Penalty_iWalkingTarget               = `GETMCMVAR(Penalty_iWalkingTarget);
	Penalty_iDashingTarget               = `GETMCMVAR(Penalty_iDashingTarget);
	Penalty_iAdjustmentDiff0             = `GETMCMVAR(Penalty_iAdjustmentDiff0);
	Penalty_iAdjustmentDiff1             = `GETMCMVAR(Penalty_iAdjustmentDiff1);
	Penalty_iAdjustmentDiff2             = `GETMCMVAR(Penalty_iAdjustmentDiff2);
	Penalty_iAdjustmentDiff3             = `GETMCMVAR(Penalty_iAdjustmentDiff3);
	Penalty_bShowFlyover                 = `GETMCMVAR(Penalty_bShowFlyover);
}

simulated function ResetButtonClicked(MCM_API_SettingsPage Page) {
	// Manual Reveal
	`MCM_API_AutoReset     (ManualReveal_bEnableAbility);
	`MCM_API_AutoIndexReset(ManualReveal_iShowOnUnitsIndex);
	`MCM_API_AutoReset     (ManualReveal_bHideWhenUnitRevealed);
	`MCM_API_AutoReset     (ManualReveal_bHideWhenSquadRevealed);
	`MCM_API_AutoReset     (ManualReveal_bShowAnyPrompt);
	`MCM_API_AutoReset     (ManualReveal_bShowSquadRevealPrompt);
	`MCM_API_AutoReset     (ManualReveal_bShowActivatePodPrompt);
	`MCM_API_AutoIndexReset(ManualReveal_iCountMethodIndex);

	// Squad Toggle
	`MCM_API_AutoReset     (SquadToggle_bEnableAbilities);
	`MCM_API_AutoReset     (SquadToggle_bHideWhenSquadRevealed);
	`MCM_API_AutoIndexReset(SquadToggle_iDefaultStateIndex);
	`MCM_API_AutoReset     (SquadToggle_bPersists);
	`MCM_API_AutoIndexReset(SquadToggle_iParticipationRuleIndex);
	`MCM_API_AutoReset     (SquadToggle_bPushToSquad);

	// Unit Toggle
	`MCM_API_AutoReset     (UnitToggle_bEnableAbilities);
	`MCM_API_AutoIndexReset(UnitToggle_iShowOnUnitsIndex);
	`MCM_API_AutoReset     (UnitToggle_bHideWhenUnitRevealed);
	`MCM_API_AutoIndexReset(UnitToggle_iDefaultStateIndex);
	`MCM_API_AutoReset     (UnitToggle_bPersists);

	// Penalty
	`MCM_API_AutoReset     (Penalty_bEnableAny);
	`MCM_API_AutoReset     (Penalty_iWalkingTarget);
	`MCM_API_AutoReset     (Penalty_iDashingTarget);
	`MCM_API_AutoReset     (Penalty_iAdjustmentDiff0);
	`MCM_API_AutoReset     (Penalty_iAdjustmentDiff1);
	`MCM_API_AutoReset     (Penalty_iAdjustmentDiff2);
	`MCM_API_AutoReset     (Penalty_iAdjustmentDiff3);
	`MCM_API_AutoReset     (Penalty_bShowFlyover);
}

simulated function SaveButtonClicked(MCM_API_SettingsPage Page) {
	VERSION_CFG = `MCM_CH_GetCompositeVersion();
	SaveConfig();

	// If in tactical and GameState update needed, trigger it
	if (bNeedsGSUpdate && `HQPRES == None && XComShellPresentationLayer(`PRESBASE) == None) `Utils.UpdateGameStatesAdHoc();
}

//=======================================================================================
//                     BUTTON ELIGIBILITY AND SETTINGS FLIPPERS
//---------------------------------------------------------------------------------------
simulated function UpdateOptionEditability() {
	// Manual Reveal
	ManualReveal_iShowOnUnitsIndex_MCMUI     .SetEditable(ManualReveal_bEnableAbility);
	ManualReveal_bHideWhenUnitRevealed_MCMUI .SetEditable(ManualReveal_bEnableAbility);
	ManualReveal_bHideWhenSquadRevealed_MCMUI.SetEditable(ManualReveal_bEnableAbility);
	ManualReveal_bShowAnyPrompt_MCMUI        .SetEditable(ManualReveal_bEnableAbility);
	ManualReveal_bShowSquadRevealPrompt_MCMUI.SetEditable(ManualReveal_bEnableAbility && ManualReveal_bShowAnyPrompt);
	ManualReveal_bShowActivatePodPrompt_MCMUI.SetEditable(ManualReveal_bEnableAbility && ManualReveal_bShowAnyPrompt);
	ManualReveal_iCountMethodIndex_MCMUI     .SetEditable(ManualReveal_bEnableAbility && ManualReveal_bShowAnyPrompt);

	// Squad Toggle
	SquadToggle_bHideWhenSquadRevealed_MCMUI .SetEditable(SquadToggle_bEnableAbilities);
	SquadToggle_iDefaultStateIndex_MCMUI     .SetEditable(SquadToggle_bEnableAbilities);
	SquadToggle_bPersists_MCMUI              .SetEditable(SquadToggle_bEnableAbilities);
	SquadToggle_iParticipationRuleIndex_MCMUI.SetEditable(SquadToggle_bEnableAbilities);
	SquadToggle_bPushToSquad_MCMUI           .SetEditable(SquadToggle_bEnableAbilities);

	// Unit Toggle
	UnitToggle_iShowOnUnitsIndex_MCMUI       .SetEditable(UnitToggle_bEnableAbilities);
	UnitToggle_bHideWhenUnitRevealed_MCMUI   .SetEditable(UnitToggle_bEnableAbilities);
	UnitToggle_iDefaultStateIndex_MCMUI      .SetEditable(UnitToggle_bEnableAbilities);
	UnitToggle_bPersists_MCMUI               .SetEditable(UnitToggle_bEnableAbilities);

	// Penalty
	Penalty_iWalkingTarget_MCMUI             .SetEditable(Penalty_bEnableAny);
	Penalty_iDashingTarget_MCMUI             .SetEditable(Penalty_bEnableAny);
	Penalty_iAdjustmentDiff0_MCMUI           .SetEditable(Penalty_bEnableAny);
	Penalty_iAdjustmentDiff1_MCMUI           .SetEditable(Penalty_bEnableAny);
	Penalty_iAdjustmentDiff2_MCMUI           .SetEditable(Penalty_bEnableAny);
	Penalty_iAdjustmentDiff3_MCMUI           .SetEditable(Penalty_bEnableAny);
	Penalty_bShowFlyover_MCMUI               .SetEditable(Penalty_bEnableAny);
}