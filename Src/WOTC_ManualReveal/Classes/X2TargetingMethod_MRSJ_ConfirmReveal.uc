// X2TargetingMethod_MRSJ_ConfirmReveal.uc
class X2TargetingMethod_MRSJ_ConfirmReveal extends X2TargetingMethod;

var localized string SquadTitle, SquadBody, ScamperTitle,  ScamperBody, ExposedTitle,  ExposedBody, UnseenOutro, StaysConcealed, StaysConcealed2, AcceptMessage, CancelMessage,
						Unknown, Pod, WillDetect, NoPodsActivate, NumZero, NumOne, NumTwo, NumThree, NumFour, NumFive, NumSix, NumSeven, NumEight, NumNine, NumTen;

					 
var array<XComGameState_AIGroup> CachedUnactivatedPods;

var bool bIsConfirmed;

function Init(AvailableAction InAction, int NewTargetIndex) {
	super.Init(InAction, NewTargetIndex);
	bIsConfirmed = false;
	CachedUnactivatedPods.Length = 0;
}

function bool VerifyTargetableFromIndividualMethod(delegate<ConfirmAbilityCallback> callback) {
	local XComGameState_Player PlayerState;
	local bool                 bShowSquadReveal, bShowActivatePod;
    
	PlayerState = XComGameState_Player(`XCOMHISTORY.GetGameStateForObjectID(UnitState.ControllingPlayer.ObjectID));
	if (bIsConfirmed || PlayerState == none) return true;

	// If prompts are disabled, no prompt needed
	if (!`Utils.IsManualRevealShowingAnyPrompts()) return true;

	bShowSquadReveal = `Utils.IsManualRevealShowingSquadRevealPrompt();
	bShowActivatePod = `Utils.IsManualRevealShowingActivatePodPrompt();

	// If the squad is concealed, show a prompt
	if (PlayerState.bSquadIsConcealed && bShowSquadReveal) {
		ShowSquadConcealmentPopup(callback);
		return false;
	}

	// If squad-revealing a squadmate will activate a pod, show a prompt
	if (PlayerState.bSquadIsConcealed && (bShowSquadReveal || bShowActivatePod) && WillSquadmatesTriggerScamper(PlayerState)) {
		ShowSquadConcealmentPopup(callback);
		return false;
	}
    
	// If this unit will activate a pod, show a prompt
	if (bShowActivatePod && WillTriggerScamper()) {
		ShowScamperPopup(callback);
		return false;
	}
    
	// DEPRECATED (was too pointless) Prompt for exposing location to activated enemies (only relevant if NOT breaking squad concealment)
	//if (WillExposeToActivatedEnemies() && !PlayerState.bSquadIsConcealed && bShowExposed) {
	//	ShowExposedPopup(callback);
	//	return false;
	//}
    
	// No prompt needed - safe to reveal
	return true;
}

