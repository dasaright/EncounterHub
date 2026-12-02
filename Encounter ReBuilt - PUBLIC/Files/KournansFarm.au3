#include-once
#cs ==============================================================================================================================
    Kournans farm for Encounter Re:Built.
    Elementalist primary; Normal Mode; Ranger / Ritualist / Paragon heroes.
    Ported from the user-supplied Kournans.au3 to the current GWAU3 API.
#ce ==============================================================================================================================

Global Const $GC_I_KOURNANS_OUTPOST = $GC_I_MAP_ID_SUNSPEAR_SANCTUARY
Global Const $GC_I_KOURNANS_COMMAND_POST = $GC_I_MAP_ID_COMMAND_POST
Global Const $GC_I_KOURNANS_EXPLORABLE = $GC_I_MAP_ID_SUNWARD_MARCHES
Global Const $GC_I_KOURNANS_QUEST = $GC_I_QUEST_ID_FISHINABARREL

Global Const $GC_S_KOURNANS_PLAYER_BUILD = "OgdTkYG/HCHMXctUVwHC3xVI1BA"
Global Const $GC_S_KOURNANS_RANGER_BUILD = "OgATYnLjZB6C+Zn76OzGAAAA"
Global Const $GC_S_KOURNANS_RITUALIST_BUILD = "OACjAyhDJPBTy58M5CAAAAAAAA"
Global Const $GC_S_KOURNANS_PARAGON_BUILD = "OQijEqmMKO84dM92HbiH26YcMA"

; Original GWA2 range constants used by Kournans.au3.
Global Const $GC_I_KOURNANS_RANGE_EARSHOT = 1000
Global Const $GC_I_KOURNANS_RANGE_SPELLCAST = 1085
Global Const $GC_I_KOURNANS_RANGE_SPIRIT = 2500

Global Const $GC_I_KOURNANS_RANGER = $GC_I_HERO_ID_MARGRID_THE_SLY
Global Const $GC_I_KOURNANS_RITUALIST = $GC_I_HERO_ID_XANDRA
Global Const $GC_I_KOURNANS_PARAGON = $GC_I_HERO_ID_GENERAL_MORGAHN

; Player skill slots
Global Const $GC_I_KOURNANS_INTENSITY = 1
Global Const $GC_I_KOURNANS_BANNER = 2
Global Const $GC_I_KOURNANS_MINDBENDER = 3
Global Const $GC_I_KOURNANS_EARTHQUAKE = 4
Global Const $GC_I_KOURNANS_DRAGONS_STOMP = 5
Global Const $GC_I_KOURNANS_DEATHS_CHARGE = 6
Global Const $GC_I_KOURNANS_AFTERSHOCK = 7
Global Const $GC_I_KOURNANS_SHOCKWAVE = 8

; Hero skill slots
Global Const $GC_I_KOURNANS_EDGE_OF_EXTINCTION = 1
Global Const $GC_I_KOURNANS_MUDDY_TERRAIN = 5
Global Const $GC_I_KOURNANS_BRAMBLES = 3
Global Const $GC_I_KOURNANS_RITUAL_LORD = 1
Global Const $GC_I_KOURNANS_EARTHBIND = 2
Global Const $GC_I_KOURNANS_VITAL_WEAPON = 3

Global $g_b_KournansReady = False

