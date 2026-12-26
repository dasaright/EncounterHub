#include-once
#cs ==============================================================================================================================
	Fiber farm for Encounter Re:Built (selected per character by Encounter Hub's Farm column).

	Ported from gw-suite fiber.au3 (Blake) and lib_res_scrolls.au3:
	  - Ranger (R/A) + Pyre Fierceshot farm Dragon Moss in Drazach Thicket from Saint Anjeka's Shrine.
	    The character needs the quest "A New Escort" in its quest log.
	  - Once the stored fiber (bags + storage + material storage) reaches [Fiber] Threshold in
	    Config\supply.ini (default 6500), it travels to Embark Beach, buys the bones that are missing
	    to match the fiber (stored bones are used first), crafts Scrolls of Resurrection at Alcus
	    Nailbiter with the same trader/crafter routines as the Buy Cons supply run, stores everything
	    and resumes. Bones are bought and crafted in rounds sized to the free bag slots, so they never
	    need storage space.
	  - The global Buy Cons gold trigger (Supply_CheckRequests) runs after every fiber run, exactly as
	    it does after every Ministerial run.

	Config\farms.ini (written by Encounter Hub):
	    [Farms]
	    <character name>=Fiber | Vaettir | Kournans | ConsCrafter | Ministerial
#ce ==============================================================================================================================

Global Const $GC_S_FARM_INI = @ScriptDir & "\Config\farms.ini"

Global Const $GC_I_FIBER_OUTPOST = $GC_I_MAP_ID_SAINT_ANJEKAS_SHRINE
Global Const $GC_I_FIBER_EXPLORABLE = $GC_I_MAP_ID_DRAZACH_THICKET
Global Const $GC_S_FIBER_BUILD_PLAYER = "OgcTcZ88ZSgZCSn5AiVK0R4wtEA"
Global Const $GC_S_FIBER_BUILD_PYRE = "OgcTcZ885ZCG6eObHAAAAAAAAA"
Global Const $GC_I_FIBER_SALVAGE_KITS = 3      ; kept in the bags (dragon roots / spiritwood are salvaged during runs)
Global Const $GC_I_FIBER_ID_KITS = 2            ; superior ID kits kept in the bags (gw-suite fiber default)
Global Const $GC_I_FIBER_FREE_SLOTS_MIN = 5     ; clean up the inventory at or below this many free slots
Global Const $GC_I_FIBER_PYRE = 1               ; hero number of Pyre Fierceshot

; Player skill slots (build above)
Global Const $GC_I_FIBER_SKILL_RETURN = 1
Global Const $GC_I_FIBER_SKILL_DASH = 2
Global Const $GC_I_FIBER_SKILL_SHADOW_FORM = 3
Global Const $GC_I_FIBER_SKILL_SHROUD = 4
Global Const $GC_I_FIBER_SKILL_ZOJUNS = 5
Global Const $GC_I_FIBER_SKILL_SHADOW_HASTE = 6
Global Const $GC_I_FIBER_SKILL_WHIRLING = 7
Global Const $GC_I_FIBER_SKILL_RADIANT = 8

Global $g_b_FiberScrollsDisabled = False
Global $g_i_FiberScrollsCrafted = 0

#Region Farm selection and settings
; What the bot farms right now: a ConsCrafter account farms Ministerial between two crafting runs (Craft_Shift).
Func Farm_Name()
	Local $l_s_Farm = Farm_Chosen()
	If $l_s_Farm = "ConsCrafter" And $g_b_Craft_Break Then Return "Ministerial"
	Return $l_s_Farm
EndFunc

; The farm chosen in the hub.
Func Farm_Chosen()
	Switch StringLower(IniRead($GC_S_FARM_INI, "Farms", Supply_CharacterName(), "Ministerial"))
		Case "fiber"
			Return "Fiber"
		Case "vaettir"
			Return "Vaettir"
		Case "kournans"
			Return "Kournans"
		Case "conscrafter"
			Return "ConsCrafter"
	EndSwitch
	Return "Ministerial"
EndFunc

Func Farm_IsFiber()
	Return Farm_Name() = "Fiber"
EndFunc

Func Farm_IsVaettir()
	Return Farm_Name() = "Vaettir"
EndFunc

Func Farm_IsKournans()
	Return Farm_Name() = "Kournans"
EndFunc

; Farms that keep dual vamp golds / perfect shields and salvage loot (gw-suite rules).
Func Farm_KeepsRares()
	Local $l_s_Farm = Farm_Name()
	Return $l_s_Farm = "Fiber" Or $l_s_Farm = "Vaettir"
EndFunc

; Setup function for the selected farm (start, restart, resume).
Func Farm_SetupFunc()
	Switch Farm_Name()
		Case "Fiber"
			Return "Fiber_Setup"
		Case "Vaettir"
			Return "Vaettir_Setup"
		Case "Kournans"
			Return "Kournans_Setup"
		Case "ConsCrafter"
			Return "Craft_Setup"
	EndSwitch
	Return "SetupEncounter"
EndFunc

; A skill is ready when its recharge time is zero. (Skill info "IsRecharged" only accepts a zero or exactly
; current timestamp, so it can report a recharged skill as still recharging.)
Func Farm_IsRecharged($a_i_Slot)
	Return Skill_GetSkillbarInfo($a_i_Slot, "RechargeTime") = 0
EndFunc

Func Fiber_Setting($a_s_Key, $a_v_Default)
	Return IniRead(Supply_ConfigPath(), "Fiber", $a_s_Key, $a_v_Default)
EndFunc

; Farm Options for the running farm: supply.ini [Fiber] / [Vaettir] (ports of the gw-suite checkboxes).
Func Farm_OptionOn($a_s_Key, $a_b_Default)
	Return StringLower(IniRead(Supply_ConfigPath(), Farm_Name(), $a_s_Key, $a_b_Default ? "true" : "false")) = "true"
EndFunc

; gw-suite "Golds" radio: salvage (default), sell or store gold items. Keepers are always stored.
Func Farm_GoldsMode()
	Local $l_s_Mode = StringLower(IniRead(Supply_ConfigPath(), Farm_Name(), "Golds", "Salvage"))
	If $l_s_Mode = "sell" Or $l_s_Mode = "store" Then Return $l_s_Mode
	Return "salvage"
EndFunc

Func Farm_StoresGold($a_p_Item)
	If $a_p_Item = 0 Then Return False
	Return Item_GetItemInfoByPtr($a_p_Item, "Rarity") = $GC_I_RARITY_GOLD And Farm_GoldsMode() = "store"
EndFunc

; Farm Options "Pcon Pickup" (global, every farm): model IDs from supply.ini [Pcons] PickUp.
; @extended = 1 when the hub wrote the list (otherwise the bot GUI loot checkboxes decide).
Func Farm_PconModels()
	Local $l_ai_Models[0]
	Local $l_s_List = IniRead(Supply_ConfigPath(), "Pcons", "PickUp", "<unset>")
	If $l_s_List = "<unset>" Then Return SetExtended(0, $l_ai_Models)
	Local $l_as_Parts = StringSplit($l_s_List, ",", 2) ; 2 = $STR_NOCOUNT
	For $i = 0 To UBound($l_as_Parts) - 1
		Local $l_i_Model = Int(StringStripWS($l_as_Parts[$i], 3))
		If $l_i_Model <= 0 Then ContinueLoop
		ReDim $l_ai_Models[UBound($l_ai_Models) + 1]
		$l_ai_Models[UBound($l_ai_Models) - 1] = $l_i_Model
	Next
	Return SetExtended(1, $l_ai_Models)
EndFunc

Func Fiber_Threshold()
	Local $l_i_Value = Int(Fiber_Setting("Threshold", "6500"))
	If $l_i_Value < 25 Then $l_i_Value = 6500
	Return $l_i_Value
EndFunc

Func Fiber_GoldReserve()
	Return _Max(0, Int(Fiber_Setting("GoldReserve", "30000")))
EndFunc

Func Fiber_ScrollsEnabled()
	Return StringLower(Fiber_Setting("CraftScrolls", "true")) <> "false"
EndFunc
#EndRegion Farm selection and settings

#Region Setup
; Party, builds and hard mode, then the resign spot. Called at start, after a restart and on resume.
Func Fiber_Setup()
	Local $l_i_Ping = Other_GetPing()
	Inv_SetFarmStatus()
	Sleep(500 + $l_i_Ping)

	If Map_GetMapID() <> $GC_I_FIBER_OUTPOST Then
		AddOns_Out("[FIBER] Travelling to Saint Anjeka's Shrine")
		If Not HeartbeatTravel($GC_I_FIBER_OUTPOST) Then Return SetError(1, 0, False)
	EndIf

	Ui_LeaveGroup()
	Sleep(500 + $l_i_Ping)
	Local $l_ai_Heroes[1] = [$GC_I_HERO_ID_PYRE_FIERCESHOT]
	AddOns_AddHeroes($l_ai_Heroes)
	Sleep(500 + $l_i_Ping)

	AddOns_Out("[FIBER] Loading skillbars")
	Attribute_LoadSkillTemplate($GC_S_FIBER_BUILD_PLAYER)
	Sleep(300 + $l_i_Ping)
	Attribute_LoadSkillTemplate($GC_S_FIBER_BUILD_PYRE, $GC_I_FIBER_PYRE)
	Sleep(300 + $l_i_Ping)
	AddOns_DisableHeroSkillbar($GC_I_FIBER_PYRE) ; Pyre's skills are used on command only

	Ui_SetDifficulty(True)
	Sleep(500 + $l_i_Ping)

	Return Fiber_SetUpFastWay()
EndFunc

; Zone into Drazach Thicket and straight back, so that resigning returns next to the portal.
Func Fiber_SetUpFastWay()
	AddOns_Out("[FIBER] Setting up resign")
	AddOns_MoveTo(-11336, -22580)
	If Not Fiber_Zone(-11209, -23100, $GC_I_FIBER_EXPLORABLE) Then Return SetError(2, 0, False)
	Skill_UseSkill($GC_I_FIBER_SKILL_DASH)
	If Not Fiber_Zone(-11438, 20540, $GC_I_FIBER_OUTPOST) Then Return SetError(3, 0, False)
	Return True
EndFunc

Func Fiber_Zone($a_f_X, $a_f_Y, $a_i_MapID)
	Map_InitMapIsLoaded()
	Map_Move($a_f_X, $a_f_Y, 0)
	Local $l_h_Timer = TimerInit()
	While Map_GetMapID() <> $a_i_MapID And TimerDiff($l_h_Timer) < 30000
		Sleep(250)
		If $g_b_InvRunAborted Then Return False
		If Not AddOns_GetIsMoving(-2) And Map_GetMapID() <> $a_i_MapID Then Map_Move($a_f_X, $a_f_Y, 0)
	WEnd
	If Map_GetMapID() <> $a_i_MapID Then
		AddOns_Out("[ERR] Fiber zoning timed out (map " & Map_GetMapID() & ")")
		Return False
	EndIf
	Map_WaitMapLoading($a_i_MapID)
	Return IsAlive("Fiber zoning")
EndFunc
#EndRegion Setup

#Region Run
; One farm cycle: outpost housekeeping (inventory, scroll crafting), then one run.
Func Fiber_Main()
	AddOns_PurgeHook()

	If Map_GetMapID() <> $GC_I_FIBER_OUTPOST Then
		; e.g. after a Buy Cons supply run or a scroll trip
		If Not HeartbeatStep("Fiber_Setup", "Fiber_Setup") Then
			If Quest18_ForcePauseReturn() Then Return True
			Return SetError(1, 0, False)
		EndIf
	EndIf
	If Quest18_ForcePauseReturn() Then Return True

	Fiber_StoreMaterials()

	If Fiber_NeedsInventory() Then
		If Not HeartbeatStep("Fiber_Inventory", "Fiber_Inventory") Then
			If Quest18_ForcePauseReturn() Then Return True
			Return SetError(1, 0, False)
		EndIf
		If Not HeartbeatStep("Fiber_Setup", "Fiber_Setup") Then Return SetError(1, 0, False)
	EndIf
	If Quest18_ForcePauseReturn() Then Return True

	If Fiber_ScrollsDue() Then
		If Not HeartbeatStep("Fiber_CraftScrolls", "Fiber_CraftScrolls") Then
			If Quest18_ForcePauseReturn() Then Return True
			Return SetError(1, 0, False)
		EndIf
		If Not HeartbeatStep("Fiber_Setup", "Fiber_Setup") Then Return SetError(1, 0, False)
	EndIf
	If Quest18_ForcePauseReturn() Then Return True

	AddOns_Out("[FIBER] Starting run #" & ($g_i_Count_Runs + 1))
	If Not Fiber_Zone(-11209, -23100, $GC_I_FIBER_EXPLORABLE) Then Return SetError(2, 0, False)

	$g_h_Runtime = TimerInit()
	Local $l_b_Success = Fiber_Combat()
	$g_i_Count_Runs += 1
	If Not $l_b_Success Then
		$g_i_Count_Fails += 1
		AddOns_Out("[WARN] Fiber run failed")
	EndIf

	Fiber_ResignAndReturn()
	Return True
EndFunc

Func Fiber_ResignAndReturn()
	If $g_b_InvRunAborted Or Map_GetMapID() <> $GC_I_FIBER_EXPLORABLE Then Return True
	Chat_SendChat("resign", "/")
	Local $l_h_Timer = TimerInit()
	Do
		Sleep(100)
	Until Party_GetPartyContextInfo("IsDefeated") Or TimerDiff($l_h_Timer) > 5000
	Other_PingSleep(1000)
	Map_ReturnToOutpost()
	Map_WaitMapLoading($GC_I_FIBER_OUTPOST)
	Return IsAlive("Fiber resign")
EndFunc

; Use a skill and wait until it was really used (it goes on recharge), then its aftercast; like gw-suite
; UseSkillEx. AddOns_UseSkillEx returns before the cast starts, which let later skills fire too early.
Func Farm_UseSkill($a_i_Slot, $a_v_Target = -2, $a_i_Timeout = 3000, $a_b_Report = False)
	If $g_b_InvRunAborted Then Return False
	If AddOns_GetIsDead(-2) Then Return Fiber_SkillFailed($a_i_Slot, "player is dead", $a_b_Report)
	If Not Farm_IsRecharged($a_i_Slot) Then Return Fiber_SkillFailed($a_i_Slot, "still recharging", $a_b_Report)
	Local $l_i_SkillID = Skill_GetSkillbarInfo($a_i_Slot, "SkillID")
	Local $l_f_Energy = AddOns_GetCurrentEnergy(-2), $l_i_Req = AddOns_GetEnergyReq($l_i_SkillID)
	If $l_f_Energy < $l_i_Req Then Return Fiber_SkillFailed($a_i_Slot, "energy " & Round($l_f_Energy) & " < " & $l_i_Req, $a_b_Report)
	Local $l_i_MyID = Agent_GetMyID()
	Local $l_i_TargetID = $l_i_MyID
	If $a_v_Target <> -2 Then $l_i_TargetID = Agent_ConvertID($a_v_Target)
	If $l_i_TargetID = 0 Then Return Fiber_SkillFailed($a_i_Slot, "no target", $a_b_Report)
	If $l_i_TargetID <> $l_i_MyID Then Agent_ChangeTarget($l_i_TargetID)
	Skill_UseSkill($a_i_Slot, $l_i_TargetID)
	Local $l_h_Timer = TimerInit()
	Do
		Sleep(50)
		If $g_b_InvRunAborted Then Return False
		If AddOns_GetIsDead(-2) Then Return Fiber_SkillFailed($a_i_Slot, "died while casting", $a_b_Report)
	Until Not Farm_IsRecharged($a_i_Slot) Or TimerDiff($l_h_Timer) > $a_i_Timeout
	If Farm_IsRecharged($a_i_Slot) Then
		Local $l_s_Where = ""
		If $l_i_TargetID <> $l_i_MyID Then $l_s_Where = " (target " & $l_i_TargetID & " at " & Round(AddOns_GetDistance($l_i_TargetID)) & ", allegiance " & Agent_GetAgentInfo($l_i_TargetID, "Allegiance") & ")"
		Return Fiber_SkillFailed($a_i_Slot, "not cast within " & $a_i_Timeout & "ms, skill " & $l_i_SkillID & $l_s_Where, $a_b_Report)
	EndIf
	Sleep($GC_AMX2_SKILL_DATA[$l_i_SkillID][$GC_F_SKILL_AFTERCAST] * 1000)
	Return True
EndFunc

Func Fiber_SkillFailed($a_i_Slot, $a_s_Reason, $a_b_Report)
	If $a_b_Report Then AddOns_Out("[WARN] Skill " & $a_i_Slot & " not used: " & $a_s_Reason)
	Return False
EndFunc

; gw-suite target for Return: the NPC (allegiance 6) within 1320 of the player that is nearest to the
; escort position.
Func Fiber_FindEscort()
	Local $l_ap_NPCs = AddOns_GetAgentArray_NPCLiving(-2, 1320)
	Local $l_p_Best = 0, $l_f_Best = 0x7FFFFFFF
	For $i = 1 To $l_ap_NPCs[0]
		Local $l_f_Dist = AddOns_GetDistanceToXY(-8440, 18389, $l_ap_NPCs[$i])
		If $l_f_Dist < $l_f_Best Then
			$l_f_Best = $l_f_Dist
			$l_p_Best = $l_ap_NPCs[$i]
		EndIf
	Next
	If $l_p_Best = 0 Then $l_p_Best = AddOns_GetNearestAgent_NPCLiving(-2, -1, True, -8440, 18389)
	Return $l_p_Best
EndFunc

; Movement with Dash / Zojun's Haste like gw-suite MoveRun.
Func Fiber_MoveRun($a_f_X, $a_f_Y, $a_b_UseDash = False, $a_b_UseZojuns = False)
	If AddOns_GetIsDead(-2) Or Map_GetMapID() <> $GC_I_FIBER_EXPLORABLE Then Return False
	Local $l_i_Blocked = 0
	Map_Move($a_f_X, $a_f_Y, 0)
	Fiber_SalvageOne()
	Do
		Other_PingSleep(200)
		If $g_b_InvRunAborted Then Return False
		If AddOns_GetIsDead(-2) Or Map_GetMapID() <> $GC_I_FIBER_EXPLORABLE Then Return False
		If $a_b_UseDash And Farm_IsRecharged($GC_I_FIBER_SKILL_DASH) Then
			Farm_UseSkill($GC_I_FIBER_SKILL_DASH)
		ElseIf $a_b_UseZojuns And Farm_IsRecharged($GC_I_FIBER_SKILL_ZOJUNS) _
				And Not AddOns_GetHasEffect($GC_I_SKILL_ID_DASH) And Not AddOns_GetHasEffect($GC_I_SKILL_ID_ZOJUNS_HASTE) Then
			Farm_UseSkill($GC_I_FIBER_SKILL_ZOJUNS)
		EndIf
		If Not AddOns_GetIsMoving(-2) Then
			Map_Move($a_f_X, $a_f_Y, 0)
			$l_i_Blocked += 1
		Else
			$l_i_Blocked = 0
		EndIf
	Until AddOns_GetDistanceToXY($a_f_X, $a_f_Y) < 250 Or $l_i_Blocked > 10
	Return True
EndFunc

; The Dragon Moss route from gw-suite fiber.au3. Returns True when the character survived.
Func Fiber_Combat()
	If Map_GetMapID() <> $GC_I_FIBER_EXPLORABLE Then Return False
	; Player/party pointers change every instance; PickUpLoot and other helpers need them.
	AddOns_UpdatePartyPtrs()

	Skill_UseHeroSkill($GC_I_FIBER_PYRE, 4) ; Quickening Zephyr
	Skill_UseHeroSkill($GC_I_FIBER_PYRE, 2) ; Shadow of Haste
	Skill_UseSkill($GC_I_FIBER_SKILL_DASH)
	; Return is queued and fires once the character has walked into range of the escort NPC, which takes
	; a few seconds; wait for it (up to 10 s) so Shroud and Shadow Form are not cast early.
	Farm_UseSkill($GC_I_FIBER_SKILL_RETURN, Fiber_FindEscort(), 10000)
	Farm_UseSkill($GC_I_FIBER_SKILL_SHROUD)
	Farm_UseSkill($GC_I_FIBER_SKILL_SHADOW_FORM)
	Party_CommandHero($GC_I_FIBER_PYRE, -7924, 18281)

	Fiber_MoveRun(-7086, 17979, True)
	Fiber_MoveRun(-6423, 17012, False, True)
	Fiber_MoveRun(-5404, 15538, False, True) ; far point

	Skill_UseHeroSkill($GC_I_FIBER_PYRE, 3) ; Winnowing

	Fiber_MoveRun(-6111, 17160)
	AddOns_MoveTo(-6111, 17160) ; Shadow of Haste spot
	Sleep(500)
	Farm_UseSkill($GC_I_FIBER_SKILL_SHADOW_HASTE)
	Fiber_MoveRun(-6604, 18585)
	AddOns_MoveTo(-6604, 18585) ; cancels Shadow of Haste

	Skill_UseHeroSkill($GC_I_FIBER_PYRE, 1) ; Dash
	Party_CommandHero($GC_I_FIBER_PYRE, -11329, 19792)

	Local $l_h_Deadlock = TimerInit()
	Do
		Sleep(100)
	Until Farm_IsRecharged($GC_I_FIBER_SKILL_SHADOW_FORM) Or AddOns_GetIsDead(-2) Or $g_b_InvRunAborted Or TimerDiff($l_h_Deadlock) > 30000
	Farm_UseSkill($GC_I_FIBER_SKILL_SHADOW_FORM)
	Farm_UseSkill($GC_I_FIBER_SKILL_WHIRLING)

	$l_h_Deadlock = TimerInit()
	Do
		Sleep(250)
		If AddOns_GetIsDead(-2) Then ExitLoop
	Until AddOns_GetCurrentEnergy(-2) > 15 Or $g_b_InvRunAborted Or TimerDiff($l_h_Deadlock) > 5000
	Farm_UseSkill($GC_I_FIBER_SKILL_RADIANT)

	; Wait for the balled-up moss to die, salvaging roots while waiting.
	$l_h_Deadlock = TimerInit()
	Do
		If AddOns_GetIsDead(-2) Or Not IsAlive("Fiber_Combat") Then ExitLoop
		If Not Fiber_SalvageOne(True) Then Sleep(500)
	Until AddOns_GetNumberOfAgent_EnemyLiving_NoSM(-2, 156) = 0 Or $g_b_InvRunAborted Or TimerDiff($l_h_Deadlock) > 20000

	If AddOns_GetIsDead(-2) Then
		AddOns_Out("[FIBER] Died")
		Return False
	EndIf
	AddOns_Out("[FIBER] Looting")
	Sleep(500)
	AddOns_UpdatePartyPtrs()
	PickUpLoot(2500)
	Return True
EndFunc

; Extra pickups for the fiber farm (CreatePickupSet adds these when the Fiber farm is selected):
; gw-suite fiber.au3 CanPickUpEx - materials, gems, lockpicks, black dye and event / consumable drops.
; Gold items are always picked up (CanPickUp); weapons of salvageable types are added in CanPickUp.
Func Fiber_AddPickups(ByRef $a_m_PickUpSet)
	Local $l_ai_Models[] = [$GC_I_MODELID_PLANT_FIBRES, $GC_I_MODELID_DRAGON_ROOT, $GC_I_MODELID_SPIRITWOOD_PLANK, _
		$GC_I_MODELID_MONSTROUS_EYE, $GC_I_MODELID_MONSTROUS_CLAW, $GC_I_MODELID_MONSTROUS_FANG, _
		$GC_I_MODELID_RUBY, $GC_I_MODELID_SAPPHIRE, $GC_I_MODELID_DIAMOND, $GC_I_MODELID_LOCKPICK]
	For $i = 0 To UBound($l_ai_Models) - 1
		Fiber_AddPickup($a_m_PickUpSet, $l_ai_Models[$i])
	Next
	; Pcons and event drops: the hub's global Pcon Pickup list (CreatePickupSet adds it).
	$a_m_PickUpSet["fiber"] = True ; marker (string key: AutoIt maps reject negative integer keys): CanPickUp also accepts salvageable weapon types
	If Not MapExists($a_m_PickUpSet, $GC_I_MODELID_DYE) Then
		$a_m_PickUpSet[$GC_I_MODELID_DYE] = BitOR(BitShift($GC_I_STATISTICS_TRACKER_BLACK_DYE, -16), BitAND($GC_I_EXTRAID_DYE_BLACK, 0xFFFF))
	EndIf
EndFunc

Func Fiber_AddPickup(ByRef $a_m_PickUpSet, $a_i_Model)
	If MapExists($a_m_PickUpSet, $a_i_Model) Then Return
	$a_m_PickUpSet[$a_i_Model] = BitOR(BitShift($GC_I_STATISTICS_TRACKER_NONE, -16), BitAND($GC_I_EXTRAID_ANY, 0xFFFF))
EndFunc

; Weapon types gw-suite picks up and salvages for materials.
Func Fiber_IsSalvageWeaponType($a_i_Type)
	Switch $a_i_Type
		Case $GC_I_TYPE_SHIELD, $GC_I_TYPE_OFFHAND, $GC_I_TYPE_STAFF, $GC_I_TYPE_SWORD, $GC_I_TYPE_AXE, _
				$GC_I_TYPE_WAND, $GC_I_TYPE_HAMMER, $GC_I_TYPE_DAGGERS, $GC_I_TYPE_BOW
			Return True
	EndSwitch
	Return False
EndFunc

; Weapons that are always kept (stored, never sold or salvaged): gw-suite dual vamp golds and perfect
; shields, plus every shield the Encounter farm's filter keeps. Everything else follows the item filter.
Func Fiber_IsKeeper($a_p_Item)
	If $a_p_Item = 0 Then Return False
	Local $l_i_Type = Memory_Read($a_p_Item + 0x20, "byte")
	If Not Fiber_IsSalvageWeaponType($l_i_Type) And $l_i_Type <> $GC_I_TYPE_SCYTHE And $l_i_Type <> $GC_I_TYPE_SPEAR Then Return False
	; Shields the Encounter (Ministerial) farm keeps, any rarity: its shield mod table + req/max rules.
	If $l_i_Type = $GC_I_TYPE_SHIELD And Fiber_IsEncounterShieldKeeper($a_p_Item) Then Return True
	If Item_GetItemInfoByPtr($a_p_Item, "Rarity") <> $GC_I_RARITY_GOLD Then Return False
	Local $l_s_Mods = StringUpper(Item_GetModStruct($a_p_Item))
	If $l_s_Mods = "" Then Return False
	; Dual vamp: +15% damage and vampiric strike (15^ or 14^)
	If StringInStr($l_s_Mods, "0F0038220100E820") Or StringInStr($l_s_Mods, "0E0038220100E820") Then Return True
	If $l_i_Type = $GC_I_TYPE_SHIELD Then Return Fiber_IsPerfectShield($a_p_Item, $l_s_Mods)
	Return False
EndFunc

; The shield rule of ItemFilter_CanSellToMerchant_OS (Encounter farm): a mod combination from
; $GC_AS2_SHIELD_PATTERNS on a rare skin, a req 9 shield, or a max-armor req 8 / req 7 shield.
Func Fiber_IsEncounterShieldKeeper($a_p_Item)
	If Not ItemFilter_HasPerfectMods($a_p_Item, $GC_I_TYPE_SHIELD) Then Return False
	If ItemFilter_IsRareSkin(Memory_Read($a_p_Item + 0x2C, "dword")) Then Return True
	Switch Item_GetItemReq($a_p_Item)
		Case 9
			Return True
		Case 8
			Return ItemFilter_IsMaxReq8($a_p_Item, $GC_I_TYPE_SHIELD)
		Case 7
			Return ItemFilter_IsMaxReq7($a_p_Item, $GC_I_TYPE_SHIELD)
	EndSwitch
	Return False
EndFunc

; gw-suite IsPerfectShield: max armor (16), and +30 health or +45^ench (or a good inherent) with a matching
; req <= 9 inherent / +10 vs. damage / +10 vs. monster / +1 attribute 20% mod.
Func Fiber_IsPerfectShield($a_p_Item, $a_s_Mods)
	If Item_GetItemMaxDmg($a_p_Item) <> 16 Then Return False
	Local $l_i_Req = Item_GetItemReq($a_p_Item)
	Local $l_b_Plus30 = StringInStr($a_s_Mods, "001E4823") > 0
	Local $l_b_Plus45Ench = StringInStr($a_s_Mods, "002D6823") > 0
	Local $l_b_Plus4xEnch = StringInStr($a_s_Mods, "002C6823") Or StringInStr($a_s_Mods, "002B6823") Or StringInStr($a_s_Mods, "002A6823") Or StringInStr($a_s_Mods, "00296823")
	Local $l_b_Minus2Ench = StringInStr($a_s_Mods, "2008820") > 0
	Local $l_b_Minus3Hex = StringInStr($a_s_Mods, "3009820") > 0
	Local $l_b_VsBlind = StringInStr($a_s_Mods, "DF017824") > 0
	Local $l_b_VsMonster = StringInStr($a_s_Mods, "0A004821") Or StringInStr($a_s_Mods, "0A044821") Or StringInStr($a_s_Mods, "0A084821")
	Local $l_b_VsSkeletons = StringInStr($a_s_Mods, "0A044821") > 0
	Local $l_b_VsDemonsSkel = StringInStr($a_s_Mods, "0A044821") Or StringInStr($a_s_Mods, "0A084821")
	Local $l_b_VsElement = StringInStr($a_s_Mods, "0A031821") Or StringInStr($a_s_Mods, "0A041821") Or StringInStr($a_s_Mods, "0A051821") Or StringInStr($a_s_Mods, "0A0B1821")
	Local $l_b_VsPhysical = StringInStr($a_s_Mods, "0A001821") Or StringInStr($a_s_Mods, "0A011821") Or StringInStr($a_s_Mods, "0A021821")
	Local $l_b_VsLightning = StringInStr($a_s_Mods, "0A041821") > 0
	Local $l_b_Attribute = False
	Local $l_as_Attr[] = ["0118240", "0218240", "0318240", "0418240", "0518240", "0618240", "0718240", "0818240", _
		"0918240", "0A18240", "0B18240", "0D18240", "0E18240", "0F18240", "1018240"]
	For $i = 0 To UBound($l_as_Attr) - 1
		If StringInStr($a_s_Mods, $l_as_Attr[$i]) Then $l_b_Attribute = True
	Next

	If $l_b_Plus30 Or $l_b_Plus45Ench Then
		If $l_b_VsMonster Then Return True
		If $l_i_Req <= 9 And ($l_b_VsElement Or $l_b_VsPhysical Or $l_b_Attribute Or $l_b_Minus2Ench) Then Return True
	EndIf
	If $l_i_Req <= 9 And $l_b_Minus2Ench And ($l_b_VsMonster Or $l_b_VsElement Or $l_b_VsPhysical) Then Return True
	If $l_i_Req <= 9 And $l_b_Plus4xEnch And $l_b_VsDemonsSkel Then Return True
	If $l_b_Minus3Hex And $l_b_VsSkeletons Then Return True
	If $l_b_VsBlind And ($l_b_VsSkeletons Or $l_b_VsLightning) Then Return True
	Return False
EndFunc

; Move kept weapons (Fiber_IsKeeper) into storage.
Func Fiber_StoreKeepers()
	Local $l_av2_Inv = Item_GetInventoryArray()
	For $i = 0 To UBound($l_av2_Inv, $UBOUND_ROWS) - 1
		Local $l_p_Item = $l_av2_Inv[$i][$GC_I_INVENTORY_PTR]
		Local $l_b_Keeper = Fiber_IsKeeper($l_p_Item)
		If Not $l_b_Keeper And Not Farm_StoresGold($l_p_Item) Then ContinueLoop
		Local $l_ai_Slot = AddOns_GetEmptyStorageSlot()
		If $l_ai_Slot[0] = 0 Then
			AddOns_Out("[WARN] Storage is full; keeping a rare weapon in the bags")
			Return
		EndIf
		Item_MoveItem_($l_p_Item, $l_ai_Slot[0], $l_ai_Slot[1])
		Local $l_h_Timer = TimerInit()
		While Item_GetItemBySlot($l_ai_Slot[0], $l_ai_Slot[1]) = 0 And TimerDiff($l_h_Timer) < 1500
			Sleep(20)
		WEnd
		AddOns_Out($l_b_Keeper ? "[FIBER] Stored a rare weapon (dual vamp / perfect shield)" : "[FARM] Stored a gold item (Golds: Store)")
		$g_i_Count_StoredGoldItem += 1
	Next
EndFunc
#EndRegion Run

#Region Inventory
; One salvage action (gw-suite SalvageOneThing): dragon roots / spiritwood / glacial stones first; with
; $a_b_Weapons also weapons of the salvage types. Blue, purple and gold weapons are identified first, and
; anything worth keeping (Fiber_IsKeeper, or kept by the Encounter item filter) is left for storage.
; Returns True when something was identified or salvaged.
Func Fiber_SalvageOne($a_b_Weapons = False)
	If Supply_BagCount($GC_I_MODELID_SALVAGE_KIT) = 0 Then Return False
	; Farm Options (read once per call)
	Local $l_b_Fiber = Farm_IsFiber(), $l_b_Vaettir = Farm_IsVaettir()
	Local $l_b_SalvageRoot = Not $l_b_Fiber Or Farm_OptionOn("SalvageDragonRoot", True)
	Local $l_b_KeepGlacial = $l_b_Vaettir And Farm_OptionOn("KeepGlacialStones", False)
	If $l_b_Vaettir And Not Farm_OptionOn("SalvageLoot", True) Then $a_b_Weapons = False
	Local $l_b_SalvageGolds = Farm_GoldsMode() = "salvage"
	Local $l_av2_Inv = Item_GetInventoryArray()
	Local $l_i_Weapon = 0
	For $i = 0 To UBound($l_av2_Inv, $UBOUND_ROWS) - 1
		Local $l_i_Model = $l_av2_Inv[$i][$GC_I_INVENTORY_MODELID]
		If $l_i_Model = $GC_I_MODELID_DRAGON_ROOT And Not $l_b_SalvageRoot Then ContinueLoop
		If $l_i_Model = $GC_I_MODELID_GLACIAL_STONE And $l_b_KeepGlacial Then ContinueLoop
		If $l_i_Model = $GC_I_MODELID_DRAGON_ROOT Or $l_i_Model = $GC_I_MODELID_SPIRITWOOD_PLANK Or $l_i_Model = $GC_I_MODELID_GLACIAL_STONE Then
			If Not Item_SalvageItem($l_av2_Inv[$i][$GC_I_INVENTORY_ITEMID], "Standard", "Materials") Then Return False
			Other_PingSleep(600)
			Return True
		EndIf
		If Not $a_b_Weapons Or $l_i_Weapon <> 0 Then ContinueLoop
		If Not Fiber_IsSalvageWeaponType($l_av2_Inv[$i][$GC_I_INVENTORY_ITEMTYPE]) Then ContinueLoop
		Local $l_p_Item = $l_av2_Inv[$i][$GC_I_INVENTORY_PTR]
		If Memory_Read($l_p_Item + 0x4A, "byte") = 0 Then ContinueLoop ; not salvageable
		If $l_av2_Inv[$i][$GC_I_INVENTORY_RARITY] <> $GC_I_RARITY_WHITE And Not Item_GetItemInfoByPtr($l_p_Item, "IsIdentified") Then
			; Identify first (mods decide whether it is kept); one action per call.
			If Not Fiber_HasIdKit() Then ContinueLoop
			Item_IdentifyItem($l_av2_Inv[$i][$GC_I_INVENTORY_ITEMID], "Superior")
			Other_PingSleep(250)
			Return True
		EndIf
		If $l_av2_Inv[$i][$GC_I_INVENTORY_RARITY] = $GC_I_RARITY_GOLD And Not $l_b_SalvageGolds Then ContinueLoop ; Golds: sell / store
		If Fiber_ShouldKeepWeapon($l_p_Item, $l_av2_Inv[$i][$GC_I_INVENTORY_ITEMTYPE], $l_i_Model, $l_av2_Inv[$i][$GC_I_INVENTORY_VALUE]) Then ContinueLoop
		$l_i_Weapon = $l_av2_Inv[$i][$GC_I_INVENTORY_ITEMID]
	Next
	If $l_i_Weapon = 0 Then Return False
	If Not Item_SalvageItem($l_i_Weapon, "Standard", "Materials") Then Return False
	Other_PingSleep(1000)
	Return True
EndFunc

; Weapons that are not salvaged: the farms' rare rules, or anything the Encounter item filter keeps
; (it would not sell it to the merchant).
Func Fiber_ShouldKeepWeapon($a_p_Item, $a_i_Type, $a_i_Model, $a_i_Value)
	If Fiber_IsKeeper($a_p_Item) Then Return True
	If $a_i_Value > 0 And Not ItemFilter_CanSellToMerchant_OS($a_p_Item, $a_i_Type, $a_i_Model, $a_i_Value) Then Return True
	Return False
EndFunc

Func Fiber_HasIdKit()
	Return Supply_BagCount($GC_I_MODELID_SUPERIOR_IDENTIFICATION_KIT) + Supply_BagCount($GC_I_MODELID_IDENTIFICATION_KIT) _
		+ Supply_BagCount($GC_I_MODELID_INFINITE_IDENTIFICATION_KIT) > 0
EndFunc

; Full material stacks to the material tab (then storage) after every run.
Func Fiber_StoreMaterials()
	Local $l_ai_Models[] = [$GC_I_MODELID_PLANT_FIBRES, $GC_I_MODELID_IRON, $GC_I_MODELID_DUST, $GC_I_MODELID_BONES, $GC_I_MODELID_GRANITE]
	For $i = 0 To UBound($l_ai_Models) - 1
		If Supply_BagCount($l_ai_Models[$i]) < 250 Then ContinueLoop
		Supply_DepositMatStorage($l_ai_Models[$i])
		If Supply_BagCount($l_ai_Models[$i]) >= 250 Then AddOns_DepositItemsToStorage($l_ai_Models[$i], -1, 1, True, False)
	Next
	If Supply_BagCount($GC_I_MODELID_LOCKPICK) > 0 Then AddOns_DepositItemsToStorage($GC_I_MODELID_LOCKPICK, -1, -1, True, False)
	If Farm_IsVaettir() And Farm_OptionOn("KeepGlacialStones", False) And Supply_BagCount($GC_I_MODELID_GLACIAL_STONE) > 0 Then
		AddOns_DepositItemsToStorage($GC_I_MODELID_GLACIAL_STONE, -1, -1, True, False)
	EndIf
	Fiber_StoreKeepers()
EndFunc

Func Fiber_NeedsInventory()
	If AddOns_GetEmptyInventorySlotCount() <= $GC_I_FIBER_FREE_SLOTS_MIN Then Return True
	If Supply_BagCount($GC_I_MODELID_SALVAGE_KIT) = 0 Then Return True
	Return Not Fiber_HasIdKit()
EndFunc

; Identify / sell / store with the bot's normal rules, then top up salvage kits at the same merchant.
Func Fiber_Inventory()
	AddOns_Out("[FIBER] Inventory clean-up")
	Inventory(True)
	Local $l_i_Map = Map_GetMapID()
	If Supply_BagCount($GC_I_MODELID_SALVAGE_KIT) < $GC_I_FIBER_SALVAGE_KITS Then
		If Pathing_GoMerchant($l_i_Map) Then
			Local $l_i_Tries = 0
			While Supply_BagCount($GC_I_MODELID_SALVAGE_KIT) < $GC_I_FIBER_SALVAGE_KITS And $l_i_Tries < $GC_I_FIBER_SALVAGE_KITS + 2
				$l_i_Tries += 1
				If AddOns_GetEmptyInventorySlotCount() < 2 Then ExitLoop
				Supply_KeepGold(500)
				Local $l_i_Before = Supply_BagCount($GC_I_MODELID_SALVAGE_KIT)
				If Not Merchant_BuyItem($GC_I_MODELID_SALVAGE_KIT, 1) Then ExitLoop
				Local $l_h_Timer = TimerInit()
				While Supply_BagCount($GC_I_MODELID_SALVAGE_KIT) <= $l_i_Before And TimerDiff($l_h_Timer) < 2000
					Sleep(50)
				WEnd
			WEnd
			AddOns_Out("[FIBER] Salvage kits: " & Supply_BagCount($GC_I_MODELID_SALVAGE_KIT))
		EndIf
	EndIf
	If Supply_BagCount($GC_I_MODELID_SUPERIOR_IDENTIFICATION_KIT) < $GC_I_FIBER_ID_KITS Then
		If Pathing_GoMerchant($l_i_Map) Then
			Local $l_i_IdTries = 0
			While Supply_BagCount($GC_I_MODELID_SUPERIOR_IDENTIFICATION_KIT) < $GC_I_FIBER_ID_KITS And $l_i_IdTries < $GC_I_FIBER_ID_KITS + 2
				$l_i_IdTries += 1
				If AddOns_GetEmptyInventorySlotCount() < 2 Then ExitLoop
				Supply_KeepGold(1000)
				Local $l_i_IdBefore = Supply_BagCount($GC_I_MODELID_SUPERIOR_IDENTIFICATION_KIT)
				If Not Merchant_BuyItem($GC_I_MODELID_SUPERIOR_IDENTIFICATION_KIT, 1) Then ExitLoop
				Local $l_h_IdTimer = TimerInit()
				While Supply_BagCount($GC_I_MODELID_SUPERIOR_IDENTIFICATION_KIT) <= $l_i_IdBefore And TimerDiff($l_h_IdTimer) < 2000
					Sleep(50)
				WEnd
			WEnd
			AddOns_Out("[FIBER] Superior ID kits: " & Supply_BagCount($GC_I_MODELID_SUPERIOR_IDENTIFICATION_KIT))
		EndIf
	EndIf
	Return True
EndFunc
#EndRegion Inventory

#Region Res Scrolls
Func Fiber_ScrollsDue()
	If $g_b_FiberScrollsDisabled Or Not Fiber_ScrollsEnabled() Then Return False
	Return Supply_MatOwned(1) >= Fiber_Threshold()
EndFunc

Func Fiber_ScrollCost($a_i_Scrolls, $a_i_Bones, $a_i_LotPrice)
	Local $l_i_Missing = $a_i_Scrolls * 25 - $a_i_Bones
	Local $l_i_Cost = $a_i_Scrolls * $GC_I_SUPPLY_CRAFT_FEE
	If $l_i_Missing > 0 Then $l_i_Cost += Ceiling($l_i_Missing / $GC_I_SUPPLY_TRADER_LOT) * $a_i_LotPrice
	Return $l_i_Cost
EndFunc

; Embark Beach: buy the missing bones at Shad, craft scrolls at Alcus Nailbiter, store everything.
Func Fiber_CraftScrolls()
	Local $l_i_Fiber = Supply_MatOwned(1), $l_i_Bones = Supply_MatOwned(0)
	AddOns_Out("[FIBER] Res Scrolls: " & $l_i_Fiber & " fiber, " & $l_i_Bones & " bones stored")
	AddOns_Out("[FIBER] Travelling to Embark Beach")
	If Not Map_TravelTo($GC_I_SUPPLY_EMBARK, 0, 0, 0, True) Then Return SetError(1, 0, False)
	Sleep(1000)

	; 1. Plan from the live bones price and total gold (bank + carried).
	Local $l_i_Scrolls = Floor($l_i_Fiber / 25)
	If Not Supply_Talk("Shad") Then Return SetError(2, 0, False)
	Local $l_i_Price = Supply_QuoteBuy($GC_I_MODELID_BONES)
	If $l_i_Price <= 0 And Supply_Talk("Shad") Then $l_i_Price = Supply_QuoteBuy($GC_I_MODELID_BONES)
	If $l_i_Price > 0 Then
		Supply_PublishPrices($l_i_Price, 0, 0, 0, 0, 0)
	Else
		AddOns_Out("[FIBER] Shad has no bones quote; crafting from stored bones only")
		$l_i_Scrolls = _Min($l_i_Scrolls, Floor($l_i_Bones / 25))
		$l_i_Price = 1000000000
	EndIf
	Local $l_i_Reserve = Fiber_GoldReserve()
	Local $l_i_Budget = Item_GetInventoryInfo("GoldCharacter") + Item_GetInventoryInfo("GoldStorage") - $l_i_Reserve
	If Fiber_ScrollCost($l_i_Scrolls, $l_i_Bones, $l_i_Price) > $l_i_Budget Then
		Local $l_i_Afford = 0
		While $l_i_Afford < $l_i_Scrolls And Fiber_ScrollCost($l_i_Afford + 1, $l_i_Bones, $l_i_Price) <= $l_i_Budget
			$l_i_Afford += 1
		WEnd
		$l_i_Scrolls = Floor($l_i_Afford * $GC_F_SUPPLY_TARGET_SHARE)
		AddOns_Out("[FIBER] Gold limits this trip to " & $l_i_Scrolls & " scrolls")
	EndIf
	AddOns_Out("[FIBER] Plan: " & $l_i_Scrolls & " scrolls, " & _Max(0, $l_i_Scrolls * 25 - $l_i_Bones) & " bones to buy" & _
		($l_i_Price < 1000000000 ? " at " & $l_i_Price & "g/10" : ""))

	; 2. Rounds sized to free bag slots: stored bones in, buy the rest, craft (Supply_CraftBulk
	;    withdraws the fiber batch by batch).
	Local $l_i_Made = 0
	While $l_i_Made < $l_i_Scrolls
		; bones need 1 slot per 10 scrolls; keep 4 for a fiber batch, 1 for scrolls, 1 spare
		Local $l_i_Round = _Min($l_i_Scrolls - $l_i_Made, (AddOns_GetEmptyInventorySlotCount() - 6) * 10)
		If $l_i_Round <= 0 Then
			AddOns_Out("[FIBER] Not enough free bag slots for another round")
			ExitLoop
		EndIf
		Local $l_i_Need = $l_i_Round * 25
		Supply_WithdrawMat($GC_I_MODELID_BONES, $l_i_Need - Supply_BagCount($GC_I_MODELID_BONES))
		Local $l_i_Short = $l_i_Need - Supply_BagCount($GC_I_MODELID_BONES)
		If $l_i_Short > 0 Then
			If Not Supply_Talk("Shad") Then ExitLoop
			Local $l_i_Lots = Ceiling($l_i_Short / $GC_I_SUPPLY_TRADER_LOT), $l_i_Bought = 0, $l_i_Spent = 0
			Local $l_i_Start = Supply_Count($GC_I_MODELID_BONES)
			AddOns_Out("[FIBER] Buying " & ($l_i_Lots * $GC_I_SUPPLY_TRADER_LOT) & " bones")
			For $n = 1 To $l_i_Lots
				Local $l_i_Paid = Supply_BuyLot(0, $l_i_Reserve + $GC_I_SUPPLY_CRAFT_FEE * ($l_i_Scrolls - $l_i_Made))
				If $l_i_Paid <= 0 Then ExitLoop
				$l_i_Bought += 1
				$l_i_Spent += $l_i_Paid
				If Mod($l_i_Bought, 10) = 0 And Not Supply_WaitArrival($GC_I_MODELID_BONES, $l_i_Start + ($l_i_Bought - 6) * $GC_I_SUPPLY_TRADER_LOT, 2000) Then
					AddOns_Out("[FIBER] Bones are not arriving; stopping purchases")
					ExitLoop
				EndIf
			Next
			Supply_WaitArrival($GC_I_MODELID_BONES, $l_i_Start + $l_i_Bought * $GC_I_SUPPLY_TRADER_LOT, 3000)
			Supply_KeepGold()
			AddOns_Out("[FIBER] Bought " & ($l_i_Bought * $GC_I_SUPPLY_TRADER_LOT) & " bones for " & $l_i_Spent & "g")
		EndIf
		Local $l_i_Craft = _Min($l_i_Round, Floor(Supply_BagCount($GC_I_MODELID_BONES) / 25))
		Local $l_i_Crafted = Supply_CraftBulk("Res Scrolls", $l_i_Craft)
		$l_i_Made += $l_i_Crafted
		If $l_i_Crafted < $l_i_Round Then ExitLoop
	WEnd

	; 3. Bank scrolls and leftover materials (same clean-up as the Buy Cons routine).
	Supply_CleanInventory()
	Supply_KeepGold()
	$g_i_FiberScrollsCrafted += $l_i_Made
	AddOns_Out("[FIBER] Res Scrolls done: " & $l_i_Made & " crafted (" & $g_i_FiberScrollsCrafted & " this session)")
	If $l_i_Made = 0 Then
		$g_b_FiberScrollsDisabled = True
		AddOns_Out("[WARN] No scrolls crafted; scroll crafting is off until the bot restarts")
	EndIf
	Return True
EndFunc
#EndRegion Res Scrolls