private function bool WillSquadmatesTriggerScamper(XComGameState_Player PlayerState) {
	local XComGameState_Unit          SquadmateUnit;
	local array<StateObjectReference> VisibleEnemies;
	local StateObjectReference        EnemyRef;
	local XComGameState_Unit          EnemyUnit;
	local XComGameState_AIGroup       AIGroup;
    
	if (PlayerState == none || !PlayerState.bSquadIsConcealed) return false;
    
	// Check all squadmates
	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_Unit', SquadmateUnit) {
		if (SquadmateUnit.ControllingPlayer.ObjectID != PlayerState.ObjectID) continue;
        
		if (!SquadmateUnit.IsAlive() || !SquadmateUnit.IsConcealed()) continue;
        
		// Skip squadmates who will retain concealment
		if (`Utils.IsStayConcealedUnit(SquadmateUnit)) continue;
        
		// This squadmate will be revealed - check if they can see unactivated enemies
		VisibleEnemies.Length = 0;
		class'X2TacticalVisibilityHelpers'.static.GetAllVisibleEnemyUnitsForUnit(SquadmateUnit.ObjectID, VisibleEnemies);
        
		foreach VisibleEnemies(EnemyRef) {
			EnemyUnit = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(EnemyRef.ObjectID));
			if (EnemyUnit != none) AIGroup = EnemyUnit.GetGroupMembership();
			if (AIGroup   != none && !AIGroup.bProcessedScamper) return true;
		}
	}
    
	return false;
}

private function bool WillTriggerScamper() {
	local array<StateObjectReference> VisibleEnemies;
	local StateObjectReference        EnemyRef;
	local XComGameState_Unit          EnemyUnit;
	local XComGameState_AIGroup       AIGroup;
    
	// Get enemies this unit can see
	class'X2TacticalVisibilityHelpers'.static.GetAllVisibleEnemyUnitsForUnit(UnitState.ObjectID, VisibleEnemies);
    
	// Check if any are unactivated
	foreach VisibleEnemies(EnemyRef) {
		EnemyUnit = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(EnemyRef.ObjectID));
		if (EnemyUnit != none) AIGroup = EnemyUnit.GetGroupMembership();
		if (AIGroup   != none && !AIGroup.bProcessedScamper) return true; // Found an unactivated enemy
	}
    
	return false;
}

private function bool WillExposeToActivatedEnemies() {
	local XComGameState_AIGroup AIGroup;
	local XComGameState_Unit    EnemyUnit;
	local StateObjectReference  UnitRef;
	local bool                  bHasLivingMembers;
    
	// Check if ANY enemy group has been activated
	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_AIGroup', AIGroup) {
		if (!AIGroup.bProcessedScamper) continue;
        
		// Check if group has living members
		bHasLivingMembers = false;
		foreach AIGroup.m_arrMembers(UnitRef) {
			EnemyUnit = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(UnitRef.ObjectID));
			if (EnemyUnit != none && EnemyUnit.IsAlive()) {
				bHasLivingMembers = true;
				break;
			}
		}
        
		if (bHasLivingMembers) return true; // There are activated enemies that will now know our location
	}
    
	return false;
}

private function string BuildActivationInfo() {
	local XComGameState_Player        PlayerState;
	local XComGameState_Unit          SquadmateUnit, EnemyUnit, LeaderUnit, PodMember;
	local array<StateObjectReference> VisibleEnemies;
	local XComGameState_AIGroup       AIGroup;
	local StateObjectReference        EnemyRef, LeaderRef, PodUnitRef;
	local bool                        bPodAlreadyListed;
	local string                      Result, SquadmatesList;
	local int                         PodSize, i, retainsConcealmentUnits;
	local array<int>                  PodsSeenByThisSquadmate, CountedEnemyIDs;
	
	// Track pods we've already listed
	local array<XComGameState_AIGroup> ListedPods;
	local array<string>                PodSquadmates; // Squadmates who can see each pod
    
	PlayerState = XComGameState_Player(`XCOMHISTORY.GetGameStateForObjectID(UnitState.ControllingPlayer.ObjectID));
	Result = "";
	ListedPods.Length = 0;
    
	// First pass: collect all pods and which squadmates can see them
	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_Unit', SquadmateUnit) {
		if (SquadmateUnit.ControllingPlayer.ObjectID != PlayerState.ObjectID) continue;
		if (!SquadmateUnit.IsAlive() || !SquadmateUnit.IsConcealed()) continue;
        
		// If no squad concealment, only process the clicking unit
		if (PlayerState == none || !PlayerState.bSquadIsConcealed) {
			if (SquadmateUnit.ObjectID != UnitState.ObjectID) continue;
		}
        
		// Get enemies THIS SQUADMATE can see
		VisibleEnemies.Length = 0;
		class'X2TacticalVisibilityHelpers'.static.GetAllVisibleEnemyUnitsForUnit(SquadmateUnit.ObjectID, VisibleEnemies);
        
		// Skip squadmates who will retain concealment
		if (SquadmateUnit.ObjectID != UnitState.ObjectID && `Utils.IsStayConcealedUnit(SquadmateUnit)) {
			retainsConcealmentUnits += (VisibleEnemies.Length > 0) ? 1 : 0;
			continue;
		}
        
		// Track which pods this squadmate has been added to (avoid adding same squadmate multiple times per pod)
		PodsSeenByThisSquadmate.Length = 0;
        
		// Process each visible enemy's pod
		foreach VisibleEnemies(EnemyRef) {
			EnemyUnit = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(EnemyRef.ObjectID));
			if (EnemyUnit == none) continue;
			
			AIGroup = EnemyUnit.GetGroupMembership();
			if (AIGroup == none || AIGroup.bProcessedScamper) continue;
			
			// Skip if we've already processed this pod for this squadmate
			if (PodsSeenByThisSquadmate.Find(AIGroup.ObjectID) != INDEX_NONE) continue;
			PodsSeenByThisSquadmate.AddItem(AIGroup.ObjectID);
			
			// Check if we've already listed this pod globally
			bPodAlreadyListed = false;
			for (i = 0; i < ListedPods.Length; i++) {
				if (ListedPods[i].ObjectID == AIGroup.ObjectID) {
					// Add this squadmate to the existing pod's list
					if (PodSquadmates[i] != "")
						PodSquadmates[i] $= ", ";
					PodSquadmates[i] $= SquadmateUnit.GetName(eNameType_RankFull);
					bPodAlreadyListed = true;
					break;
				}
			}
			
			if (!bPodAlreadyListed) {
				// New pod - add it to our lists
				ListedPods.AddItem(AIGroup);
				PodSquadmates.AddItem(SquadmateUnit.GetName(eNameType_RankFull));
			}
		}
	}
    
	// Second pass: build the output string
	for (i = 0; i < ListedPods.Length; i++) {
		AIGroup = ListedPods[i];
		PodSize = 0;
		
		// Get pod leader
		LeaderRef = AIGroup.m_arrMembers[0]; // First member is leader
		LeaderUnit = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(LeaderRef.ObjectID));
		
		// Get pod size
		if (`Utils.IsManualRevealCountingHiddenEnemies()) {
			// Count all living pod members
			foreach AIGroup.m_arrMembers(PodUnitRef) {
				PodMember = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(PodUnitRef.ObjectID));
				if (PodMember != none && PodMember.IsAlive())
					PodSize++;
			}
		} else {
			// Count only visible enemies from this pod (avoid duplicates)
			CountedEnemyIDs.Length = 0;
			
			// Check all squadmates to count visible enemies
			foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_Unit', SquadmateUnit) {
				if (SquadmateUnit.ControllingPlayer.ObjectID != PlayerState.ObjectID) continue;
				if (!SquadmateUnit.IsAlive() || !SquadmateUnit.IsConcealed()) continue;
				
				if (PlayerState == none || !PlayerState.bSquadIsConcealed) {
					if (SquadmateUnit.ObjectID != UnitState.ObjectID) continue;
				}
				
				VisibleEnemies.Length = 0;
				class'X2TacticalVisibilityHelpers'.static.GetAllVisibleEnemyUnitsForUnit(SquadmateUnit.ObjectID, VisibleEnemies);
				
				foreach VisibleEnemies(EnemyRef) {
					EnemyUnit = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(EnemyRef.ObjectID));
					if (EnemyUnit != none && EnemyUnit.GetGroupMembership().ObjectID == AIGroup.ObjectID) {
						// Only count each enemy once
						if (CountedEnemyIDs.Find(EnemyUnit.ObjectID) == INDEX_NONE) {
							CountedEnemyIDs.AddItem(EnemyUnit.ObjectID);
							PodSize++;
						}
					}
				}
			}
		}
		
		if (Result != "") Result $= "\n";
		
		//Result $= "•" @ Pod @ Right(String(AIGroup.ObjectID), 2) $ ": "; //old method: last two digits of ObjectID
		Result $= "•" @ Pod @ GetPodNumber(AIGroup) $ ": ";                //new method: position in sorted list of pods
		
		if (LeaderUnit != none) Result $= LeaderUnit.GetName(eNameType_Full);
		else                    Result $= Unknown;
		
		Result $= " (+" $ (PodSize - 1) $ "):";

		// Split squadmates list and add each on its own indented line
		SquadmatesList = PodSquadmates[i];
		while (InStr(SquadmatesList, ", ") != -1) {
			Result $= "\n   » " $ WillDetect @ Left(SquadmatesList, InStr(SquadmatesList, ", "));
			SquadmatesList = Mid(SquadmatesList, InStr(SquadmatesList, ", ") + 2);
		}
		// Add the last (or only) squadmate
		Result $= "\n   » " $ WillDetect @ SquadmatesList;
	}
    
	if (Result == "") return "•" @ NoPodsActivate $ (retainsConcealmentUnits == 0 ? "" : "\n" $ Repl(StaysConcealed2, "{COUNT}", IntToWord(retainsConcealmentUnits)));
	return Result $ "\n" $ (`Utils.IsManualRevealCountingHiddenEnemies() ? "" : UnseenOutro) $ (retainsConcealmentUnits == 0 ? "" : Repl(StaysConcealed, "{COUNT}", IntToWord(retainsConcealmentUnits)));
}

// Get pod number from cached list
private function int GetPodNumber(XComGameState_AIGroup AIGroup) {
	local int i;
    
	if (CachedUnactivatedPods.Length == 0) {
		foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_AIGroup', AIGroup)
			if (!AIGroup.bProcessedScamper)
				CachedUnactivatedPods.AddItem(AIGroup);
			CachedUnactivatedPods.Sort(SortPodsByObjectID);
	}
    
	// Find this pod's index in the cached sorted list
	for (i = 0; i < CachedUnactivatedPods.Length; i++) {
		if (CachedUnactivatedPods[i].ObjectID == AIGroup.ObjectID)
			return i + 1; // 1-indexed
	}
    
	return 0; // Shouldn't happen
}

// Sort delegate
private function int SortPodsByObjectID(XComGameState_AIGroup A, XComGameState_AIGroup B) {
	return A.ObjectID < B.ObjectID ? -1 : 0;
}

private function ShowSquadConcealmentPopup(delegate<ConfirmAbilityCallback> callback) {
	local TDialogueBoxData dialog;
	local string           EnemyInfo;
    
	m_fnConfirmAbilityCallback = callback;
	EnemyInfo = BuildActivationInfo();
    
	dialog.eType      = eDialog_Warning;
	dialog.strTitle   = SquadTitle;
	dialog.strText    = SquadBody $ "\n" $ EnemyInfo;
	dialog.strAccept  = AcceptMessage;
	dialog.strCancel  = CancelMessage;
	dialog.fnCallback = DialogCallback;
    
	`PRES.UIRaiseDialog(dialog);
}