; Called by Encounter Hub when starting, restarting, or resuming this farm.
Func Kournans_Setup()
    If Agent_GetAgentInfo(-2, "Primary") <> 6 Then
        AddOns_Out("[KOURNANS] This farm requires an Elementalist primary. Select an Elementalist character for this account.")
        Return SetError(1, 0, False)
    EndIf

    Local $l_i_Ping = Other_GetPing()
    Friend_SetOfflineStatus()
    Sleep(500 + $l_i_Ping)
    If Map_GetMapID() <> $GC_I_KOURNANS_OUTPOST Then
        AddOns_Out("[KOURNANS] Travelling to Sunspear Sanctuary")
        If Not HeartbeatTravel($GC_I_KOURNANS_OUTPOST) Then Return SetError(2, 0, False)
    EndIf

    AddOns_Out("[KOURNANS] Setting up Elementalist and heroes")
    Ui_LeaveGroup()
    Sleep(500 + $l_i_Ping)
    Local $l_ai_Heroes[3] = [$GC_I_KOURNANS_RANGER, $GC_I_KOURNANS_RITUALIST, $GC_I_KOURNANS_PARAGON]
    AddOns_AddHeroes($l_ai_Heroes)
    Sleep(700 + $l_i_Ping)
    For $i = 1 To 3
        If Party_GetMyPartyHeroInfo($i, "AgentID") = 0 Then
            AddOns_Out("[KOURNANS] Required Ranger, Ritualist, and Paragon heroes could not all be added.")
            Return SetError(3, 0, False)
        EndIf
    Next

    Attribute_LoadSkillTemplate($GC_S_KOURNANS_PLAYER_BUILD)
    Sleep(400 + $l_i_Ping)
    Attribute_LoadSkillTemplate($GC_S_KOURNANS_RANGER_BUILD, 1)
    Sleep(300 + $l_i_Ping)
    Attribute_LoadSkillTemplate($GC_S_KOURNANS_RITUALIST_BUILD, 2)
    Sleep(300 + $l_i_Ping)
    Attribute_LoadSkillTemplate($GC_S_KOURNANS_PARAGON_BUILD, 3)
    Sleep(400 + $l_i_Ping)
    AddOns_DisableHeroSkillbar(1)
    AddOns_DisableHeroSkillbar(2)

    ; Unlike Fiber and Vaettir, Kournans must always run Normal Mode.
    Ui_SetDifficulty(False)
    Sleep(500 + $l_i_Ping)
    $g_b_KournansReady = True
    AddOns_Out("[KOURNANS] Setup complete (Normal Mode)")
    Return True
EndFunc

Func Kournans_Main()
    AddOns_PurgeHook()
    If Not $g_b_KournansReady Or Map_GetMapID() <> $GC_I_KOURNANS_OUTPOST Then
        If Not HeartbeatStep("Kournans_Setup", "Kournans_Setup") Then Return SetError(1, 0, False)
    EndIf
    If Agent_GetAgentInfo(-2, "Primary") <> 6 Then
        AddOns_Out("[KOURNANS] Refusing to start: current character is not Elementalist primary.")
        Return SetError(2, 0, False)
    EndIf
    Ui_SetDifficulty(False)
    If Not Kournans_GoToCommandPost() Then Return SetError(3, 0, False)
    Local $l_b_Result = Kournans_Run()
    If Map_GetMapID() = $GC_I_KOURNANS_EXPLORABLE Then
        Kournans_ResignAndReturn()
    ElseIf Map_GetMapID() = $GC_I_KOURNANS_COMMAND_POST Then
        HeartbeatTravel($GC_I_KOURNANS_OUTPOST)
    EndIf
    Return $l_b_Result
EndFunc

; Explorable maps must be left by resigning, not by outpost travel.
Func Kournans_ResignAndReturn()
    If Map_GetMapID() <> $GC_I_KOURNANS_EXPLORABLE Then Return True
    Chat_SendChat("resign", "/")
    Local $l_h_Timer = TimerInit()
    Do
        Sleep(100)
    Until Party_GetPartyContextInfo("IsDefeated") Or TimerDiff($l_h_Timer) > 5000
    Other_PingSleep(1000)
    Map_ReturnToOutpost()
    If Not Map_WaitMapLoading($GC_I_KOURNANS_OUTPOST) Then Return False
    Return IsAlive("Kournans resign")
EndFunc

Func Kournans_GoToCommandPost()
    If Map_GetMapID() = $GC_I_KOURNANS_COMMAND_POST Then Return True
    If Map_GetMapID() <> $GC_I_KOURNANS_OUTPOST Then
        If Not HeartbeatTravel($GC_I_KOURNANS_OUTPOST) Then Return False
    EndIf

    If Quest_GetQuestInfo($GC_I_KOURNANS_QUEST, "HasQuest") Then
        If Quest_GetQuestInfo($GC_I_KOURNANS_QUEST, "IsCompleted") Then
            AddOns_Out("[KOURNANS] Fish in a Barrel is already completed; this farm requires it to remain incomplete.")
            Return False
        EndIf
        AddOns_Out("[KOURNANS] Resetting Fish in a Barrel quest")
        Quest_AbandonQuest($GC_I_KOURNANS_QUEST)
        Sleep(500)
    EndIf

    AddOns_Out("[KOURNANS] Entering Command Post")
    AddOns_MoveTo(-1500, 2000)
    AddOns_MoveTo(-600, 3700)
    Map_Move(0, 5000, 0)
    If Not Map_WaitMapLoading($GC_I_KOURNANS_COMMAND_POST, -1, 30000) Then Return False
    Return Map_GetMapID() = $GC_I_KOURNANS_COMMAND_POST
EndFunc

Func Kournans_Run()
    If Map_GetMapID() <> $GC_I_KOURNANS_COMMAND_POST Then Return False
    AddOns_MoveTo(1250, 7300)
    If Not Kournans_TalkToMargrid() Then Return False
    AddOns_MoveTo(800, 6500)
    AddOns_MoveTo(-1000, 6300)
    AddOns_MoveTo(-3200, 9000)
    Map_Move(-4000, 10000, 0)
    If Not Map_WaitMapLoading($GC_I_KOURNANS_EXPLORABLE, -1, 30000) Then Return False

    ; Start movement explicitly after the explorable has finished loading.
    ; AddOns_MoveTo uses the global map-loading flag and can return immediately
    ; when invoked after Map_WaitMapLoading has already completed.
    Sleep(1000)
    AddOns_Out("[KOURNANS] Moving from Sunward Marches entry to the Kournan spawn")
    If Not Kournans_MoveToCoordinates(13500, -4000) Then Return False
    If Not Kournans_MoveToCoordinates(11500, -2500) Then Return False

    ; Spawn agents are NPCs before aggro. Find the nearest NPC at the original
    ; spawn coordinates and move to spirit range minus 500, as in Kournans.au3.
    AddOns_Out("[KOURNANS] Locating the Kournan NPC group")
    Local $l_p_NPC = Kournans_FindSpawnNPC()
    If $l_p_NPC = 0 Then
        AddOns_Out("[KOURNANS] No Kournan NPCs appeared at the spawn after the 25-second wait")
        Return False
    EndIf
    If Not Kournans_MoveAlmostInRange($l_p_NPC, $GC_I_KOURNANS_RANGE_SPIRIT - 500) Then Return False

    Local $l_f_SafeX = Agent_GetAgentInfo(-2, "X")
    Local $l_f_SafeY = Agent_GetAgentInfo(-2, "Y")
    Ui_CommandHero(1, $l_f_SafeX, $l_f_SafeY)
    Ui_CommandHero(2, $l_f_SafeX, $l_f_SafeY)
    Ui_CommandHero(3, $l_f_SafeX, $l_f_SafeY)
    Sleep(2000)
    Kournans_CastSpirits($l_f_SafeX, $l_f_SafeY)

    ; The original furthest-NPC approach triggers aggro. Give the enemies a full
    ; 25 seconds to become hostile before treating the spawn as missing.
    Local $l_p_Group = Kournans_FindGroup()
    If $l_p_Group = 0 Then
        AddOns_Out("[KOURNANS] Kournan enemies did not appear after the original aggro approach")
        Return False
    EndIf

    Ui_CommandHero(1, 16000, -7000)
    Ui_CommandHero(2, 16000, -7000)
    Ui_CommandHero(3, 16000, -7000)
    Farm_UseSkill($GC_I_KOURNANS_INTENSITY)
    Farm_UseSkill($GC_I_KOURNANS_MINDBENDER)

    Local $l_af_Middle = Kournans_FindMiddleOfFoes()
    If Not IsArray($l_af_Middle) Then
        AddOns_Out("[KOURNANS] Could not determine the center of the spawned foes")
        Return False
    EndIf
    Local $l_p_Target = AddOns_GetNearestAgent_EnemyLiving_NoSM(-2, $GC_I_KOURNANS_RANGE_SPELLCAST, True, $l_af_Middle[0], $l_af_Middle[1])
    If $l_p_Target = 0 Then
        AddOns_Out("[KOURNANS] No foe found near the center of the spawn")
        Return False
    EndIf
    If Not Kournans_MoveAlmostInRange($l_p_Target, $GC_I_KOURNANS_RANGE_SPELLCAST) Then Return False

    Local $l_i_TargetID = Agent_ConvertID($l_p_Target)
    Agent_ChangeTarget($l_i_TargetID)
    Sleep(50)
    Farm_UseSkill($GC_I_KOURNANS_BANNER)
    Farm_UseSkill($GC_I_KOURNANS_EARTHQUAKE, $l_i_TargetID)
    Farm_UseSkill($GC_I_KOURNANS_DRAGONS_STOMP, $l_i_TargetID)
    Sleep(1500)
    Farm_UseSkill($GC_I_KOURNANS_INTENSITY)
    Sleep(1500)
    Farm_UseSkill($GC_I_KOURNANS_DEATHS_CHARGE, $l_i_TargetID)
    Farm_UseSkill($GC_I_KOURNANS_AFTERSHOCK)
    Farm_UseSkill($GC_I_KOURNANS_SHOCKWAVE)
    Sleep(2000)

    If AddOns_GetIsDead(-2) Then
        AddOns_Out("[KOURNANS] Player died during the run")
        Return False
    EndIf
    AddOns_Out("[KOURNANS] Checking drops: keeping only max-AR shields")
    AddOns_UpdatePartyPtrs()
    PickUpLoot(3000)
    Return True