private function ShowScamperPopup(delegate<ConfirmAbilityCallback> callback) {
	local TDialogueBoxData dialog;
	local string EnemyInfo;
    
	m_fnConfirmAbilityCallback = callback;
	EnemyInfo = BuildActivationInfo();
    
	dialog.eType      = eDialog_Alert;
	dialog.strTitle   = ScamperTitle;
	dialog.strText    = ScamperBody $ "\n" $ EnemyInfo;
	dialog.strAccept  = AcceptMessage;
	dialog.strCancel  = CancelMessage;
	dialog.fnCallback = DialogCallback;
    
	`PRES.UIRaiseDialog(dialog);
}

private function ShowExposedPopup(delegate<ConfirmAbilityCallback> callback) {
	local TDialogueBoxData dialog;
    
	m_fnConfirmAbilityCallback = callback;
    
	dialog.eType      = eDialog_Normal; // Less severe than the others
	dialog.strTitle   = ExposedTitle;
	dialog.strText    = ExposedBody;
	dialog.strAccept  = AcceptMessage;
	dialog.strCancel  = CancelMessage;
	dialog.fnCallback = DialogCallback;
    
	`PRES.UIRaiseDialog(dialog);
}

simulated private function DialogCallback(Name eAction) {
	if (eAction == 'eUIAction_Accept') {
		bIsConfirmed = true;
		m_fnConfirmAbilityCallback();
	} else {
		`PRES.GetTacticalHUD().CancelTargetingAction();
	}
}

private function string IntToWord(int num) {
	switch(num) {
		case 0: return NumZero;
		case 1: return NumOne;
		case 2: return NumTwo;
		case 3: return NumThree;
		case 4: return NumFour;
		case 5: return NumFive;
		case 6: return NumSix;
		case 7: return NumSeven;
		case 8: return NumEight;
		case 9: return NumNine;
		case 10: return NumTen;
		default: return string(num);
	}
}

// Necessary to prevent red-screens, for some reason
function int GetTargetIndex() {
	return 0;
}