EndFunc

; Wait for the spawned enemy group near the known Kournan spawn coordinates.
Func Kournans_FindGroup()
    Local $l_h_Timer = TimerInit(), $l_p_Group = 0
    Do
        If Map_GetMapID() <> $GC_I_KOURNANS_EXPLORABLE Then Return 0
        $l_p_Group = AddOns_GetNearestAgent_EnemyLiving_NoSM(-2, $GC_I_KOURNANS_RANGE_EARSHOT, True, 9600, -650)
        If $l_p_Group <> 0 Then Return $l_p_Group
        Sleep(500)
    Until TimerDiff($l_h_Timer) > 25000
    Return 0
EndFunc

Func Kournans_FindSpawnNPC()
    Local $l_h_Timer = TimerInit(), $l_p_NPC = 0
    Do
        If Map_GetMapID() <> $GC_I_KOURNANS_EXPLORABLE Then Return 0
        $l_p_NPC = AddOns_GetNearestAgent_NPCLiving(-2, $GC_I_KOURNANS_RANGE_EARSHOT, True, 9600, -650)
        If $l_p_NPC <> 0 Then Return $l_p_NPC
        Sleep(500)
    Until TimerDiff($l_h_Timer) > 25000
    Return 0
EndFunc

Func Kournans_FindMiddleOfFoes()
    Local $l_ap_Foes = AddOns_GetAgentArray_EnemyLiving_NoSM(-2, $GC_I_KOURNANS_RANGE_EARSHOT, True, 9600, -650)
    If Not IsArray($l_ap_Foes) Or $l_ap_Foes[0] = 0 Then Return SetError(1, 0, 0)
    Local $l_f_TotalX = 0, $l_f_TotalY = 0
    For $i = 1 To $l_ap_Foes[0]
        Local $l_i_AgentID = Agent_ConvertID($l_ap_Foes[$i])
        $l_f_TotalX += Agent_GetAgentInfo($l_i_AgentID, "X")
        $l_f_TotalY += Agent_GetAgentInfo($l_i_AgentID, "Y")
    Next
    Local $l_af_Middle[2] = [$l_f_TotalX / $l_ap_Foes[0], $l_f_TotalY / $l_ap_Foes[0]]
    Return $l_af_Middle
EndFunc

Func Kournans_MoveAlmostInRange($a_p_Agent, $a_f_Range = $GC_I_KOURNANS_RANGE_SPELLCAST)
    If $a_p_Agent = 0 Then Return False
    Local $l_i_AgentID = Agent_ConvertID($a_p_Agent)
    Local $l_f_TargetX = Agent_GetAgentInfo($l_i_AgentID, "X")
    Local $l_f_TargetY = Agent_GetAgentInfo($l_i_AgentID, "Y")
    Local $l_f_PlayerX = Agent_GetAgentInfo(-2, "X")
    Local $l_f_PlayerY = Agent_GetAgentInfo(-2, "Y")
    Local $l_f_DX = $l_f_PlayerX - $l_f_TargetX
    Local $l_f_DY = $l_f_PlayerY - $l_f_TargetY
    Local $l_f_Distance = Sqrt($l_f_DX * $l_f_DX + $l_f_DY * $l_f_DY)
    If $l_f_Distance <= $a_f_Range Or $l_f_Distance = 0 Then Return True
    Local $l_f_MoveX = $l_f_TargetX + ($l_f_DX / $l_f_Distance) * $a_f_Range
    Local $l_f_MoveY = $l_f_TargetY + ($l_f_DY / $l_f_Distance) * $a_f_Range
    Return Kournans_MoveToCoordinates($l_f_MoveX, $l_f_MoveY)
EndFunc

; Kournans-specific movement. Unlike AddOns_MoveTo, this does not use the
; map-loading latch, which may already be set after Map_WaitMapLoading returns.
; It repeatedly issues Map_Move until the player reaches the requested point.
Func Kournans_MoveToCoordinates($a_f_X, $a_f_Y)
    If Map_GetMapID() <> $GC_I_KOURNANS_EXPLORABLE Then Return False

    Local $l_h_Timer = TimerInit()
    Local $l_h_ProgressTimer = TimerInit()
    Local $l_f_LastX = Agent_GetAgentInfo(-2, "X")
    Local $l_f_LastY = Agent_GetAgentInfo(-2, "Y")
    Local $l_f_DX = $a_f_X - $l_f_LastX
    Local $l_f_DY = $a_f_Y - $l_f_LastY
    Local $l_f_DistanceSq = $l_f_DX * $l_f_DX + $l_f_DY * $l_f_DY
    Local $l_h_CommandTimer = TimerInit()

    If $l_f_DistanceSq <= 625 Then Return True

    AddOns_Out("[KOURNANS] Moving to waypoint (" & Round($a_f_X) & ", " & Round($a_f_Y) & ")")
    Map_Move($a_f_X, $a_f_Y, 0)

    Do
        If Map_GetMapID() <> $GC_I_KOURNANS_EXPLORABLE Then
            AddOns_Out("[KOURNANS] Movement interrupted by a map transition")
            Return False
        EndIf
        If AddOns_GetIsDead(-2) Then
            AddOns_Out("[KOURNANS] Movement stopped because the player is dead")
            Return False
        EndIf

        Local $l_f_CurrentX = Agent_GetAgentInfo(-2, "X")
        Local $l_f_CurrentY = Agent_GetAgentInfo(-2, "Y")
        Local $l_f_CurrentDX = $a_f_X - $l_f_CurrentX
        Local $l_f_CurrentDY = $a_f_Y - $l_f_CurrentY
        $l_f_DistanceSq = $l_f_CurrentDX * $l_f_CurrentDX + $l_f_CurrentDY * $l_f_CurrentDY

        If $l_f_DistanceSq <= 625 Then
            AddOns_Out("[KOURNANS] Waypoint reached")
            Return True
        EndIf

        Local $l_f_StepX = $l_f_CurrentX - $l_f_LastX
        Local $l_f_StepY = $l_f_CurrentY - $l_f_LastY
        If ($l_f_StepX * $l_f_StepX + $l_f_StepY * $l_f_StepY) >= 2500 Then
            $l_f_LastX = $l_f_CurrentX
            $l_f_LastY = $l_f_CurrentY
            $l_h_ProgressTimer = TimerInit()
        EndIf

        If TimerDiff($l_h_ProgressTimer) > 10000 Then
            AddOns_Out("[KOURNANS] Could not make progress toward waypoint (" & Round($a_f_X) & ", " & Round($a_f_Y) & ")")
            Return False
        EndIf

        If TimerDiff($l_h_Timer) > 45000 Then
            AddOns_Out("[KOURNANS] Timed out moving to waypoint (" & Round($a_f_X) & ", " & Round($a_f_Y) & ")")
            Return False
        EndIf

        If TimerDiff($l_h_CommandTimer) > 1000 Then
            Map_Move($a_f_X, $a_f_Y, 0)
            $l_h_CommandTimer = TimerInit()
        EndIf
        Sleep(250)
    Until False
EndFunc

; Kournans loot policy: accept any rarity of shield only when its armor is req + 8.
Func Kournans_CanKeepShield($a_p_Item)
    If $a_p_Item = 0 Then Return False
    If Memory_Read($a_p_Item + 0x20, "byte") <> $GC_I_TYPE_SHIELD Then Return False
    Local $l_i_Req = Item_GetItemReq($a_p_Item)
    If $l_i_Req < 0 Then Return False
    Return Item_GetItemMaxDmg($a_p_Item) = ($l_i_Req + 8)
EndFunc

Func Kournans_CastSpirits($a_f_SafeX, $a_f_SafeY)
    Skill_UseHeroSkill(1, $GC_I_KOURNANS_EDGE_OF_EXTINCTION)

    ; Match the original: choose the furthest NPC around the spawn, approach
    ; to earshot minus 50, then retreat to the saved spirit-safe coordinates.
    Local $l_ap_NPCs = AddOns_GetAgentArray_NPCLiving(-2, $GC_I_KOURNANS_RANGE_EARSHOT, True, 9600, -650)
    Local $l_p_FurthestNPC = 0, $l_f_FurthestDistance = -1
    For $i = 1 To $l_ap_NPCs[0]
        Local $l_i_NPCID = Agent_ConvertID($l_ap_NPCs[$i])
        Local $l_f_NPCX = Agent_GetAgentInfo($l_i_NPCID, "X")
        Local $l_f_NPCY = Agent_GetAgentInfo($l_i_NPCID, "Y")
        Local $l_f_DX = $l_f_NPCX - 9600
        Local $l_f_DY = $l_f_NPCY + 650
        Local $l_f_Distance = $l_f_DX * $l_f_DX + $l_f_DY * $l_f_DY
        If $l_f_Distance > $l_f_FurthestDistance Then
            $l_f_FurthestDistance = $l_f_Distance
            $l_p_FurthestNPC = $l_ap_NPCs[$i]
        EndIf
    Next
    If $l_p_FurthestNPC <> 0 Then Kournans_MoveAlmostInRange($l_p_FurthestNPC, $GC_I_KOURNANS_RANGE_EARSHOT - 50)

    Kournans_MoveToCoordinates($a_f_SafeX, $a_f_SafeY)
    Sleep(4000)
    Skill_UseHeroSkill(1, $GC_I_KOURNANS_MUDDY_TERRAIN)
    Sleep(6000)
    Skill_UseHeroSkill(1, $GC_I_KOURNANS_BRAMBLES)
    Sleep(3000)
    Skill_UseHeroSkill(2, $GC_I_KOURNANS_RITUAL_LORD)
    Skill_UseHeroSkill(2, $GC_I_KOURNANS_EARTHBIND)
    Sleep(1500)
    Skill_UseHeroSkill(2, $GC_I_KOURNANS_VITAL_WEAPON, Agent_GetMyID())
    Sleep(1500)
EndFunc

Func Kournans_TalkToMargrid()
    Local $l_p_Margrid = AddOns_GetNearestAgent_NPCLiving(-2, -1, True, 1250, 7300)
    If $l_p_Margrid = 0 Then
        AddOns_Out("[KOURNANS] Margrid was not found; cannot accept Fish in a Barrel")
        Return False
    EndIf
    Agent_GoNPC($l_p_Margrid)
    Sleep(800)
    If Not Quest_GetQuestInfo($GC_I_KOURNANS_QUEST, "HasQuest") Then
        Quest_AcceptQuest($GC_I_KOURNANS_QUEST)
        Sleep(500)
    EndIf
    Return True
EndFunc
