#include-once

#Region DllStructs
; #GLOBALS - OFFSETS# ===========================================================================================================
;PartyInfo Offsets
Global Const $GC_I_STRIDE_PARTY_PLAYER_ARRAY = 0xC
Global Const $GC_I_STRIDE_PARTY_HERO_ARRAY = 0x18
Global Const $GC_I_STRIDE_PARTY_HENCHMAN_ARRAY = 0x34
;PlayerInfo Offsets
Global Const $GC_I_STRIDE_WORLD_PLAYER_ARRAY = 0x50
Global Const $GC_I_OFFSET_PLAYER_APPEARANCE_BITMAP = 0x10
Global Const $GC_I_OFFSET_PLAYER_FLAGS = 0x14
Global Const $GC_I_OFFSET_PLAYER_PRIMARY = 0x18
Global Const $GC_I_OFFSET_PLAYER_SECONDARY = 0x1C
Global Const $GC_I_OFFSET_PLAYER_NAME = 0x28
Global Const $GC_I_OFFSET_PLAYER_PARTY_LEADER_PLAYERNUMBER = 0x2C
Global Const $GC_I_OFFSET_PLAYER_ACTIVE_TITLE = 0x30
Global Const $GC_I_OFFSET_PLAYER_ACTIVE_CHALLENGE = 0x34
Global Const $GC_I_OFFSET_PLAYER_PLAYERNUMBER = 0x38
Global Const $GC_I_OFFSET_PLAYER_PARTY_SIZE = 0x3C 
; AgentInfo Offsets
Global Const $GC_I_OFFSET_AGENT_POS_X = 0x74
Global Const $GC_I_OFFSET_AGENT_POS_Y = 0x78
Global Const $GC_I_OFFSET_AGENT_TYPE = 0x9C
Global Const $GC_I_OFFSET_AGENT_MOVE_X = 0xA0
Global Const $GC_I_OFFSET_AGENT_MOVE_Y = 0xA4
Global Const $GC_I_OFFSET_AGENT_OWNER = 0xC4
Global Const $GC_I_OFFSET_AGENT_ITEM_ID = 0xC8
Global Const $GC_I_OFFSET_AGENT_PLAYERNUMBER = 0xF4
Global Const $GC_I_OFFSET_AGENT_ENERGY_PERCENT = 0x120
Global Const $GC_I_OFFSET_AGENT_ENERGY_MAX = 0x124
Global Const $GC_I_OFFSET_AGENT_HP_PERCENT = 0x134
Global Const $GC_I_OFFSET_AGENT_EFFECTS = 0x13C
Global Const $GC_I_OFFSET_AGENT_MODEL_STATE = 0x158
Global Const $GC_I_OFFSET_AGENT_ALLEGIANCE = 0x1B5
Global Const $GC_I_OFFSET_AGENT_WEAPON_TYPE = 0x1B6
Global Const $GC_I_OFFSET_AGENT_CAST = 0x1B8
; SkillbarInfo Offsets
Global Const $GC_I_STRIDE_SKILLBAR_ARRAY = 0xBC
Global Const $GC_I_OFFSET_SKILLBAR_CASTING = 0xB0
Global Const $GC_I_STRIDE_SKILLSLOTS = 0x14
Global Const $GC_I_OFFSET_SKILLSLOT_ADRENALINE = 0x4
Global Const $GC_I_OFFSET_SKILLSLOT_RECHARGE = 0xC
; Item Offsets
Global Const $GC_I_OFFSET_ITEM_EXTRA_ID = 0x22
Global Const $GC_I_OFFSET_ITEM_FLAGS = 0x28
Global Const $GC_I_OFFSET_ITEM_MODEL_ID = 0x2C
Global Const $GC_I_OFFSET_ITEM_RARITY = 0x38
Global Const $GC_I_OFFSET_ITEM_QUANTITY = 0x4C
Global Const $GC_I_OFFSET_ITEM_BAGPTR = 0xC
; ===============================================================================================================================

; #GLOBALS - DLLSTRUCTS# ========================================================================================================
; Agent - PlayerInfo
Global $g_d_PlayerStruct = DllStructCreate( _
    "byte[" & $GC_I_OFFSET_AGENT_ENERGY_PERCENT  & "];float energyPercent;dword energyMax;" & _
    "byte[" & ($GC_I_OFFSET_AGENT_EFFECTS - ($GC_I_OFFSET_AGENT_ENERGY_MAX + 4)) & "];dword effects;" & _
    "byte[" & ($GC_I_OFFSET_AGENT_MODEL_STATE - ($GC_I_OFFSET_AGENT_EFFECTS + 4)) & "];dword modelState;" & _
    "byte[" & ($GC_I_OFFSET_AGENT_CAST - ($GC_I_OFFSET_AGENT_MODEL_STATE + 4)) & "];short cast" _
)
Global $g_i_PlayerStructSize = DllStructGetSize($g_d_PlayerStruct)
; Agent - MoveXY
Global $g_d_MoveXYStruct = DllStructCreate( _
    "byte[" & $GC_I_OFFSET_AGENT_MOVE_X & "];float moveX; float moveY" _
)
Global $g_i_MoveXYStructSize = DllStructGetSize($g_d_MoveXYStruct)
; Agent - PosXY
Global $g_d_PosXYStruct = DllStructCreate( _
    "byte[" & $GC_I_OFFSET_AGENT_POS_X & "];float posX; float posY" _
)
Global $g_i_PosXYStructSize = DllStructGetSize($g_d_PosXYStruct)
; Agent - Casting
Global $g_d_CastStateStruct = DllStructCreate( _
    "byte[" & $GC_I_OFFSET_AGENT_MODEL_STATE & "];dword modelState;" & _
    "byte[" & ($GC_I_OFFSET_AGENT_CAST - ($GC_I_OFFSET_AGENT_MODEL_STATE + 4)) & "];short cast" _
)
Global $g_i_CastStateStructSize = DllStructGetSize($g_d_CastStateStruct)
; Agent - Moving
Global $g_d_MoveStateStruct = DllStructCreate( _
    "byte[" & $GC_I_OFFSET_AGENT_MOVE_X & "];float moveX;float moveY" & _
    "byte[" & ($GC_I_OFFSET_AGENT_MODEL_STATE - ($GC_I_OFFSET_AGENT_MOVE_Y + 4)) & "];dword modelState" _
)
Global $g_i_MoveStateStructSize = DllStructGetSize($g_d_MoveStateStruct)
; Agent - Energy
Global $g_d_EnergyStruct = DllStructCreate( _
    "byte[" & $GC_I_OFFSET_AGENT_ENERGY_PERCENT & "];float energyPercent;dword energyMax" _
)
Global $g_i_EnergyStructSize = DllStructGetSize($g_d_EnergyStruct)
; Agent - HP
Global $g_d_HealthStruct = DllStructCreate( _
    "byte[" & $GC_I_OFFSET_AGENT_HP_PERCENT & "];float hpPercent;dword hpMax" _
)
Global $g_i_HealthStructSize = DllStructGetSize($g_d_HealthStruct)
; Agent - AgentInfo
Global $g_d_InfoStruct = DllStructCreate( _
    "byte[" & $GC_I_OFFSET_AGENT_POS_X & "];" & "float posX;float posY;"	& _
    "byte[" & ($GC_I_OFFSET_AGENT_TYPE - ($GC_I_OFFSET_AGENT_POS_Y + 4)) & "];" & "long type;" & _
    "byte[" & ($GC_I_OFFSET_AGENT_OWNER - ($GC_I_OFFSET_AGENT_TYPE + 4)) & "];" & "long owner;dword itemID;" & _
    "byte[" & ($GC_I_OFFSET_AGENT_PLAYERNUMBER - ($GC_I_OFFSET_AGENT_ITEM_ID + 4)) & "];" & "short player;" & _
    "byte[" & ($GC_I_OFFSET_AGENT_EFFECTS - ($GC_I_OFFSET_AGENT_PLAYERNUMBER + 2)) & "];" & "dword effects;" & _
    "byte[" & ($GC_I_OFFSET_AGENT_ALLEGIANCE - ($GC_I_OFFSET_AGENT_EFFECTS + 4)) & "];" & "byte allegiance" _
)
Global $g_i_InfoStructSize = DllStructGetSize($g_d_InfoStruct)
; Agent - Effects
Global $g_d_EffectsStruct = DllStructCreate( _
    "byte[" & $GC_I_OFFSET_AGENT_POS_X & "];float posX;float posY;" & _
    "byte[" & ($GC_I_OFFSET_AGENT_EFFECTS - ($GC_I_OFFSET_AGENT_POS_Y + 4)) & "];dword effects" _
)
Global $g_i_EffectsStructSize = DllStructGetSize($g_d_EffectsStruct)
; Agent - AgentOwner
Global $g_d_OwnerStruct = DllStructCreate( _
    "byte[" & $GC_I_OFFSET_AGENT_POS_X & "];" & "float posX;float posY;" & _
    "byte[" & ($GC_I_OFFSET_AGENT_OWNER - ($GC_I_OFFSET_AGENT_POS_Y + 4)) & "];long owner" _
)
Global $g_i_OwnerStructSize = DllStructGetSize($g_d_OwnerStruct)
; Agent - HeroOwner
Global $g_d_HeroOwnerStruct = DllStructCreate( _
    "long agentID;long owner;long heroID" _
)
Global $g_i_HeroOwnerStructSize = DllStructGetSize($g_d_HeroOwnerStruct)
; Skillbar - SkillSlotInfo
Global $g_d_SkillSlotStruct = DllStructCreate( _
    "byte[" & $GC_I_OFFSET_SKILLSLOT_ADRENALINE & "];dword adrenaline;" & _
    "byte[" & ($GC_I_OFFSET_SKILLSLOT_RECHARGE - ($GC_I_OFFSET_SKILLSLOT_ADRENALINE + 4)) & "];dword recharge;dword skillID" _
)
Global $g_i_SkillSlotStructSize = DllStructGetSize($g_d_SkillSlotStruct)
; ===============================================================================================================================
#EndRegion DllStructs

#Region Logging
; #GLOBALS - LOGGING# ===========================================================================================================
; Logging output parameters
Global $g_h_OutputStream
Global $g_i_MaxLines = 1000
Global $g_s_LogFile, $g_h_Log = -1
; ===============================================================================================================================

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_SetOutput
; Description....: Sets the target edit control used for console-style output and scrolling.
; Syntax.........: AddOns_SetOutput ( $a_h_Edit )
; Parameters.....: $a_h_Edit - Handle : Edit control handle to receive log lines.
; Return values..: None (procedure)
; Author.........: KleuTSchi
; Remarks........: - Stores the handle in $g_h_OutputStream; must be set before AddOns_Out().
; Related........: AddOns_InitLog, AddOns_Out
; ===============================================================================================================================
Func AddOns_SetOutput($a_h_Edit)
    $g_h_OutputStream = $a_h_Edit
EndFunc   ;==>AddOns_SetOutput

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_Out
; Description....: Appends a timestamped line to the output control and optional log file,
;                  trims excess lines, and keeps the caret in view.
; Syntax.........: AddOns_Out ( $a_s_Msg )
; Parameters.....: $a_s_Msg - String : Message text (a CRLF is added automatically).
; Return values..: None (procedure)
; Author.........: KleuTSchi
; Remarks........: - Timestamp format: "[HH:MM] ". Trims from the top when line count exceeds
;                    $g_i_MaxLines. Uses caret scroll to follow new output.
;                  - Writes to $g_h_Log when valid (≥ 0). Requires AddOns_SetOutput() first.
; Related........: AddOns_CloseLog, AddOns_InitLog, AddOns_SetOutput, FileWrite, _
;                  _GUICtrlEdit_AppendText, _GUICtrlEdit_GetLineCount, _GUICtrlEdit_GetTextLen, _GUICtrlEdit_LineIndex,
;                  _GUICtrlEdit_LineScroll, _GUICtrlEdit_ReplaceSel, _GUICtrlEdit_Scroll, _GUICtrlEdit_SetSel, _GUICtrlEdit_SetText       
; ===============================================================================================================================
Func AddOns_Out($a_s_Msg)
    Local $l_h_Console = $g_h_OutputStream
    Local $l_s_Line = "[" & @HOUR & ":" & @MIN & "] " & $a_s_Msg & @CRLF

    _GUICtrlEdit_AppendText($l_h_Console, $l_s_Line)
    If $g_h_Log <> -1 Then FileWrite($g_h_Log, $l_s_Line)

    Local $l_i_Count = _GUICtrlEdit_GetLineCount($l_h_Console)
    If $l_i_Count > $g_i_MaxLines Then
        Local $l_i_Excess = $l_i_Count - $g_i_MaxLines
        Local $l_i_KeepIdx = _GUICtrlEdit_LineIndex($l_h_Console, $l_i_Excess)
        If $l_i_KeepIdx = -1 Then
            _GUICtrlEdit_SetText($l_h_Console, "")
        Else
            _GUICtrlEdit_SetSel($l_h_Console, 0, $l_i_KeepIdx)
            _GUICtrlEdit_ReplaceSel($l_h_Console, "")
            _GUICtrlEdit_LineScroll($l_h_Console, 0, -$l_i_Excess)
        EndIf
    EndIf

    Local $l_i_Len = _GUICtrlEdit_GetTextLen($l_h_Console)
    _GUICtrlEdit_SetSel($l_h_Console, $l_i_Len, $l_i_Len)
    _GUICtrlEdit_Scroll($l_h_Console, $SB_SCROLLCARET)
EndFunc   ;==>AddOns_Out

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_InitLog
; Description....: Opens (truncates) a log file for append output and lifts the GUI edit text
;                  limit to near-INT_MAX for long sessions.
; Syntax.........: AddOns_InitLog ( $a_s_LogFile )
; Parameters.....: $a_s_LogFile - String : Full path to the log file.
; Return values..: None (procedure)
; Author.........: KleuTSchi
; Remarks........: - Deletes existing file, then opens with $FO_APPEND. Stores handle in $g_h_Log.
;                  - Requires a valid $g_h_OutputStream to apply _GUICtrlEdit_SetLimitText().
; Related........: AddOns_CloseLog, AddOns_Out, AddOns_SetOutput, _GUICtrlEdit_SetLimitText, FileDelete, FileOpen
; ===============================================================================================================================
Func AddOns_InitLog($a_s_LogFile)
    $g_s_LogFile = $a_s_LogFile

    FileDelete($g_s_LogFile)
    $g_h_Log = FileOpen($g_s_LogFile, $FO_APPEND)

    _GUICtrlEdit_SetLimitText($g_h_OutputStream, 0x7FFFFFFE)
EndFunc   ;==>AddOns_InitLog

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_CloseLog
; Description....: Flushes and closes the active log file handle if open.
; Syntax.........: AddOns_CloseLog ( )
; Parameters.....: None
; Return values..: None (procedure)
; Author.........: KleuTSchi
; Remarks........: - Safely no-ops when $g_h_Log is already -1; resets it to -1 after close.
; Related........: AddOns_InitLog, AddOns_Out, FileClose
; ===============================================================================================================================
Func AddOns_CloseLog()
    If $g_h_Log <> -1 Then FileClose($g_h_Log)
    $g_h_Log = -1
EndFunc   ;==>AddOns_CloseLog
#EndRegion Logging

#Region Util
; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_PurgeHook
; Description....: Performs a short “purge cycle” depending on the current render state.
;                  - If rendering is enabled: ensures the GW window is shown.
;                  - If rendering is disabled: hides the GW window if shown, briefly enables rendering,
;                    waits, disables rendering again, then trims/clears process working set via
;                    Memory_Clear().
; Syntax.........: AddOns_PurgeHook ( [ $a_i_Time = 5000 ] )
; Parameters.....: $a_i_Time - Int : Delay in milliseconds used as the wait time during the
;                               purge cycle (default: 5000).
; Return values..: None
; Author.........: KleuTSchi
; Remarks........: - Memory_Clear() is executed only when rendering is currently disabled.
;                  - Window visibility is toggled to match the render state (show when rendered,
;                    hide when non-rendered).
; Related........: Ui_GetRenderEnabled, Ui_EnableRendering, Ui_DisableRendering, Memory_Clear
; ===============================================================================================================================
Func AddOns_PurgeHook($a_i_Time = 5000)
    If Ui_GetRenderEnabled() Then
        If Not BitAND(WinGetState($g_h_GWWindow), $WIN_STATE_VISIBLE) Then WinSetState($g_h_GWWindow, "", @SW_SHOW)
    Else
        If BitAND(WinGetState($g_h_GWWindow), $WIN_STATE_VISIBLE) Then WinSetState($g_h_GWWindow, "", @SW_HIDE)
        Ui_EnableRendering()
        Sleep($a_i_Time)
        Ui_DisableRendering()
        Memory_Clear()
    EndIf
EndFunc ;==> AddOns_PurgeHook

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_ConvertFlatTo2DArray
; Description....: Converts a flat paired list [x1,y1,x2,y2,...] into an Nx2 array
;                  [[x,y],...].
; Syntax.........: AddOns_ConvertFlatTo2DArray ( $a_av_Flat )
; Parameters.....: $a_av_Flat - Array : Flat list of numbers whose length must be even.
; Return values..: Success - Nx2 array of coordinates.
;                  Failure - 0 with @error set to:
;                            1 -> Odd number of elements in $a_av_Flat
; Author.........: KleuTSchi
; Remarks........: - Output shape is [rows][2]; row count equals UBound($a_av_Flat) / 2.
; Related........: AddOns_CreateMapFromArray, Pathing_AddPreludeToRoute, Pathing_AddRouteToMap
; ===============================================================================================================================
Func AddOns_ConvertFlatTo2DArray($a_av_Flat)
    Local $l_i_Total = UBound($a_av_Flat)
    If Mod($l_i_Total, 2) <> 0 Then Return SetError(1, 0, 0)

    Local $l_i_Rows = $l_i_Total / 2
    Local $l_av2_Nx2[$l_i_Rows][2]

    Local $l_i_Idx = 0
    For $i = 0 To $l_i_Rows - 1
        $l_av2_Nx2[$i][0] = $a_av_Flat[$l_i_Idx]
        $l_av2_Nx2[$i][1] = $a_av_Flat[$l_i_Idx + 1]
        $l_i_Idx += 2
    Next
    Return $l_av2_Nx2
EndFunc   ;==>AddOns_ConvertFlatTo2DArray

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_CreateMapFromArray
; Description....: Builds a map (dictionary) from an Nx2 array where the first column is
;                  the key and the second column is the value.
; Syntax.........: AddOns_CreateMapFromArray ( $a_av2_Array )
; Parameters.....: $a_av2_Array - Nx2 Array : [[key,value], ...].
; Return values..: Map - AutoIt map with keys from column 0 and values from column 1.
; Author.........: KleuTSchi
; Remarks........: - On duplicate keys, later rows overwrite earlier entries.
; Related........: AddOns_ConvertFlatTo2DArray
; ===============================================================================================================================
Func AddOns_CreateMapFromArray($a_av2_Array)
    Local $l_m_Map[]
    For $i = 0 To UBound($a_av2_Array) - 1
        $l_m_Map[$a_av2_Array[$i][0]] = $a_av2_Array[$i][1]
    Next
    Return $l_m_Map
EndFunc   ;==>AddOns_CreateMapFromArray
#EndRegion Util

#Region MapIsLoaded
; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_DialogLoad
; Description....: Sends a dialog and waits for the map-load to complete.
; Syntax.........: AddOns_DialogLoad ( $a_i_DialogID )
; Parameters.....: $a_i_DialogID - Integer : Dialog identifier passed to Ui_Dialog().
; Return values..: Success - True
;                  Failure - False (propagated from Map_WaitMapIsLoaded())
; Author.........: KleuTSchi
; Remarks........: - Convenience wrapper: initialize "map is loaded", fire dialog, then wait.
; Related........: Map_InitMapIsLoaded, Map_WaitMapIsLoaded, Ui_Dialog
; ===============================================================================================================================
Func AddOns_DialogLoad($a_i_DialogID)
    Map_InitMapIsLoaded()
    Ui_Dialog($a_i_DialogID)
    Return Map_WaitMapIsLoaded()
EndFunc   ;==>AddOns_DialogLoad
#EndRegion MapIsLoaded

#Region GameWindows
; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_CloseAllPanels
; Description....: Closes all in-game UI panels.
; Syntax.........: AddOns_CloseAllPanels ( )
; Parameters.....: None
; Return values..: 0
; Author.........: KleuTSchi
; Remarks........: Calls Core_PerformAction with $GC_I_CONTROL_PANEL_CLOSE_ALL_PANELS and $GC_I_CONTROL_TYPE_ACTIVATE.
; Related........: Core_PerformAction
; ===============================================================================================================================
Func AddOns_CloseAllPanels()
	Return Core_PerformAction($GC_I_CONTROL_PANEL_CLOSE_ALL_PANELS, $GC_I_CONTROL_TYPE_ACTIVATE)
EndFunc   ;==>AddOns_CloseAllPanels

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_ToggleHeroWindow
; Description....: Opens/closes the Hero window.
; Syntax.........: AddOns_ToggleHeroWindow ( )
; Parameters.....: None
; Return values..: 0
; Author.........: KleuTSchi
; Remarks........: Uses $GC_I_CONTROL_PANEL_OPEN_HERO with $GC_I_CONTROL_TYPE_ACTIVATE.
; Related........: Core_PerformAction
; ===============================================================================================================================
Func AddOns_ToggleHeroWindow()
	Return Core_PerformAction($GC_I_CONTROL_PANEL_OPEN_HERO, $GC_I_CONTROL_TYPE_ACTIVATE)
EndFunc   ;==>AddOns_ToggleHeroWindow

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_ToggleInventory
; Description....: Opens/closes the Inventory window.
; Syntax.........: AddOns_ToggleInventory ( )
; Parameters.....: None
; Return values..: 0
; Author.........: KleuTSchi
; Remarks........: Uses $GC_I_CONTROL_INVENTORY_OPEN_INVENTORY with $GC_I_CONTROL_TYPE_ACTIVATE.
; Related........: Core_PerformAction
; ===============================================================================================================================
Func AddOns_ToggleInventory()
	Return Core_PerformAction($GC_I_CONTROL_INVENTORY_OPEN_INVENTORY, $GC_I_CONTROL_TYPE_ACTIVATE)
EndFunc   ;==>AddOns_ToggleInventory

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_ToggleAllBags
; Description....: Shows/hides all bag panels in the Inventory.
; Syntax.........: AddOns_ToggleAllBags ( )
; Parameters.....: None
; Return values..: 0
; Author.........: KleuTSchi
; Remarks........: Uses $GC_I_CONTROL_INVENTORY_TOGGLE_ALL_BAGS with $GC_I_CONTROL_TYPE_ACTIVATE.
; Related........: Core_PerformAction
; ===============================================================================================================================
Func AddOns_ToggleAllBags()
	Return Core_PerformAction($GC_I_CONTROL_INVENTORY_TOGGLE_ALL_BAGS, $GC_I_CONTROL_TYPE_ACTIVATE)
EndFunc   ;==>AddOns_ToggleAllBags

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_ToggleWorldMap
; Description....: Opens/closes the World Map panel.
; Syntax.........: AddOns_ToggleWorldMap ( )
; Parameters.....: None
; Return values..: 0
; Author.........: KleuTSchi
; Remarks........: Uses $GC_I_CONTROL_PANEL_OPEN_WORLD_MAP with $GC_I_CONTROL_TYPE_ACTIVATE.
; Related........: Core_PerformAction
; ===============================================================================================================================
Func AddOns_ToggleWorldMap()
	Return Core_PerformAction($GC_I_CONTROL_PANEL_OPEN_WORLD_MAP, $GC_I_CONTROL_TYPE_ACTIVATE)
EndFunc   ;==>AddOns_ToggleWorldMap

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_ToggleOptions
; Description....: Opens/closes the Options panel.
; Syntax.........: AddOns_ToggleOptions ( )
; Parameters.....: None
; Return values..: 0
; Author.........: KleuTSchi
; Remarks........: Uses $GC_I_CONTROL_PANEL_OPEN_OPTIONS with $GC_I_CONTROL_TYPE_ACTIVATE.
; Related........: Core_PerformAction
; ===============================================================================================================================
Func AddOns_ToggleOptions()
	Return Core_PerformAction($GC_I_CONTROL_PANEL_OPEN_OPTIONS, $GC_I_CONTROL_TYPE_ACTIVATE)
EndFunc   ;==>AddOns_ToggleOptions

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_ToggleQuestWindow
; Description....: Opens/closes the Quest log panel.
; Syntax.........: AddOns_ToggleQuestWindow ( )
; Parameters.....: None
; Return values..: 0
; Author.........: KleuTSchi
; Remarks........: Uses $GC_I_CONTROL_PANEL_OPEN_QUEST with $GC_I_CONTROL_TYPE_ACTIVATE.
; Related........: Core_PerformAction
; ===============================================================================================================================
Func AddOns_ToggleQuestWindow()
	Return Core_PerformAction($GC_I_CONTROL_PANEL_OPEN_QUEST, $GC_I_CONTROL_TYPE_ACTIVATE)
EndFunc   ;==>AddOns_ToggleQuestWindow

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_ToggleSkillWindow
; Description....: Opens/closes the Skills & Attributes panel.
; Syntax.........: AddOns_ToggleSkillWindow ( )
; Parameters.....: None
; Return values..: 0
; Author.........: KleuTSchi
; Remarks........: Uses $GC_I_CONTROL_PANEL_OPEN_SKILLS_AND_ATTRIBUTES with $GC_I_CONTROL_TYPE_ACTIVATE.
; Related........: Core_PerformAction
; ===============================================================================================================================
Func AddOns_ToggleSkillWindow()
	Return Core_PerformAction($GC_I_CONTROL_PANEL_OPEN_SKILLS_AND_ATTRIBUTES, $GC_I_CONTROL_TYPE_ACTIVATE)
EndFunc   ;==>AddOns_ToggleSkillWindow

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_ToggleMissionMap
; Description....: Opens/closes the Mission Map panel.
; Syntax.........: AddOns_ToggleMissionMap ( )
; Parameters.....: None
; Return values..: 0
; Author.........: KleuTSchi
; Remarks........: Uses $GC_I_CONTROL_PANEL_OPEN_MISSION_MAP with $GC_I_CONTROL_TYPE_ACTIVATE.
; Related........: Core_PerformAction
; ===============================================================================================================================
Func AddOns_ToggleMissionMap()
	Return Core_PerformAction($GC_I_CONTROL_PANEL_OPEN_MISSION_MAP, $GC_I_CONTROL_TYPE_ACTIVATE)
EndFunc   ;==>AddOns_ToggleMissionMap

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_ToggleFriendList
; Description....: Opens/closes the Friends list panel.
; Syntax.........: AddOns_ToggleFriendList ( )
; Parameters.....: None
; Return values..: 0
; Author.........: KleuTSchi
; Remarks........: Uses $GC_I_CONTROL_PANEL_OPEN_FRIENDS with $GC_I_CONTROL_TYPE_ACTIVATE.
; Related........: Core_PerformAction
; ===============================================================================================================================
Func AddOns_ToggleFriendList()
	Return Core_PerformAction($GC_I_CONTROL_PANEL_OPEN_FRIENDS, $GC_I_CONTROL_TYPE_ACTIVATE)
EndFunc   ;==>AddOns_ToggleFriendList

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_ToggleGuildWindow
; Description....: Opens/closes the Guild panel.
; Syntax.........: AddOns_ToggleGuildWindow ( )
; Parameters.....: None
; Return values..: 0
; Author.........: KleuTSchi
; Remarks........: Uses $GC_I_CONTROL_PANEL_OPEN_GUILD with $GC_I_CONTROL_TYPE_ACTIVATE.
; Related........: Core_PerformAction
; ===============================================================================================================================
Func AddOns_ToggleGuildWindow()
	Return Core_PerformAction($GC_I_CONTROL_PANEL_OPEN_GUILD, $GC_I_CONTROL_TYPE_ACTIVATE)
EndFunc   ;==>AddOns_ToggleGuildWindow

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_TogglePartyWindow
; Description....: Opens/closes the Party panel.
; Syntax.........: AddOns_TogglePartyWindow ( )
; Parameters.....: None
; Return values..: 0
; Author.........: KleuTSchi
; Remarks........: Uses $GC_I_CONTROL_PANEL_OPEN_PARTY with $GC_I_CONTROL_TYPE_ACTIVATE.
; Related........: Core_PerformAction
; ===============================================================================================================================
Func AddOns_TogglePartyWindow()
	Return Core_PerformAction($GC_I_CONTROL_PANEL_OPEN_PARTY, $GC_I_CONTROL_TYPE_ACTIVATE)
EndFunc   ;==>AddOns_TogglePartyWindow

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_ToggleScoreChart
; Description....: Opens/closes the Score Chart panel.
; Syntax.........: AddOns_ToggleScoreChart ( )
; Parameters.....: None
; Return values..: 0
; Author.........: KleuTSchi
; Remarks........: Uses $GC_I_CONTROL_PANEL_OPEN_SCORE_CHART with $GC_I_CONTROL_TYPE_ACTIVATE.
; Related........: Core_PerformAction
; ===============================================================================================================================
Func AddOns_ToggleScoreChart()
	Return Core_PerformAction($GC_I_CONTROL_PANEL_OPEN_SCORE_CHART, $GC_I_CONTROL_TYPE_ACTIVATE)
EndFunc   ;==>AddOns_ToggleScoreChart

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_ToggleLayoutWindow
; Description....: Opens/closes the UI Layout customization panel.
; Syntax.........: AddOns_ToggleLayoutWindow ( )
; Parameters.....: None
; Return values..: 0
; Author.........: KleuTSchi
; Remarks........: Uses $GC_I_CONTROL_PANEL_OPEN_CUSTOMIZE_LAYOUT with $GC_I_CONTROL_TYPE_ACTIVATE.
; Related........: Core_PerformAction
; ===============================================================================================================================
Func AddOns_ToggleLayoutWindow()
	Return Core_PerformAction($GC_I_CONTROL_PANEL_OPEN_CUSTOMIZE_LAYOUT, $GC_I_CONTROL_TYPE_ACTIVATE)
EndFunc   ;==>AddOns_ToggleLayoutWindow

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_ToggleMinionList
; Description....: Opens/closes the Minion List panel.
; Syntax.........: AddOns_ToggleMinionList ( )
; Parameters.....: None
; Return values..: 0
; Author.........: KleuTSchi
; Remarks........: Uses $GC_I_CONTROL_PANEL_OPEN_MINION_LIST with $GC_I_CONTROL_TYPE_ACTIVATE.
; Related........: Core_PerformAction
; ===============================================================================================================================
Func AddOns_ToggleMinionList()
	Return Core_PerformAction($GC_I_CONTROL_PANEL_OPEN_MINION_LIST, $GC_I_CONTROL_TYPE_ACTIVATE)
EndFunc   ;==>AddOns_ToggleMinionList

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_ToggleHeroPanel
; Description....: Opens/closes the specified hero’s panel by index.
; Syntax.........: AddOns_ToggleHeroPanel ( $a_i_HeroNumber )
; Parameters.....: $a_i_HeroNumber - Hero index (1..7). 1..3 use IDs 0xDB..0xDE; 4..7 use IDs 0x126..0x129.
; Return values..: 0
; Author.........: KleuTSchi
; Remarks........: Values >= 8 perform no action. Internally calls Core_PerformAction with the computed control ID
;                  and $GC_I_CONTROL_TYPE_ACTIVATE.
; Related........: Core_PerformAction
; ===============================================================================================================================
Func AddOns_ToggleHeroPanel($a_i_HeroNumber)
    If $a_i_HeroNumber < 1 Or $a_i_HeroNumber > 7 Then Return 0
	If $a_i_HeroNumber < 4 Then
		Return Core_PerformAction(0xDB + $a_i_HeroNumber, $GC_I_CONTROL_TYPE_ACTIVATE)
	Else
		Return Core_PerformAction(0x122 + $a_i_HeroNumber, $GC_I_CONTROL_TYPE_ACTIVATE)
	EndIf
EndFunc   ;==>AddOns_ToggleHeroPanel

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_ToggleHeroPetPanel
; Description....: Opens/closes the specified hero’s pet panel by index.
; Syntax.........: AddOns_ToggleHeroPetPanel ( $a_i_HeroNumber )
; Parameters.....: $a_i_HeroNumber - Hero index (1..7). 1..3 use IDs 0xDF..0xE2; 4..7 use IDs 0xFE..0x101.
; Return values..: 0
; Author.........: KleuTSchi
; Remarks........: Values >= 8 perform no action. Internally calls Core_PerformAction with the computed control ID
;                  and $GC_I_CONTROL_TYPE_ACTIVATE.
; Related........: Core_PerformAction
; ===============================================================================================================================
Func AddOns_ToggleHeroPetPanel($a_i_HeroNumber)
    If $a_i_HeroNumber < 1 Or $a_i_HeroNumber > 7 Then Return 0
	If $a_i_HeroNumber < 4 Then
		Return Core_PerformAction(0xDF + $a_i_HeroNumber, $GC_I_CONTROL_TYPE_ACTIVATE)
	Else
		Return Core_PerformAction(0xFA + $a_i_HeroNumber, $GC_I_CONTROL_TYPE_ACTIVATE)
	EndIf
EndFunc   ;==>AddOns_ToggleHeroPetPanel

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_TogglePetPanel
; Description....: Opens/closes the Pet Commander panel for the player.
; Syntax.........: AddOns_TogglePetPanel ( )
; Parameters.....: None
; Return values..: 0
; Author.........: KleuTSchi
; Remarks........: Uses $GC_I_CONTROL_PANEL_OPEN_PET_COMMANDER with $GC_I_CONTROL_TYPE_ACTIVATE.
; Related........: Core_PerformAction
; ===============================================================================================================================
Func AddOns_TogglePetPanel()
	Return Core_PerformAction($GC_I_CONTROL_PANEL_OPEN_PET_COMMANDER, $GC_I_CONTROL_TYPE_ACTIVATE)
EndFunc   ;==>TogglePetPanel

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_ToggleHelpWindow
; Description....: Opens/closes the in-game Help panel.
; Syntax.........: AddOns_ToggleHelpWindow ( )
; Parameters.....: None
; Return values..: 0
; Author.........: KleuTSchi
; Remarks........: Uses $GC_I_CONTROL_PANEL_OPEN_HELP with $GC_I_CONTROL_TYPE_ACTIVATE.
; Related........: Core_PerformAction
; ===============================================================================================================================
Func AddOns_ToggleHelpWindow()
	Return Core_PerformAction($GC_I_CONTROL_PANEL_OPEN_HELP, $GC_I_CONTROL_TYPE_ACTIVATE)
EndFunc   ;==>ToggleHelpWindow
#EndRegion GameWindows

#Region Heroes
; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetHeroNumber
; Description....: Returns the HeroNumber for a hero owned by the player, resolved by AgentID or HeroID.
; Syntax.........: AddOns_GetHeroNumber ( $a_b_ByAgentID = True, $a_i_AgentID = 0, $a_b_ByHeroID = False, $a_i_HeroID = 0 )
; Parameters.....: $a_b_ByAgentID - Bool    : Resolve by AgentID when True.
;                  $a_i_AgentID   - Integer : AgentID to match (when $a_b_ByAgentID = True).
;                  $a_b_ByHeroID  - Bool    : Resolve by HeroID when True.
;                  $a_i_HeroID    - Integer : HeroID to match (when $a_b_ByHeroID = True).
; Return values..: Success - Integer in [1..N] (HeroNumber)
;                  Failure - 0 with @error set to:
;                            1 -> Exactly one of $a_b_ByAgentID / $a_b_ByHeroID must be True
;                            2 -> Failed to get player number (Agent_GetPlayerInfo returned 0)
; Author.........: KleuTSchi
; Remarks........: - Iterates party hero entries owned by the player.
;                  - Uses ReadProcessMemory on a fixed-stride hero array; silently skips read failures per entry.
; Related........: Agent_GetPlayerInfo, Party_GetMyPartyInfo, DllCall, DllStructGetData
; ===============================================================================================================================
Func AddOns_GetHeroNumber($a_i_Hero, $a_i_Mode = 0)
    If $a_i_Hero = 0 Then Return SetError(1, 0, 0)

    Local $l_p_PartyHeroPtr = Party_GetMyPartyInfo("ArrayHeroPartyMember")
    Local $l_i_PartyHeroCnt = Party_GetMyPartyInfo("ArrayHeroPartyMemberSize")
    Local $l_i_PlayerNumber = Agent_GetPlayerInfo(-2, "PlayerNumber")
    If $l_i_PlayerNumber = 0 Then Return SetError(2, 0, 0)

    Local Const $LC_I_STRIDE = 0x18
    Local $l_p_Hero, $l_i_AgentID, $l_i_Owner, $l_i_HeroID, $l_i_HeroNumber = 0
    For $i = 1 To $l_i_PartyHeroCnt
        $l_p_Hero = $l_p_PartyHeroPtr + (($i - 1) * $LC_I_STRIDE)
        If Not $l_p_Hero Then ContinueLoop

        Local $l_av_Call = DllCall($g_h_Kernel32, "bool", "ReadProcessMemory", _
            "handle", $g_h_GWProcess, _
            "ptr", $l_p_Hero, _
            "struct*", $g_d_HeroOwnerStruct, _
            "ulong_ptr", $g_i_HeroOwnerStructSize, _
            "ulong_ptr*", 0 _
        )
        If @error Or Not $l_av_Call[0] Then ContinueLoop

        $l_i_AgentID = DllStructGetData($g_d_HeroOwnerStruct, "agentID")
        $l_i_Owner = DllStructGetData($g_d_HeroOwnerStruct, "owner")
        $l_i_HeroID = DllStructGetData($g_d_HeroOwnerStruct, "heroID")

        If $l_i_Owner <> $l_i_PlayerNumber Then ContinueLoop

        $l_i_HeroNumber += 1

        Switch $a_i_Mode
            Case 0
                If $l_i_AgentID = $a_i_Hero Then Return $l_i_HeroNumber
            Case 1
                If $l_i_HeroID = $a_i_Hero Then Return $l_i_HeroNumber
        EndSwitch
    Next

    Return 0
EndFunc   ;==>AddOns_GetHeroNumber

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_SetHeroSkillState
; Description....: Enables or disables a specific hero skill slot, then sleeps for a caller-supplied delay (ms).
; Syntax.........: AddOns_SetHeroSkillState ( $a_b_Enable, $a_i_Hero, $a_i_Slot, $a_i_Delay )
; Parameters.....: $a_b_Enable - Bool    : True to enable, False to disable.
;                  $a_i_Hero   - Integer : HeroNumber (1..8).
;                  $a_i_Slot   - Integer : Skill slot (1..8).
;                  $a_i_Delay  - Integer : Sleep in milliseconds after the action.
; Return values..: None (procedure)
; Author.........: KleuTSchi
; Remarks........: - Thin wrapper over Ui_EnableHeroSkill/Ui_DisableHeroSkill with pacing.
; Related........: Ui_DisableHeroSkill, Ui_EnableHeroSkill
; ===============================================================================================================================
Func AddOns_SetHeroSkillState($a_b_Enable, $a_i_Hero, $a_i_Slot, $a_i_Delay)
    If $a_b_Enable Then
        Ui_EnableHeroSkill($a_i_Hero, $a_i_Slot)
    Else
        Ui_DisableHeroSkill($a_i_Hero, $a_i_Slot)
    EndIf
    Sleep($a_i_Delay)
EndFunc   ;==>AddOns_SetHeroSkillState

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_DisableHeroSkillbar
; Description....: Disables all 8 skills on a hero’s bar with ping-paced sleeps.
; Syntax.........: AddOns_DisableHeroSkillbar ( $a_i_HeroNumber )
; Parameters.....: $a_i_HeroNumber - Integer : HeroNumber (1..8).
; Return values..: None (procedure)
; Author.........: KleuTSchi
; Remarks........: - Uses Other_GetPing() between toggles to reduce failed commands.
; Related........: Other_GetPing, Ui_DisableHeroSkill
; ===============================================================================================================================
Func AddOns_DisableHeroSkillbar($a_i_HeroNumber)
  	Local $l_i_Ping = Other_GetPing()
   	For $i = 1 To 8
		Ui_DisableHeroSkill($a_i_HeroNumber, $i)
	   	Sleep($l_i_Ping)
   	Next
EndFunc   ;==>AddOns_DisableHeroSkillbar

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_EnableHeroSkillbar
; Description....: Enables all 8 skills on a hero’s bar with ping-paced sleeps.
; Syntax.........: AddOns_EnableHeroSkillbar ( $a_i_HeroNumber )
; Parameters.....: $a_i_HeroNumber - Integer : HeroNumber (1..8).
; Return values..: None (procedure)
; Author.........: KleuTSchi
; Remarks........: - Uses Other_GetPing() between toggles to reduce failed commands.
; Related........: Other_GetPing, Ui_EnableHeroSkill
; ===============================================================================================================================
Func AddOns_EnableHeroSkillbar($a_i_HeroNumber)
  	Local $l_i_Ping = Other_GetPing()
   	For $i = 1 To 8
		Ui_EnableHeroSkill($a_i_HeroNumber, $i)
	   	Sleep($l_i_Ping)
   	Next
EndFunc   ;==>AddOns_EnableHeroSkillbar

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_DisableAllHeroSkillbars
; Description....: Disables all skills for every hero from 1..$a_i_HeroCount.
; Syntax.........: AddOns_DisableAllHeroSkillbars ( $a_i_HeroCount )
; Parameters.....: $a_i_HeroCount - Integer : Number of heroes to process.
; Return values..: None (procedure)
; Author.........: KleuTSchi
; Remarks........: - Iterative wrapper around AddOns_DisableHeroSkillbar().
; Related........: AddOns_DisableHeroSkillbar
; ===============================================================================================================================
Func AddOns_DisableAllHeroSkillbars($a_i_HeroCount)
	For $i = 1 To $a_i_HeroCount
   		AddOns_DisableHeroSkillbar($i)
   	Next
EndFunc   ;==>AddOns_DisableAllHeroSkillbars

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_EnableAllHeroSkillbars
; Description....: Enables all skills for every hero from 1..$a_i_HeroCount.
; Syntax.........: AddOns_EnableAllHeroSkillbars ( $a_i_HeroCount )
; Parameters.....: $a_i_HeroCount - Integer : Number of heroes to process.
; Return values..: None (procedure)
; Author.........: KleuTSchi
; Remarks........: - Iterative wrapper around AddOns_EnableHeroSkillbar().
; Related........: AddOns_EnableHeroSkillbar
; ===============================================================================================================================
Func AddOns_EnableAllHeroSkillbars($a_i_HeroCount)
	For $i = 1 To $a_i_HeroCount
   		AddOns_EnableHeroSkillbar($i)
   	Next
EndFunc   ;==>AddOns_EnableAllHeroSkillbars

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_SetHeroBehaviors
; Description....: Applies behavior presets to all configured heroes.
; Syntax.........: AddOns_SetHeroBehaviors ( )
; Parameters.....: $a_ai_HeroBehaviors - Array of integers (0..2) : Fight, Guard, Avoid.
; Return values..: None (procedure)
; Author.........: KleuTSchi
; Remarks........: - 0-indexed no count at index 0.
;                  - No validation or retries; caller handles errors.
; Related........: Ui_SetHeroBehavior, AddOns_AddHeroes
; ===============================================================================================================================
Func AddOns_SetHeroBehaviors($a_ai_HeroBehaviors)
	For $i = 0 To UBound($a_ai_HeroBehaviors) - 1
		Local $l_i_HeroNumber = $i + 1
		Ui_SetHeroBehavior($l_i_HeroNumber, $a_ai_HeroBehaviors[$i])
	Next
EndFunc   ;==>AddOns_SetHeroBehaviors

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_AddHeroes
; Description....: Adds all heroes from $a_ai_HeroIDs to the party.
; Syntax.........: AddOns_AddHeroes ( )
; Parameters.....: $a_ai_HeroIDs - Array of integers (HeroIDs).
; Return values..: None (procedure)
; Author.........: KleuTSchi
; Remarks........: - Requires a context where heroes can be added (e.g., outpost).
;                  - No retries; caller should ensure UI readiness.
; Related........: Ui_AddHero, AddOns_SetHeroBehaviors
; ===============================================================================================================================
Func AddOns_AddHeroes($a_ai_HeroIDs)
	For $i = 0 To UBound($a_ai_HeroIDs) - 1
		Ui_AddHero($a_ai_HeroIDs[$i])
	Next
EndFunc   ;==>AddOns_AddHeroes
#EndRegion Heroes

#Region Inventory
; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetEmptySlot
; Description....: Finds the first or last free slot in a bag, depending on scan direction.
; Syntax.........: AddOns_GetEmptySlot ( $a_v_Bag, $a_b_FrontToBack = True )
; Parameters.....: $a_v_Bag        - Bag ID or pointer : Bag handle/index or pointer.
;                  $a_b_FrontToBack - Bool             : True scans from slot 1→N, False from N→1.
; Return values..: Success - Integer slot index (1..N)
;                  Failure - 0 (no free slot or invalid bag)
; Author.........: KleuTSchi
; Remarks........: - Reads bag item array and slot count, then scans for first null pointer.
; Related........: AddOns_GetEmptyInventorySlot, AddOns_GetEmptyStorageSlot, Item_GetBagPtr, Memory_Read, IsPtr
; ===============================================================================================================================
Func AddOns_GetEmptySlot($a_v_Bag, $a_b_FrontToBack = True)
    If IsPtr($a_v_Bag) <> 0 Then $a_v_Bag = Item_GetBagPtr($a_v_Bag)

    Local $l_p_ItemArray = Memory_Read($a_v_Bag + 0x18, "ptr")
    Local $l_i_Slots = Memory_Read($a_v_Bag + 0x20, "long")
    If $l_p_ItemArray = 0 Or $l_i_Slots <= 0 Then Return 0

    Local $l_i_Start, $l_i_End, $l_i_Step
    If $a_b_FrontToBack Then
        $l_i_Start = 0
        $l_i_End = $l_i_Slots - 1
        $l_i_Step = 1
    Else
        $l_i_Start = $l_i_Slots - 1
        $l_i_End = 0
        $l_i_Step = -1
    EndIf

    For $i = $l_i_Start To $l_i_End Step $l_i_Step
        Local $l_p_Item = Memory_Read($l_p_ItemArray + ($i * 0x4), "ptr")
        If $l_p_Item = 0 Then Return $i + 1
    Next

    Return 0
EndFunc   ;==>AddOns_GetEmptySlot

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetEmptyInventorySlot
; Description....: Returns the first or last free [bag, slot] pair across inventory bags, optionally including the equipment pack.
; Syntax.........: AddOns_GetEmptyInventorySlot ( $a_b_IncludeEquipmentPack = False, $a_b_FrontToBack = True )
; Parameters.....: $a_b_IncludeEquipmentPack - Bool : Include equipment pack when True.
;                  $a_b_FrontToBack          - Bool : True scans 1→N, False scans N→1 (per bag).
; Return values..: Success - 2-element array [BagID, Slot]
;                  Failure - [0, 0]
; Author.........: KleuTSchi
; Remarks........: - Bags scanned: Backpack, Belt Pouch, Bag1, Bag2 (+ Equipment Pack if chosen).
;                  - Uses AddOns_GetEmptySlot() per bag; first match wins by chosen direction.
; Related........: AddOns_GetEmptySlot, AddOns_GetEmptyInventorySlotCount, Item_GetBagPtr
; ===============================================================================================================================
Func AddOns_GetEmptyInventorySlot($a_b_IncludeEquipmentPack = False, $a_b_FrontToBack = True)
    Local $l_ai_BagSlot[] = [0, 0]
    Local $l_ai_BagList[] = [$GC_I_INVENTORY_BACKPACK, $GC_I_INVENTORY_BELT_POUCH, $GC_I_INVENTORY_BAG1, $GC_I_INVENTORY_BAG2]
    Local $l_i_BagCount = UBound($l_ai_BagList)
    
    If $a_b_IncludeEquipmentPack Then
        $l_i_BagCount += 1
        ReDim $l_ai_BagList[$l_i_BagCount]
        $l_ai_BagList[$l_i_BagCount - 1] = $GC_I_INVENTORY_EQUIPMENT_PACK
    EndIf

    Local $l_i_Start, $l_i_End, $l_i_Step
    If $a_b_FrontToBack Then
        $l_i_Start = 0
        $l_i_End = $l_i_BagCount - 1
        $l_i_Step = 1
    Else
        $l_i_Start = $l_i_BagCount - 1
        $l_i_End = 0
        $l_i_Step = -1
    EndIf

    For $i = $l_i_Start To $l_i_End Step $l_i_Step
        Local $l_p_Bag = Item_GetBagPtr($l_ai_BagList[$i])
        If $l_p_Bag = 0 Then ContinueLoop

        Local $l_i_Slot = AddOns_GetEmptySlot($l_p_Bag, $a_b_FrontToBack)
        If $l_i_Slot <> 0 Then
            $l_ai_BagSlot[0] = $l_ai_BagList[$i]
            $l_ai_BagSlot[1] = $l_i_Slot
            Return $l_ai_BagSlot
        EndIf
    Next

    Return $l_ai_BagSlot
EndFunc   ;==>AddOns_GetEmptyInventorySlot

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetEmptyStorageSlot
; Description....: Returns the first or last free [bag, slot] pair across storage panes.
; Syntax.........: AddOns_GetEmptyStorageSlot ( $a_b_FrontToBack = True )
; Parameters.....: $a_b_FrontToBack - Bool : True scans 1→N per pane, False scans N→1.
; Return values..: Success - 2-element array [StorageBagID, Slot]
;                  Failure - [0, 0]
; Author.........: KleuTSchi
; Remarks........: - Scans STORAGE1..STORAGE14.
;                  - Uses AddOns_GetEmptySlot() per pane; first match wins by chosen direction.
; Related........: AddOns_GetEmptySlot, AddOns_GetEmptyStorageSlotCount, Item_GetBagPtr
; ===============================================================================================================================
Global $g_i_StoragePanes = 14, $g_i_StorageLastPane = 0
Func AddOns_GetEmptyStorageSlot($a_b_FrontToBack = True)
    Local $l_ai_StorageSlot[] = [0, 0]
    Local $l_ai_BagList[] = [ _
        $GC_I_INVENTORY_STORAGE1, $GC_I_INVENTORY_STORAGE2, _
        $GC_I_INVENTORY_STORAGE3, $GC_I_INVENTORY_STORAGE4, _
        $GC_I_INVENTORY_STORAGE5, $GC_I_INVENTORY_STORAGE6, _
        $GC_I_INVENTORY_STORAGE7, $GC_I_INVENTORY_STORAGE8, _
        $GC_I_INVENTORY_STORAGE9, $GC_I_INVENTORY_STORAGE10, _
        $GC_I_INVENTORY_STORAGE11, $GC_I_INVENTORY_STORAGE12, _
        $GC_I_INVENTORY_STORAGE13, $GC_I_INVENTORY_STORAGE14 _
    ]

    Local $l_i_Start, $l_i_End, $l_i_Step
    If $a_b_FrontToBack Then
        $l_i_Start = 0
        $l_i_End = UBound($l_ai_BagList) - 1
        $l_i_Step = 1
    Else
        $l_i_Start = UBound($l_ai_BagList) - 1
        $l_i_End = 0
        $l_i_Step = -1
    EndIf

    For $i = $l_i_Start To $l_i_End Step $l_i_Step
        If $l_ai_BagList[$i] >= $GC_I_INVENTORY_STORAGE1 + AddOns_StoragePanes() Then ContinueLoop
        Local $l_p_Storage = Item_GetBagPtr($l_ai_BagList[$i])
        If $l_p_Storage = 0 Then ContinueLoop

        $g_i_StorageLastPane = $l_ai_BagList[$i] - $GC_I_INVENTORY_STORAGE1
        Local $l_i_Slot = AddOns_GetEmptySlot($l_p_Storage, $a_b_FrontToBack)
        If $l_i_Slot <> 0 Then
            $l_ai_StorageSlot[0] = $l_ai_BagList[$i]
            $l_ai_StorageSlot[1] = $l_i_Slot
            Return $l_ai_StorageSlot
        EndIf
    Next

    Return $l_ai_StorageSlot
EndFunc   ;==>AddOns_GetEmptyStorageSlot

; How many tabs of the shared chest take items. The game also lists a tab that is not unlocked, and never moves anything
; into it: AddOns_DepositTimeout notices that and leaves the tab out for as long as the bot runs.
Func AddOns_StoragePanes()
    Return $g_i_StoragePanes
EndFunc   ;==>AddOns_StoragePanes

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetEmptyInventorySlotCount
; Description....: Counts free slots across inventory bags, optionally including the equipment pack.
; Syntax.........: AddOns_GetEmptyInventorySlotCount ( $a_b_IncludeEquipmentPack = False )
; Parameters.....: $a_b_IncludeEquipmentPack - Bool : Include equipment pack when True.
; Return values..: Integer - Number of free slots (≥ 0)
; Author.........: KleuTSchi
; Remarks........: - Free slots computed as (capacity @+0x20) − (occupied @+0x10) per bag.
; Related........: Item_GetBagPtr, Memory_Read
; ===============================================================================================================================
Func AddOns_GetEmptyInventorySlotCount($a_b_IncludeEquipmentPack = False)
    Local $l_i_EmptySlots = 0
    Local $l_ai_BagList[] = [$GC_I_INVENTORY_BACKPACK, $GC_I_INVENTORY_BELT_POUCH, $GC_I_INVENTORY_BAG1, $GC_I_INVENTORY_BAG2]
    Local $l_i_BagCount = UBound($l_ai_BagList)
    
    If $a_b_IncludeEquipmentPack Then
        $l_i_BagCount += 1
        ReDim $l_ai_BagList[$l_i_BagCount]
        $l_ai_BagList[$l_i_BagCount - 1] = $GC_I_INVENTORY_EQUIPMENT_PACK
    EndIf

    Local $l_p_Bag
    For $i = 0 To $l_i_BagCount - 1
        $l_p_Bag = Item_GetBagPtr($l_ai_BagList[$i])
        If $l_p_Bag <> 0 Then
            $l_i_EmptySlots += (Memory_Read($l_p_Bag + 0x20, "long") - Memory_Read($l_p_Bag + 0x10, "dword"))
        EndIf
    Next

    Return $l_i_EmptySlots
EndFunc   ;==>AddOns_GetEmptyInventorySlotCount

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetEmptyStorageSlotCount
; Remarks........: Tabs the account has not unlocked are left out, see AddOns_StoragePanes
; Description....: Counts free slots across all storage panes.
; Syntax.........: AddOns_GetEmptyStorageSlotCount ( )
; Parameters.....: None
; Return values..: Integer - Number of free slots (≥ 0)
; Author.........: KleuTSchi
; Remarks........: - Free slots computed as (capacity @+0x20) − (occupied @+0x10) per pane.
; Related........: Item_GetBagPtr, Memory_Read
; ===============================================================================================================================
Func AddOns_GetEmptyStorageSlotCount()
    Local $l_i_EmptySlots = 0
        Local $l_ai_BagList[] = [ _
        $GC_I_INVENTORY_STORAGE1, $GC_I_INVENTORY_STORAGE2, _
        $GC_I_INVENTORY_STORAGE3, $GC_I_INVENTORY_STORAGE4, _
        $GC_I_INVENTORY_STORAGE5, $GC_I_INVENTORY_STORAGE6, _
        $GC_I_INVENTORY_STORAGE7, $GC_I_INVENTORY_STORAGE8, _
        $GC_I_INVENTORY_STORAGE9, $GC_I_INVENTORY_STORAGE10, _
        $GC_I_INVENTORY_STORAGE11, $GC_I_INVENTORY_STORAGE12, _
        $GC_I_INVENTORY_STORAGE13, $GC_I_INVENTORY_STORAGE14 _
    ]
    
    Local $l_p_Storage
    For $i = 0 To AddOns_StoragePanes() - 1
        $l_p_Storage = Item_GetBagPtr($l_ai_BagList[$i])
        If $l_p_Storage <> 0 Then
            $l_i_EmptySlots += (Memory_Read($l_p_Storage + 0x20, "long") - Memory_Read($l_p_Storage + 0x10, "dword"))
        EndIf
    Next

    Return $l_i_EmptySlots
EndFunc   ;==>AddOns_GetEmptyInventorySlotCount

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetInventoryItemCountbyModelID
; Description....: Sums the quantity of a given ModelID across inventory bags, optionally including the equipment pack.
; Syntax.........: AddOns_GetInventoryItemCountbyModelID ( $a_i_ModelID, $a_b_IncludeEquipmentPack = False )
; Parameters.....: $a_i_ModelID              - Integer : Item model ID to count.
;                  $a_b_IncludeEquipmentPack - Bool    : Include equipment pack when True.
; Return values..: Integer - Total quantity found (≥ 0)
; Author.........: KleuTSchi
; Remarks........: - Iterates items via Item_GetBagItemArray(); reads modelID (@+0x2C) and
;                    quantity (@+0x4C) using ReadProcessMemory into a small struct.
; Related........: AddOns_GetStorageItemCountbyModelID, AddOns_GetTotalItemCountbyModelID, Item_GetBagItemArray, Item_GetBagPtr,
;                  Memory_Read, DllCall, DllStructGetData, DllStructGetSize
; ===============================================================================================================================
Func AddOns_GetInventoryItemCountbyModelID($a_i_ModelID, $a_b_IncludeEquipmentPack = False)
    Local $l_ai_BagList[] = [ _
        $GC_I_INVENTORY_BACKPACK, $GC_I_INVENTORY_BELT_POUCH, _
        $GC_I_INVENTORY_BAG1, $GC_I_INVENTORY_BAG2, _
        $GC_I_INVENTORY_EQUIPMENT_PACK _
	]

    Local $l_d_Struct_Item = DllStructCreate( _
        "byte[" & $GC_I_OFFSET_ITEM_MODEL_ID & "];" & _
        "dword modelID;" & _
        "byte[" & ($GC_I_OFFSET_ITEM_QUANTITY - ($GC_I_OFFSET_ITEM_MODEL_ID + 4)) & "];" & _
        "short quantity" _
    )
    Local $l_i_StructSize_Item = DllStructGetSize($l_d_Struct_Item)

    Local $l_i_Count = 0
    For $bag In $l_ai_BagList
        If Not $a_b_IncludeEquipmentPack And $bag = $GC_I_INVENTORY_EQUIPMENT_PACK Then ContinueLoop

		$l_p_Bag = Item_GetBagPtr($bag)
		If $l_p_Bag = 0 Then ContinueLoop

        Local $l_ap_ItemArray = Item_GetBagItemArray($bag)
        Local $l_i_ItemCount = $l_ap_ItemArray[0]

        For $item = 1 To $l_i_ItemCount
            Local $l_p_Item = $l_ap_ItemArray[$item]
            If $l_p_Item = 0 Then ContinueLoop

            DllCall($g_h_Kernel32, "bool", "ReadProcessMemory", _
                "handle", $g_h_GWProcess, _
                "ptr", $l_p_Item, _
                "struct*", $l_d_Struct_Item, _
                "ulong_ptr", $l_i_StructSize_Item, _
                "ulong_ptr*", 0 _
            )

            Local $l_i_CurrentModelID = DllStructGetData($l_d_Struct_Item, "modelID")
            If $l_i_CurrentModelID = $a_i_ModelID Then $l_i_Count += DllStructGetData($l_d_Struct_Item, "quantity")
        Next
    Next

	Return $l_i_Count
EndFunc   ;==>AddOns_GetInventoryItemCountbyModelID

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetStorageItemCountbyModelID
; Description....: Sums the quantity of a given ModelID across storage panes, optionally including material storage.
; Syntax.........: AddOns_GetStorageItemCountbyModelID ( $a_i_ModelID, $a_b_IncludeMaterialStorage = False )
; Parameters.....: $a_i_ModelID                 - Integer : Item model ID to count.
;                  $a_b_IncludeMaterialStorage  - Bool    : Include material storage when True.
; Return values..: Integer - Total quantity found (≥ 0)
; Author.........: KleuTSchi
; Remarks........: - Iterates items via Item_GetBagItemArray(); reads modelID (@+0x2C) and
;                    quantity (@+0x4C) using ReadProcessMemory into a small struct.
; Related........: AddOns_GetInventoryItemCountbyModelID, AddOns_GetTotalItemCountbyModelID, Item_GetBagItemArray, Item_GetBagPtr,
;                  Memory_Read, DllCall, DllStructGetData, DllStructGetSize
; ===============================================================================================================================
Func AddOns_GetStorageItemCountbyModelID($a_i_ModelID, $a_b_IncludeMaterialStorage = False)
    Local $l_ai_BagList[] = [ _
        $GC_I_INVENTORY_MATERIAL_STORAGE, _
        $GC_I_INVENTORY_STORAGE1, $GC_I_INVENTORY_STORAGE2, _
        $GC_I_INVENTORY_STORAGE3, $GC_I_INVENTORY_STORAGE4, _
        $GC_I_INVENTORY_STORAGE5, $GC_I_INVENTORY_STORAGE6, _
        $GC_I_INVENTORY_STORAGE7, $GC_I_INVENTORY_STORAGE8, _
        $GC_I_INVENTORY_STORAGE9, $GC_I_INVENTORY_STORAGE10, _
        $GC_I_INVENTORY_STORAGE11, $GC_I_INVENTORY_STORAGE12, _
        $GC_I_INVENTORY_STORAGE13, $GC_I_INVENTORY_STORAGE14 _
	]

    Local $l_d_Struct_Item = DllStructCreate( _
        "byte[" & $GC_I_OFFSET_ITEM_MODEL_ID & "];" & _
        "dword modelID;" & _
        "byte[" & ($GC_I_OFFSET_ITEM_QUANTITY - ($GC_I_OFFSET_ITEM_MODEL_ID + 4)) & "];" & _
        "short quantity" _
    )
    Local $l_i_StructSize_Item = DllStructGetSize($l_d_Struct_Item)

    Local $l_i_Count = 0
    For $bag In $l_ai_BagList
        If Not $a_b_IncludeMaterialStorage And $bag = $GC_I_INVENTORY_MATERIAL_STORAGE Then ContinueLoop

		$l_p_Bag = Item_GetBagPtr($bag)
		If $l_p_Bag = 0 Then ContinueLoop

        Local $l_ap_ItemArray = Item_GetBagItemArray($bag)
        Local $l_i_ItemCount = $l_ap_ItemArray[0]

        For $item = 1 To $l_i_ItemCount
            Local $l_p_Item = $l_ap_ItemArray[$item]
            If $l_p_Item = 0 Then ContinueLoop

            DllCall($g_h_Kernel32, "bool", "ReadProcessMemory", _
                "handle", $g_h_GWProcess, _
                "ptr", $l_p_Item, _
                "struct*", $l_d_Struct_Item, _
                "ulong_ptr", $l_i_StructSize_Item, _
                "ulong_ptr*", 0 _
            )

            Local $l_i_CurrentModelID = DllStructGetData($l_d_Struct_Item, "modelID")
            If $l_i_CurrentModelID = $a_i_ModelID Then $l_i_Count += DllStructGetData($l_d_Struct_Item, "quantity")
        Next
    Next

	Return $l_i_Count
EndFunc   ;==>AddOns_GetInventoryItemCountbyModelID

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetTotalItemCountbyModelID
; Description....: Sums the quantity of a given ModelID across inventory and storage, with flags to include equipment pack
;                  and material storage.
; Syntax.........: AddOns_GetTotalItemCountbyModelID ( $a_i_ModelID, $a_b_IncludeEquipmentPack = False, $a_b_IncludeMaterialStorage = False )
; Parameters.....: $a_i_ModelID                 - Integer : Item model ID to count.
;                  $a_b_IncludeEquipmentPack    - Bool    : Include equipment pack when True.
;                  $a_b_IncludeMaterialStorage  - Bool    : Include material storage when True.
; Return values..: Integer - Total quantity found (≥ 0)
; Author.........: KleuTSchi
; Remarks........: - Iterates all selected bags/panes and accumulates quantities per item.
; Related........: AddOns_GetInventoryItemCountbyModelID, AddOns_GetStorageItemCountbyModelID, Item_GetBagItemArray, Item_GetBagPtr,
;                  Memory_Read, DllCall, DllStructGetData, DllStructGetSize
; ===============================================================================================================================
Func AddOns_GetTotalItemCountbyModelID($a_i_ModelID, $a_b_IncludeEquipmentPack = False, $a_b_IncludeMaterialStorage = False)
    Local $l_ai_BagList[] = [ _
        $GC_I_INVENTORY_BACKPACK, $GC_I_INVENTORY_BELT_POUCH, _
        $GC_I_INVENTORY_BAG1, $GC_I_INVENTORY_BAG2, _
        $GC_I_INVENTORY_EQUIPMENT_PACK, $GC_I_INVENTORY_MATERIAL_STORAGE, _
        $GC_I_INVENTORY_STORAGE1, $GC_I_INVENTORY_STORAGE2, _
        $GC_I_INVENTORY_STORAGE3, $GC_I_INVENTORY_STORAGE4, _
        $GC_I_INVENTORY_STORAGE5, $GC_I_INVENTORY_STORAGE6, _
        $GC_I_INVENTORY_STORAGE7, $GC_I_INVENTORY_STORAGE8, _
        $GC_I_INVENTORY_STORAGE9, $GC_I_INVENTORY_STORAGE10, _
        $GC_I_INVENTORY_STORAGE11, $GC_I_INVENTORY_STORAGE12, _
        $GC_I_INVENTORY_STORAGE13, $GC_I_INVENTORY_STORAGE14 _
	]

    Local $l_d_Struct_Item = DllStructCreate( _
        "byte[" & $GC_I_OFFSET_ITEM_MODEL_ID & "];" & _
        "dword modelID;" & _
        "byte[" & ($GC_I_OFFSET_ITEM_QUANTITY - ($GC_I_OFFSET_ITEM_MODEL_ID + 4)) & "];" & _
        "short quantity" _
    )
    Local $l_i_StructSize_Item = DllStructGetSize($l_d_Struct_Item)

    Local $l_i_Count = 0
    For $bag In $l_ai_BagList
        If Not $a_b_IncludeEquipmentPack And $bag = $GC_I_INVENTORY_EQUIPMENT_PACK Then ContinueLoop
		If Not $a_b_IncludeMaterialStorage And $bag = $GC_I_INVENTORY_MATERIAL_STORAGE Then ContinueLoop

		$l_p_Bag = Item_GetBagPtr($bag)
		If $l_p_Bag = 0 Then ContinueLoop

        Local $l_ap_ItemArray = Item_GetBagItemArray($bag)
        Local $l_i_ItemCount = $l_ap_ItemArray[0]

        For $item = 1 To $l_i_ItemCount
            Local $l_p_Item = $l_ap_ItemArray[$item]
            If $l_p_Item = 0 Then ContinueLoop

            DllCall($g_h_Kernel32, "bool", "ReadProcessMemory", _
                "handle", $g_h_GWProcess, _
                "ptr", $l_p_Item, _
                "struct*", $l_d_Struct_Item, _
                "ulong_ptr", $l_i_StructSize_Item, _
                "ulong_ptr*", 0 _
            )

            Local $l_i_CurrentModelID = DllStructGetData($l_d_Struct_Item, "modelID")
            If $l_i_CurrentModelID = $a_i_ModelID Then $l_i_Count += DllStructGetData($l_d_Struct_Item, "quantity")
        Next
    Next

	Return $l_i_Count
EndFunc   ;==>AddOns_GetTotalItemCountbyModelID

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_WithdrawItemsFromStorage
; Description....: Withdraws items matching ModelID (and optional ExtraID) from storage into
;                  inventory. Can merge into partial stacks and/or split source stacks until
;                  the requested count is satisfied.
; Syntax.........: AddOns_WithdrawItemsFromStorage ( $a_i_ModelID, $a_i_ExtraID = -1, _
;                  $a_i_Count = -1, $a_i_StackFilter = 0, $a_b_MergeStacks = True )
; Parameters.....: $a_i_ModelID     - Int  : ModelID to withdraw.
;                  $a_i_ExtraID     - Int  : ExtraID to match, -1 = any.
;                  $a_i_Count       - Int  : Total quantity to withdraw; -1 = one stack/item.
;                  $a_i_StackFilter - Int  : 0=any, 1=full stacks only, 2=non-full stacks only.
;                  $a_b_MergeStacks - Bool : True merges into existing partial stacks first.
; Return values..: Success - True
;                  Failure - False, with @error:
;                            | 1 = No free inventory slot
;                            | 2 = Move/split timeout
;                            | 3 = No matching items found / exhausted
; Author.........: KleuTSchi
; Remarks........: - Prefers topping up partial stacks in inventory (cap 250) before creating
;                    new stacks when merging is enabled.
;                  - When $a_i_Count = -1, withdraws a single stack/item then returns.
;                  - Respects $a_i_StackFilter both for source selection and merge targets.
; Related........: AddOns_GetEmptyInventorySlot, Item_GetBagItemArray, Item_GetBagPtr, Item_GetInventoryArray,
;                  Item_GetStorageArray, Item_MoveItem_, Memory_Read, Other_GetPing, BitAND, DllCall,
;                  DllStructGetData, DllStructGetSize, SetError, Sleep, TimerDiff, TimerInit
; ===============================================================================================================================
Func AddOns_WithdrawItemsFromStorage($a_i_ModelID, $a_i_ExtraID = -1, $a_i_Count = -1, $a_i_StackFilter = 0, $a_b_MergeStacks = True)
    Local Const $LC_I_STACK_LIMIT = 250
    Local Const $LC_I_ITEMFLAG_STACKABLE = 0x80000

    Local $l_i_Ping = Other_GetPing()
    Local $l_b_SingleStack = ($a_i_Count = -1)

    Local $l_av2_InvArray = Item_GetInventoryArray()
    Local $l_i_InvArraySize = UBound($l_av2_InvArray, $UBOUND_ROWS)

    Local $l_av2_Targets[0][3]
    Local $l_i_TargetCount = 0
    For $i = 0 To $l_i_InvArraySize - 1
        If $l_av2_InvArray[$i][$GC_I_INVENTORY_MODELID] <> $a_i_ModelID Then ContinueLoop
        If $a_i_ExtraID <> -1 And $l_av2_InvArray[$i][$GC_I_INVENTORY_EXTRAID] <> $a_i_ExtraID Then ContinueLoop
        If Not $l_av2_InvArray[$i][$GC_I_INVENTORY_ISSTACKABLE] Then ContinueLoop
        Local $l_i_TargetQtySeed = $l_av2_InvArray[$i][$GC_I_INVENTORY_QUANTITY]
        If $l_i_TargetQtySeed >= $LC_I_STACK_LIMIT Then ContinueLoop

        ReDim $l_av2_Targets[$l_i_TargetCount + 1][3]
        $l_av2_Targets[$l_i_TargetCount][0] = $l_av2_InvArray[$i][$GC_I_INVENTORY_BAG]
        $l_av2_Targets[$l_i_TargetCount][1] = $l_av2_InvArray[$i][$GC_I_INVENTORY_SLOT]
        $l_av2_Targets[$l_i_TargetCount][2] = $l_i_TargetQtySeed
        $l_i_TargetCount += 1
    Next

    Local $l_ai_BagList[] = [ _
        $GC_I_INVENTORY_STORAGE1, $GC_I_INVENTORY_STORAGE2, _
        $GC_I_INVENTORY_STORAGE3, $GC_I_INVENTORY_STORAGE4, _
        $GC_I_INVENTORY_STORAGE5, $GC_I_INVENTORY_STORAGE6, _
        $GC_I_INVENTORY_STORAGE7, $GC_I_INVENTORY_STORAGE8, _
        $GC_I_INVENTORY_STORAGE9, $GC_I_INVENTORY_STORAGE10, _
        $GC_I_INVENTORY_STORAGE11, $GC_I_INVENTORY_STORAGE12, _
        $GC_I_INVENTORY_STORAGE13, $GC_I_INVENTORY_STORAGE14 _
    ]

    Local $l_d_Struct_Item = DllStructCreate( _
        "byte[" & $GC_I_OFFSET_ITEM_EXTRA_ID & "];" & _
        "byte extraID;" & _
        "byte[" & ($GC_I_OFFSET_ITEM_FLAGS - ($GC_I_OFFSET_ITEM_EXTRA_ID + 1)) & "];" & _
        "dword itemFlag;" & _
        "dword modelID;" & _
        "byte[" & ($GC_I_OFFSET_ITEM_QUANTITY - ($GC_I_OFFSET_ITEM_MODEL_ID + 4)) & "];" & _
        "short quantity" _
    )
    Local $l_i_StructSize_Item = DllStructGetSize($l_d_Struct_Item)

    Local $l_i_TargetIdx = 0

    For $bag In $l_ai_BagList
        Local $l_p_SourceBag = Item_GetBagPtr($bag)
        If $l_p_SourceBag = 0 Then ContinueLoop

        Local $l_ap_ItemArray = Item_GetBagItemArray($l_p_SourceBag)
        Local $l_i_ItemCount = $l_ap_ItemArray[0]

        For $item = 1 To $l_i_ItemCount
            Local $l_p_Item = $l_ap_ItemArray[$item]
            If $l_p_Item = 0 Then ContinueLoop

            DllCall($g_h_Kernel32, "bool", "ReadProcessMemory", _
                "handle", $g_h_GWProcess, _
                "ptr", $l_p_Item, _
                "struct*", $l_d_Struct_Item, _
                "ulong_ptr", $l_i_StructSize_Item, _
                "ulong_ptr*", 0 _
            )

            Local $l_i_CurrentModelID = DllStructGetData($l_d_Struct_Item, "modelID")
            If $l_i_CurrentModelID <> $a_i_ModelID Then ContinueLoop
            Local $l_i_CurrentExtraID = DllStructGetData($l_d_Struct_Item, "extraID")
            If $a_i_ExtraID <> -1 And $l_i_CurrentExtraID <> $a_i_ExtraID Then ContinueLoop

            Local $l_i_ItemFlag = DllStructGetData($l_d_Struct_Item, "itemFlag")
            Local $l_b_Stackable = BitAND($l_i_ItemFlag, $LC_I_ITEMFLAG_STACKABLE) > 0
            Local $l_i_SourceQty = DllStructGetData($l_d_Struct_Item, "quantity")

            If $a_i_StackFilter <> 0 Then
                If $a_i_StackFilter = 1 And $l_i_SourceQty < $LC_I_STACK_LIMIT Then ContinueLoop ; FULL only
                If $a_i_StackFilter = 2 And $l_i_SourceQty = $LC_I_STACK_LIMIT Then ContinueLoop ; NON-full only
            EndIf

            If Not $a_b_MergeStacks Or Not $l_b_Stackable Then
                Local $l_ai_TargetSlot = AddOns_GetEmptyInventorySlot()
                If $l_ai_TargetSlot[0] = 0 Then Return SetError(1, 0, False)

                Item_MoveItem_($l_p_Item, $l_ai_TargetSlot[0], $l_ai_TargetSlot[1])

                Local $l_b_DoneStackable = False
                Local $l_h_TimeoutStackable = TimerInit()
                Do
                    Sleep(10 + $l_i_Ping)
                    Local $l_p_BagAfterStackable = Memory_Read($l_p_Item + $GC_I_OFFSET_ITEM_BAGPTR, "ptr")
                    If $l_p_BagAfterStackable <> $l_p_SourceBag Then
                        $l_b_DoneStackable = True
                        ExitLoop
                    EndIf
                Until TimerDiff($l_h_TimeoutStackable) > (1500 + $l_i_Ping)
                If Not $l_b_DoneStackable Then Return SetError(2, 0, False)

                If $l_b_SingleStack Then Return True
                $a_i_Count -= $l_i_SourceQty
                If $a_i_Count <= 0 Then Return True
                ContinueLoop
            EndIf

            Local $l_b_SplitStacks = ($a_i_StackFilter <> 1)
            Local $l_i_SourceQtyToMove
            If $l_b_SingleStack Or Not $l_b_SplitStacks Then
                $l_i_SourceQtyToMove = $l_i_SourceQty
            Else
                $l_i_SourceQtyToMove = ($a_i_Count > $l_i_SourceQty) ? $l_i_SourceQty : $a_i_Count
            EndIf
            If $l_i_SourceQtyToMove <= 0 Then ContinueLoop

            If $l_b_SplitStacks And $l_i_TargetIdx < $l_i_TargetCount Then
                While $l_i_SourceQtyToMove > 0 And $l_i_TargetIdx < $l_i_TargetCount
                    Local $l_i_TargetQty = $l_av2_Targets[$l_i_TargetIdx][2]
                    Local $l_i_Capacity = $LC_I_STACK_LIMIT - $l_i_TargetQty
                    If $l_i_Capacity <= 0 Then
                        $l_i_TargetIdx += 1
                        ContinueLoop
                    EndIf

                    Local $l_i_MoveQty = ($l_i_SourceQtyToMove > $l_i_Capacity) ? $l_i_Capacity : $l_i_SourceQtyToMove
                    If $l_i_MoveQty <= 0 Then ExitLoop
                    Local $l_b_MoveFullQty = ($l_i_MoveQty = $l_i_SourceQty)

                    Item_MoveItem_($l_p_Item, $l_av2_Targets[$l_i_TargetIdx][0], $l_av2_Targets[$l_i_TargetIdx][1], $l_i_MoveQty)

                    Local $l_b_DoneSplit = False
                    Local $l_h_TimeoutSplit = TimerInit()
                    Do
                        Sleep(10 + $l_i_Ping)
                        If $l_b_MoveFullQty Then
                            Local $l_p_BagAfterSplit = Memory_Read($l_p_Item + $GC_I_OFFSET_ITEM_BAGPTR, "ptr")
                            If $l_p_BagAfterSplit <> $l_p_SourceBag Then
                                $l_i_SourceQty = 0
                                $l_b_DoneSplit = True
                                ExitLoop
                            EndIf
                        Else
                            Local $l_i_QtyAfterSplit = Memory_Read($l_p_Item + $GC_I_OFFSET_ITEM_QUANTITY, "short")
                            If $l_i_QtyAfterSplit < $l_i_SourceQty Then
                                $l_b_DoneSplit = True
                                $l_i_SourceQty = $l_i_QtyAfterSplit
                                ExitLoop
                            EndIf
                        EndIf
                    Until TimerDiff($l_h_TimeoutSplit) > (1500 + $l_i_Ping)
                    If Not $l_b_DoneSplit Then Return SetError(2, 0, False)

                    $l_av2_Targets[$l_i_TargetIdx][2] += $l_i_MoveQty
                    If $l_av2_Targets[$l_i_TargetIdx][2] >= $LC_I_STACK_LIMIT Then
                        $l_i_TargetIdx += 1
                    EndIf

                    $l_i_SourceQtyToMove -= $l_i_MoveQty
                    If Not $l_b_SingleStack Then
                        $a_i_Count -= $l_i_MoveQty
                        If $a_i_Count <= 0 Then Return True
                    EndIf
                WEnd
            EndIf

            If $l_i_SourceQtyToMove > 0 Then
                Local $l_ai_TargetSlot = AddOns_GetEmptyInventorySlot()
                If $l_ai_TargetSlot[0] = 0 Then Return SetError(1, 0, False)

                Local $l_i_MoveQtyRem = ($l_i_SourceQtyToMove > $LC_I_STACK_LIMIT) ? $LC_I_STACK_LIMIT : $l_i_SourceQtyToMove
                Local $l_b_MoveFullQtyRem = ($l_i_MoveQtyRem = $l_i_SourceQty)

                Item_MoveItem_($l_p_Item, $l_ai_TargetSlot[0], $l_ai_TargetSlot[1], $l_i_MoveQtyRem)

                Local $l_b_DoneRemainder = False
                Local $l_h_TimeoutRemainder = TimerInit()
                Do
                    Sleep(10 + $l_i_Ping)
                    If $l_b_MoveFullQtyRem Then
                        Local $l_p_BagAfterRemainder = Memory_Read($l_p_Item + $GC_I_OFFSET_ITEM_BAGPTR, "ptr")
                        If $l_p_BagAfterRemainder <> $l_p_SourceBag Then
                            $l_b_DoneRemainder = True
                            $l_i_SourceQty = 0
                            ExitLoop
                        EndIf
                    Else
                        Local $l_i_QtyAfterRemainder = Memory_Read($l_p_Item + $GC_I_OFFSET_ITEM_QUANTITY, "short")
                        If $l_i_QtyAfterRemainder < $l_i_SourceQty Then
                            $l_b_DoneRemainder = True
                            $l_i_SourceQty = $l_i_QtyAfterRemainder
                            ExitLoop
                        EndIf
                    EndIf
                Until TimerDiff($l_h_TimeoutRemainder) > (1500 + $l_i_Ping)
                If Not $l_b_DoneRemainder Then Return SetError(2, 0, False)

                If $a_i_StackFilter <> 1 And $l_i_TargetIdx >= $l_i_TargetCount Then
                    ReDim $l_av2_Targets[$l_i_TargetCount + 1][3]
                    $l_av2_Targets[$l_i_TargetCount][0] = $l_ai_TargetSlot[0]
                    $l_av2_Targets[$l_i_TargetCount][1] = $l_ai_TargetSlot[1]
                    $l_av2_Targets[$l_i_TargetCount][2] = $l_i_MoveQtyRem
                    $l_i_TargetIdx = $l_i_TargetCount
                    $l_i_TargetCount += 1
                EndIf

                $l_i_SourceQtyToMove -= $l_i_MoveQtyRem
                If Not $l_b_SingleStack Then
                    $a_i_Count -= $l_i_MoveQtyRem
                    If $a_i_Count <= 0 Then Return True
                EndIf
            EndIf

            If $l_b_SingleStack Then Return True
        Next
    Next

    Return SetError(3, 0, False)
EndFunc   ;==>AddOns_GetTotalItemCountbyModelID

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_DepositItemsToStorage
; Description....: Deposits items matching ModelID (and optional ExtraID) from inventory into
;                  storage. Can merge into partial stacks and/or split source stacks.
; Syntax.........: AddOns_DepositItemsToStorage ( $a_i_ModelID, $a_i_ExtraID = -1, _
;                  $a_i_StackFilter = -1, $a_b_MergeStacks = True, _
;                  $l_b_IncludeMaterialStorage = False )
; Parameters.....: $a_i_ModelID                - Int  : ModelID to deposit.
;                  $a_i_ExtraID                - Int  : ExtraID to match, -1 = any.
;                  $a_i_StackFilter            - Int  : -1=any, 1=full only, 2=non-full only.
;                  $a_b_MergeStacks            - Bool : True merges into existing partial stacks.
;                  $l_b_IncludeMaterialStorage - Bool : Include material storage panes.
; Return values..: Success - True
;                  Failure - False, with @error:
;                            | 2 = No free storage slot
;                            | 3 = Move/split timeout
; Author.........: KleuTSchi
; Remarks........: - Targets existing partial stacks in storage (cap 250) before allocating
;                    new slots when merging is enabled.
;                  - $a_i_StackFilter restricts which inventory stacks are eligible to move.
; Related........: AddOns_GetEmptyStorageSlot, Item_GetBagItemArray, Item_GetBagPtr, Item_GetInventoryArray,
;                  Item_GetStorageArray, Item_MoveItem_, Memory_Read, Other_GetPing, BitAND, DllCall, DllStructGetData,
;                  DllStructGetSize, SetError, Sleep, TimerDiff, TimerInit
; ===============================================================================================================================
Func AddOns_DepositItemsToStorage($a_i_ModelID, $a_i_ExtraID = -1, $a_i_StackFilter = -1, $a_b_MergeStacks = True, $l_b_IncludeMaterialStorage = False)
    Local Const $LC_I_STACK_LIMIT = 250
    Local Const $LC_I_ITEMFLAG_STACKABLE = 0x80000

    Local $l_i_Ping = Other_GetPing()

    Local $l_av2_StgArray = Item_GetStorageArray($l_b_IncludeMaterialStorage)
    Local $l_i_StgArraySize = UBound($l_av2_StgArray, $UBOUND_ROWS)

    Local $l_av2_Targets[0][3]
    Local $l_i_TargetCount = 0
    For $i = 0 To $l_i_StgArraySize - 1
        If $l_av2_StgArray[$i][$GC_I_INVENTORY_MODELID] <> $a_i_ModelID Then ContinueLoop
        If $a_i_ExtraID <> -1 And $l_av2_StgArray[$i][$GC_I_INVENTORY_EXTRAID] <> $a_i_ExtraID Then ContinueLoop
        If Not $l_av2_StgArray[$i][$GC_I_INVENTORY_ISSTACKABLE] Then ExitLoop
        Local $l_i_TargetQtySeed = $l_av2_StgArray[$i][$GC_I_INVENTORY_QUANTITY]
        If $l_i_TargetQtySeed >= $LC_I_STACK_LIMIT Then ContinueLoop

        ReDim $l_av2_Targets[$l_i_TargetCount + 1][3]
        $l_av2_Targets[$l_i_TargetCount][0] = $l_av2_StgArray[$i][$GC_I_INVENTORY_BAG]
        $l_av2_Targets[$l_i_TargetCount][1] = $l_av2_StgArray[$i][$GC_I_INVENTORY_SLOT]
        $l_av2_Targets[$l_i_TargetCount][2] = $l_i_TargetQtySeed
        $l_i_TargetCount += 1
    Next

    Local $l_ai_BagList[] = [ _
        $GC_I_INVENTORY_BACKPACK, $GC_I_INVENTORY_BELT_POUCH, _
        $GC_I_INVENTORY_BAG1, $GC_I_INVENTORY_BAG2, _
        $GC_I_INVENTORY_EQUIPMENT_PACK _
    ]

    Local $l_d_Struct_Item = DllStructCreate( _
        "byte[" & $GC_I_OFFSET_ITEM_EXTRA_ID & "];" & _
        "byte extraID;" & _
        "byte[" & ($GC_I_OFFSET_ITEM_FLAGS - ($GC_I_OFFSET_ITEM_EXTRA_ID + 1)) & "];" & _
        "dword itemFlag;" & _
        "dword modelID;" & _
        "byte[" & ($GC_I_OFFSET_ITEM_QUANTITY - ($GC_I_OFFSET_ITEM_MODEL_ID + 4)) & "];" & _
        "short quantity" _
    )
    Local $l_i_StructSize_Item = DllStructGetSize($l_d_Struct_Item)

    Local $l_i_TargetIdx = 0

    For $bag In $l_ai_BagList
        Local $l_p_SourceBag = Item_GetBagPtr($bag)
        If $l_p_SourceBag = 0 Then ContinueLoop

        Local $l_ap_ItemArray = Item_GetBagItemArray($l_p_SourceBag)
        Local $l_i_ItemCount = $l_ap_ItemArray[0]

        For $item = 1 To $l_i_ItemCount
            Local $l_p_Item = $l_ap_ItemArray[$item]
            If $l_p_Item = 0 Then ContinueLoop

            DllCall($g_h_Kernel32, "bool", "ReadProcessMemory", _
                "handle", $g_h_GWProcess, _
                "ptr", $l_p_Item, _
                "struct*", $l_d_Struct_Item, _
                "ulong_ptr", $l_i_StructSize_Item, _
                "ulong_ptr*", 0 _
            )

            Local $l_i_CurrentModelID = DllStructGetData($l_d_Struct_Item, "modelID")
            If $l_i_CurrentModelID <> $a_i_ModelID Then ContinueLoop
            Local $l_i_CurrentExtraID = DllStructGetData($l_d_Struct_Item, "extraID")
            If $a_i_ExtraID <> -1 And $l_i_CurrentExtraID <> $a_i_ExtraID Then ContinueLoop

            Local $l_i_ItemFlag = DllStructGetData($l_d_Struct_Item, "itemFlag")
            Local $l_b_Stackable = BitAND($l_i_ItemFlag, $LC_I_ITEMFLAG_STACKABLE) > 0
            Local $l_i_SourceQty = DllStructGetData($l_d_Struct_Item, "quantity")

            If $a_i_StackFilter <> 0 Then
                If $a_i_StackFilter = 1 And $l_i_SourceQty < $LC_I_STACK_LIMIT Then ContinueLoop ; FULL only
                If $a_i_StackFilter = 2 And $l_i_SourceQty = $LC_I_STACK_LIMIT Then ContinueLoop ; NON-full only
            EndIf

            If Not $a_b_MergeStacks Or Not $l_b_Stackable Then
                Local $l_ai_TargetSlot = AddOns_GetEmptyStorageSlot()
                If $l_ai_TargetSlot[0] = 0 Then Return SetError(2, 0, False)

                Local $l_s_StoreMsg = StoreNotify_Describe($l_p_Item, $l_i_SourceQty)
                Item_MoveItem_($l_p_Item, $l_ai_TargetSlot[0], $l_ai_TargetSlot[1])

                Local $l_b_DoneStackable = False
                Local $l_h_TimeoutStackable = TimerInit()
                Do
                    Sleep(10 + $l_i_Ping)
                    Local $l_p_BagAfterStackable = Memory_Read($l_p_Item + $GC_I_OFFSET_ITEM_BAGPTR, "ptr")
                    If $l_p_BagAfterStackable <> $l_p_SourceBag Then
                        $l_b_DoneStackable = True
                        ExitLoop
                    EndIf
                Until TimerDiff($l_h_TimeoutStackable) > (5000 + $l_i_Ping)
                If Not $l_b_DoneStackable Then Return SetError(3, 0, AddOns_DepositTimeout($a_i_ModelID))
                StoreNotify_Queue($l_s_StoreMsg)

                ContinueLoop
            EndIf

            Local $l_b_SplitStacks = ($a_i_StackFilter <> 1)
            If $l_b_SplitStacks And $l_i_TargetIdx < $l_i_TargetCount Then
                While $l_i_SourceQty > 0 And $l_i_TargetIdx < $l_i_TargetCount
                    Local $l_i_TargetQty = $l_av2_Targets[$l_i_TargetIdx][2]
                    Local $l_i_Capacity = $LC_I_STACK_LIMIT - $l_i_TargetQty
                    If $l_i_Capacity <= 0 Then
                        $l_i_TargetIdx += 1
                        ContinueLoop
                    EndIf

                    Local $l_i_MoveQty = ($l_i_SourceQty > $l_i_Capacity) ? $l_i_Capacity : $l_i_SourceQty
                    If $l_i_MoveQty <= 0 Then ExitLoop
                    Local $l_b_MoveFullQty = ($l_i_MoveQty = $l_i_SourceQty)

                    Local $l_s_SplitMsg = StoreNotify_Describe($l_p_Item, $l_i_MoveQty)
                    Item_MoveItem_($l_p_Item, $l_av2_Targets[$l_i_TargetIdx][0], $l_av2_Targets[$l_i_TargetIdx][1], $l_i_MoveQty)

                    Local $l_b_DoneSplit = False
                    Local $l_h_TimeoutSplit = TimerInit()
                    Do
                        Sleep(10 + $l_i_Ping)
                        If $l_b_MoveFullQty Then
                            Local $l_p_BagAfterSplit = Memory_Read($l_p_Item + $GC_I_OFFSET_ITEM_BAGPTR, "ptr")
                            If $l_p_BagAfterSplit <> $l_p_SourceBag Then
                                $l_i_SourceQty = 0
                                $l_b_DoneSplit = True
                                ExitLoop
                            EndIf
                        Else
                            Local $l_i_QtyAfterSplit = Memory_Read($l_p_Item + $GC_I_OFFSET_ITEM_QUANTITY, "short")
                            If $l_i_QtyAfterSplit < $l_i_SourceQty Then
                                $l_b_DoneSplit = True
                                $l_i_SourceQty = $l_i_QtyAfterSplit
                                ExitLoop
                            EndIf
                        EndIf
                    Until TimerDiff($l_h_TimeoutSplit) > (5000 + $l_i_Ping)
                    If Not $l_b_DoneSplit Then Return SetError(3, 0, AddOns_DepositTimeout($a_i_ModelID))
                    StoreNotify_Queue($l_s_SplitMsg)

                    $l_av2_Targets[$l_i_TargetIdx][2] += $l_i_MoveQty
                    If $l_av2_Targets[$l_i_TargetIdx][2] >= $LC_I_STACK_LIMIT Then
                        $l_i_TargetIdx += 1
                    EndIf
                WEnd
            EndIf

            If $l_i_SourceQty > 0 Then
                Local $l_i_NewStackQty = $l_i_SourceQty
                Local $l_ai_TargetSlot = AddOns_GetEmptyStorageSlot()
                If $l_ai_TargetSlot[0] = 0 Then Return SetError(2, 0, False)

                Local $l_s_RemainderMsg = StoreNotify_Describe($l_p_Item, $l_i_SourceQty)
                Item_MoveItem_($l_p_Item, $l_ai_TargetSlot[0], $l_ai_TargetSlot[1])

                Local $l_b_DoneRemainder = False
                Local $l_h_TimeoutRemainder = TimerInit()
                Do
                    Sleep(10 + $l_i_Ping)
                    Local $l_p_BagAfterRemainder = Memory_Read($l_p_Item + $GC_I_OFFSET_ITEM_BAGPTR, "ptr")
                    If $l_p_BagAfterRemainder <> $l_p_SourceBag Then
                        $l_b_DoneRemainder = True
                        ExitLoop
                    EndIf
                Until TimerDiff($l_h_TimeoutRemainder) > (5000 + $l_i_Ping)
                If Not $l_b_DoneRemainder Then Return SetError(3, 0, AddOns_DepositTimeout($a_i_ModelID))
                StoreNotify_Queue($l_s_RemainderMsg)

                If $a_i_StackFilter <> 1 And $l_i_TargetIdx >= $l_i_TargetCount Then
                    ReDim $l_av2_Targets[$l_i_TargetCount + 1][3]
                    $l_av2_Targets[$l_i_TargetCount][0] = $l_ai_TargetSlot[0]
                    $l_av2_Targets[$l_i_TargetCount][1] = $l_ai_TargetSlot[1]
                    $l_av2_Targets[$l_i_TargetCount][2] = $l_i_NewStackQty
                    $l_i_TargetIdx = $l_i_TargetCount
                    $l_i_TargetCount += 1
                EndIf
            EndIf
        Next
    Next

    If StoreNotify_Enabled() Then StoreNotify_Flush()
    Return True
EndFunc   ;==>AddOns_DepositItemsToStorage

; A deposit move was not confirmed in time: say so instead of stopping silently, and still post what did get stored.
Func AddOns_DepositTimeout($a_i_ModelID)
    If $g_i_StorageLastPane >= 4 And Item_GetBagInfo($GC_I_INVENTORY_STORAGE1 + $g_i_StorageLastPane, "ItemCount") = 0 Then
        AddOns_Out("[INFO] Chest tab " & ($g_i_StorageLastPane + 1) & " is not unlocked; the other tabs are full")
        $g_i_StoragePanes = $g_i_StorageLastPane
        $g_i_StorageLastPane = 0
        If StoreNotify_Enabled() Then StoreNotify_Flush()
        Return False
    EndIf
    AddOns_Out("[WARN] Moving item model " & $a_i_ModelID & " to storage was not confirmed; it stays in the bags for the next visit")
    If StoreNotify_Enabled() Then StoreNotify_Flush()
    Return False
EndFunc   ;==>AddOns_DepositTimeout

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetUseBag
; Description....: Checks if a bag ID is allowed by the provided bag toggles (Bag1..Bag4).
; Syntax.........: AddOns_GetUseBag ( $a_i_Bag, $a_b_Bag1, $a_b_Bag2, $a_b_Bag3, $a_b_Bag4 )
; Parameters.....: $a_i_Bag   - Int  : One of $GC_I_INVENTORY_BACKPACK | _BELT_POUCH | _BAG1 | _BAG2.
;                  $a_b_Bag1  - Bool : Allow Backpack.
;                  $a_b_Bag2  - Bool : Allow Belt Pouch.
;                  $a_b_Bag3  - Bool : Allow Bag1.
;                  $a_b_Bag4  - Bool : Allow Bag2.
; Return values..: Success - Bool (True if the bag is allowed or not one of the 4 known bags).
;                  Failure - n/a
; Author.........: KleuTSchi
; Remarks........: Unknown/non-listed bag IDs default to True.
; Related........: (none)
; ===============================================================================================================================
Func AddOns_GetUseBag($a_i_Bag, $a_b_Bag1, $a_b_Bag2, $a_b_Bag3, $a_b_Bag4)
    Switch $a_i_Bag
        Case $GC_I_INVENTORY_BACKPACK
            Return $a_b_Bag1
        Case $GC_I_INVENTORY_BELT_POUCH
            Return $a_b_Bag2
        Case $GC_I_INVENTORY_BAG1
            Return $a_b_Bag3
        Case $GC_I_INVENTORY_BAG2
            Return $a_b_Bag4
        Case Else
            Return True
    EndSwitch
EndFunc   ;==>AddOns_GetUseBag

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_FindIDKit
; Description....: Scans an inventory array and returns a compact list of identification kits
;                  with their remaining uses.
; Syntax.........: AddOns_FindIDKit ( $a_av2_Inv )
; Parameters.....: $a_av2_Inv - NxM array as returned by Item_GetInventoryArray().
; Return values..: Success - Nx2 array [KitItemID, Uses] (can be 0×2 if none found).
;                  Failure - n/a
; Author.........: KleuTSchi
; Remarks........: Uses the item Value field to derive remaining uses:
;                  Normal kit → Int(Value/2); Superior kit → Int((4*Value+5)/10).
; Related........: Int, UBound
; ===============================================================================================================================
Func AddOns_FindIDKit($a_av2_Inv)
    Local $l_i_ItemCnt = UBound($a_av2_Inv)
    Local $l_a_Kits[$l_i_ItemCnt][2]
    Local $l_i_IDKitCnt = 0

    For $i = 0 To $l_i_ItemCnt - 1
        Local $l_i_ModelID = $a_av2_Inv[$i][$GC_I_INVENTORY_MODELID]
        If $l_i_ModelID <> $GC_I_MODELID_IDENTIFICATION_KIT And $l_i_ModelID <> $GC_I_MODELID_SUPERIOR_IDENTIFICATION_KIT Then ContinueLoop

        Local $l_p_ItemID = $a_av2_Inv[$i][$GC_I_INVENTORY_ITEMID]
        Local $l_i_Value   = $a_av2_Inv[$i][$GC_I_INVENTORY_VALUE]

        Local $l_i_Uses = ($l_i_ModelID = $GC_I_MODELID_IDENTIFICATION_KIT) ? Int($l_i_Value / 2) : Int((4 * $l_i_Value + 5) / 10)

        $l_a_Kits[$l_i_IDKitCnt][0] = $l_p_ItemID
        $l_a_Kits[$l_i_IDKitCnt][1] = $l_i_Uses
        $l_i_IDKitCnt += 1
    Next

    ReDim $l_a_Kits[$l_i_IDKitCnt][2]
    Return $l_a_Kits
EndFunc   ;==>AddOns_FindIDKit


; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_FreeSlotForIDKit
; Description....: Frees exactly one inventory slot by selling one lowest-priority eligible
;                  weapon at the Merchant to make room for an identification kit.
; Syntax.........: AddOns_FreeSlotForIDKit ( $a_av2_Inv, $a_b_Bag1 = True, $a_b_Bag2 = True, $a_b_Bag3 = True, $a_b_Bag4 = True )
; Parameters.....: $a_av2_Inv - NxM inventory array (Item_GetInventoryArray()).
;                  $a_b_Bag1..4 - Bools to restrict which bags are eligible to sell from.
; Return values..: Success - True (one item sold).
;                  Failure - False (no suitable item found).
; Author.........: KleuTSchi
; Remarks........: - Skips rare skins (ItemFilter_IsRareSkin).
;                  - Priority order is controlled by an internal map (bows highest priority to
;                    sell first). If a top-rank match is found, it is sold immediately.
;                  - Honors bag toggles via AddOns_GetUseBag.
; Related........: AddOns_GetUseBag, AddOns_Out, ItemFilter_IsRareSkin, MapExists, Merchant_SellItem, Other_GetPing, Sleep
; ===============================================================================================================================
Func AddOns_FreeSlotForIDKit($a_av2_Inv, $a_b_Bag1 = True, $a_b_Bag2 = True, $a_b_Bag3 = True, $a_b_Bag4 = True)
    ; PriorityRank (lower = sell sooner)
    Local $l_m_TypePriority[]
    $l_m_TypePriority[5] = 0    ; Bow
    $l_m_TypePriority[15] = 1   ; Hammer
	$l_m_TypePriority[2] = 2    ; Axe
    $l_m_TypePriority[35] = 3   ; Scythe
    $l_m_TypePriority[36] = 4   ; Spear
    $l_m_TypePriority[27] = 5   ; Sword
    $l_m_TypePriority[32] = 6   ; Daggers
    $l_m_TypePriority[26] = 7   ; Staff
    $l_m_TypePriority[12] = 8   ; Focus
    $l_m_TypePriority[22] = 9   ; Wand
    $l_m_TypePriority[24] = 10  ; Shield

    Local $l_i_BestIdx = -1
    Local $l_i_BestRank = 999
    Local $l_i_Ping = Other_GetPing()

    For $i = 0 To UBound($a_av2_Inv, 1) - 1
        Local $l_i_Bag = $a_av2_Inv[$i][$GC_I_INVENTORY_BAG]
        If Not AddOns_GetUseBag($l_i_Bag, $a_b_Bag1, $a_b_Bag2, $a_b_Bag3, $a_b_Bag4) Then ContinueLoop

        Local $l_i_ModelID = $a_av2_Inv[$i][$GC_I_INVENTORY_MODELID]
        If ItemFilter_IsRareSkin($l_i_ModelID) Then ContinueLoop

        Local $l_i_Type = $a_av2_Inv[$i][$GC_I_INVENTORY_ITEMTYPE]
        If Not MapExists($l_m_TypePriority, $l_i_Type) Then ContinueLoop

        Local $l_i_Rank = $l_m_TypePriority[$l_i_Type]

        If $l_i_Rank = 0 Then
            Merchant_SellItem($a_av2_Inv[$i][$GC_I_INVENTORY_PTR])
            Sleep(150 + $l_i_Ping)
            Return True
        EndIf

        If $l_i_Rank < $l_i_BestRank Then
            $l_i_BestRank = $l_i_Rank
            $l_i_BestIdx  = $i
        EndIf
    Next

    If $l_i_BestIdx <> -1 Then
        Merchant_SellItem($a_av2_Inv[$l_i_BestIdx][$GC_I_INVENTORY_PTR])
        Sleep(150 + $l_i_Ping)
        Return True
    EndIf

    AddOns_Out("[ERR] No suitable item found to sell to make space for an ID Kit")
    Return False
EndFunc   ;==>AddOns_FreeSlotForIDKit

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_EnsureActiveIDKit
; Description....: Ensures there is a usable identification kit; advances to the next kit
;                  when depleted, or buys a new kit (with optional storage gold withdraw) and
;                  refreshes the inventory snapshot and kit list.
; Syntax.........: AddOns_EnsureActiveIDKit ( ByRef $a_ai2_Kits, ByRef $a_i_ActiveKitIdx, _
;                  ByRef $a_i_ActiveKitID, ByRef $a_i_ActiveKitUses, ByRef $l_av2_Inv, _
;                  $a_i_KitToBuy, $a_i_KitCost, _
;                  $a_b_Bag1 = True, $a_b_Bag2 = True, $a_b_Bag3 = True, $a_b_Bag4 = True )
; Parameters.....: $a_ai2_Kits        - ByRef Nx2 array [KitItemID, Uses]; updated in-place.
;                  $a_i_ActiveKitIdx  - ByRef Int index into $a_ai2_Kits; advanced as needed.
;                  $a_i_ActiveKitID   - ByRef Int ItemID of the active kit (out).
;                  $a_i_ActiveKitUses - ByRef Int remaining uses of active kit (out).
;                  $l_av2_Inv         - ByRef inventory array; refreshed after purchase.
;                  $a_i_KitToBuy      - Int  ModelID of kit to buy.
;                  $a_i_KitCost       - Int  Price in gold.
;                  $a_b_Bag1..4       - Bool bag-eligibility flags for freeing space if needed.
; Return values..: Success - True
;                  Failure - False, with @error:
;                            | 11 = Could not free slot (AddOns_FreeSlotForIDKit failed)
;                            | 12 = Buy failed even after withdrawing gold
;                            | 13 = Insufficient storage gold
;                            | 14 = Inventory refresh returned empty
;                            | 15 = Kit not found after successful buy
; Author.........: KleuTSchi
; Remarks........: - Attempts a single-slot free via AddOns_FreeSlotForIDKit if inventory is full.
;                  - Withdraws gold from storage when the first Merchant_BuyItem fails and
;                    storage has enough funds.
;                  - Rebuilds the kit list after purchase using AddOns_FindIDKit.
; Related........: AddOns_FindIDKit, AddOns_FreeSlotForIDKit, AddOns_GetEmptyInventorySlotCount, Item_GetInventoryArray,
;                  Item_GetInventoryInfo, Item_WithdrawGold, Merchant_BuyItem, Other_GetPing, Sleep, UBound
; ===============================================================================================================================
Func AddOns_EnsureActiveIDKit( _
        ByRef $a_ai2_Kits, _
        ByRef $a_i_ActiveKitIdx, _
        ByRef $a_i_ActiveKitID, _
        ByRef $a_i_ActiveKitUses, _
        ByRef $a_av2_Inv, _
        $a_i_KitToBuy, $a_i_KitCost, _
        $a_b_Bag1 = True, $a_b_Bag2 = True, $a_b_Bag3 = True, $a_b_Bag4 = True _
    )

    ; Advance past exhausted kits
    Local $l_i_KitCnt = UBound($a_ai2_Kits)
    While $a_i_ActiveKitIdx < $l_i_KitCnt And $a_ai2_Kits[$a_i_ActiveKitIdx][1] <= 0
        $a_i_ActiveKitIdx += 1
    WEnd

    If $a_i_ActiveKitIdx < $l_i_KitCnt Then
        $a_i_ActiveKitID = $a_ai2_Kits[$a_i_ActiveKitIdx][0]
        $a_i_ActiveKitUses = $a_ai2_Kits[$a_i_ActiveKitIdx][1]
        Return True
    EndIf

    ; No kit left -> attempt to make room and buy one
    If AddOns_GetEmptyInventorySlotCount() = 0 Then
        If Not AddOns_FreeSlotForIDKit($a_av2_Inv, $a_b_Bag1, $a_b_Bag2, $a_b_Bag3, $a_b_Bag4) Then
            Return SetError(11, 0, False)
        EndIf
    EndIf

    Local $l_i_Ping = Other_GetPing()
    If Not Merchant_BuyItem($a_i_KitToBuy) Then
        If Item_GetInventoryInfo("GoldStorage") >= $a_i_KitCost Then
            Item_WithdrawGold(500)
            Sleep(500 + $l_i_Ping)
            If Not Merchant_BuyItem($a_i_KitToBuy) Then
                Return SetError(12, 0, False)
            EndIf
        Else
            Return SetError(13, 0, False)
        EndIf
    EndIf
    Sleep(150 + $l_i_Ping)

    ; Refresh full inventory
    $a_av2_Inv = Item_GetInventoryArray()
    If UBound($a_av2_Inv) = 0 Then Return SetError(14, 0, False)

    Local $l_ai2_NewKits = AddOns_FindIDKit($a_av2_Inv)
    If UBound($l_ai2_NewKits) = 0 Then Return SetError(15, 0, False)

    $a_ai2_Kits = $l_ai2_NewKits
    $a_i_ActiveKitIdx = 0
    $a_i_ActiveKitID = $a_ai2_Kits[0][0]
    $a_i_ActiveKitUses = $a_ai2_Kits[0][1]
    Return True
EndFunc   ;==>AddOns_EnsureActiveIDKit

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_IdentifyInventory
; Description....: Identifies items in the player inventory according to rarity filters, consuming 
;                  uses from available identification kits and buying new kits when needed.
; Syntax.........: AddOns_IdentifyInventory ( _
;                  $a_i_IncludeBag1 = True, $a_i_IncludeBag2 = True, _
;                  $a_i_IncludeBag3 = True, $a_i_IncludeBag4 = True, _
;                  $a_b_IDWhiteItems = False, $a_b_IDBlueItems = True, _
;                  $a_b_IDPurpleItems = True, $a_b_IDGoldItems = True, _
;                  $a_i_KitToBuy = $GC_I_MODELID_SUPERIOR_IDENTIFICATION_KIT )
; Parameters.....: $a_i_IncludeBag1..4 - Bool: bag eligibility (also used when freeing a slot).
;                  $a_b_IDWhiteItems   - Bool: identify white items.
;                  $a_b_IDBlueItems    - Bool: identify blue items.
;                  $a_b_IDPurpleItems  - Bool: identify purple items.
;                  $a_b_IDGoldItems    - Bool: identify gold items.
;                  $a_i_KitToBuy       - Int : ModelID of kit to auto-purchase if needed.
; Return values..: Success - Int count of items identified.
;                  Failure - 0 with @error:
;                            | 1 = Inventory array empty
;                            | 11..15 = bubbled from AddOns_EnsureActiveIDKit (see its header)
; Author.........: KleuTSchi
; Remarks........: - Never identifies green items.
;                  - Waits up to ~2.5s for the identify flag to update per item.
;                  - Shares the bag-eligibility flags with the free-slot path so selling
;                    respects the same constraints.
; Related........: AddOns_EnsureActiveIDKit, AddOns_FindIDKit, AddOns_Out, Core_SendPacket, Item_GetInventoryArray,
;                  Item_GetItemInfoByItemID, Other_GetPing, Sleep, TimerDiff, TimerInit, UBound
; ===============================================================================================================================
Func AddOns_IdentifyInventory( _
        $a_i_IncludeBag1 = True, _
        $a_i_IncludeBag2 = True, _
        $a_i_IncludeBag3 = True, _
        $a_i_IncludeBag4 = True, _
        $a_b_IDWhiteItems = False, _
        $a_b_IDBlueItems = True, _
        $a_b_IDPurpleItems = True, _
        $a_b_IDGoldItems = True, _
        $a_i_KitToBuy = $GC_I_MODELID_SUPERIOR_IDENTIFICATION_KIT _
    )

    Local $l_i_Identified = 0

    ; Initial snapshot
    Local $l_av2_Inv = Item_GetInventoryArray()
    Local $l_i_ItemCnt = UBound($l_av2_Inv, $UBOUND_ROWS)
    If $l_i_ItemCnt <= 0 Then Return SetError(1, 0, $l_i_Identified)

    Local $l_i_Ping = Other_GetPing()
    Local $l_i_KitCost = ($a_i_KitToBuy = $GC_I_MODELID_SUPERIOR_IDENTIFICATION_KIT) ? 500 : 100

    ; Build current kit list and ensure we have an active kit
    Local $l_ai2_Kits = AddOns_FindIDKit($l_av2_Inv)
    Local $l_i_KitIdx = 0, $l_i_KitItemID = 0, $l_i_KitUses = 0

    If Not AddOns_EnsureActiveIDKit( _
            $l_ai2_Kits, _
            $l_i_KitIdx, _
            $l_i_KitItemID, _
            $l_i_KitUses, _
            $l_av2_Inv, _
            $a_i_KitToBuy, _
            $l_i_KitCost, _
            $a_i_IncludeBag1, $a_i_IncludeBag2, $a_i_IncludeBag3, $a_i_IncludeBag4 _
        ) Then
        Return SetError(@error, 0, $l_i_Identified)
    EndIf

    Local $l_i_InvIdx = 0

    While True
        ; Refresh current inventory size each iteration
        $l_i_ItemCnt = UBound($l_av2_Inv, $UBOUND_ROWS)

        If $l_i_ItemCnt <= 0 Then ExitLoop
        If $l_i_InvIdx >= $l_i_ItemCnt Then ExitLoop

        If $l_av2_Inv[$l_i_InvIdx][$GC_I_INVENTORY_ISIDENTIFIED] Then
            $l_i_InvIdx += 1
            ContinueLoop
        EndIf

        Local $l_i_Rarity = $l_av2_Inv[$l_i_InvIdx][$GC_I_INVENTORY_RARITY]
        Switch $l_i_Rarity
            Case $GC_I_RARITY_WHITE
                If Not $a_b_IDWhiteItems Then
                    $l_i_InvIdx += 1
                    ContinueLoop
                EndIf
            Case $GC_I_RARITY_BLUE
                If Not $a_b_IDBlueItems Then
                    $l_i_InvIdx += 1
                    ContinueLoop
                EndIf
            Case $GC_I_RARITY_PURPLE
                If Not $a_b_IDPurpleItems Then
                    $l_i_InvIdx += 1
                    ContinueLoop
                EndIf
            Case $GC_I_RARITY_GOLD
                If Not $a_b_IDGoldItems Then
                    $l_i_InvIdx += 1
                    ContinueLoop
                EndIf
            Case $GC_I_RARITY_GREEN
                $l_i_InvIdx += 1
                ContinueLoop
        EndSwitch

        Local $l_i_ItemID = $l_av2_Inv[$l_i_InvIdx][$GC_I_INVENTORY_ITEMID]

        ; Ensure we have a kit with remaining uses (advance or buy/refresh as needed)
        If $l_i_KitUses <= 0 Then
            $l_i_KitIdx += 1
            If Not AddOns_EnsureActiveIDKit( _
                    $l_ai2_Kits, _
                    $l_i_KitIdx, _
                    $l_i_KitItemID, _
                    $l_i_KitUses, _
                    $l_av2_Inv, _
                    $a_i_KitToBuy, _
                    $l_i_KitCost, _
                    $a_i_IncludeBag1, $a_i_IncludeBag2, $a_i_IncludeBag3, $a_i_IncludeBag4 _
                ) Then
                Return SetError(@error, 0, $l_i_Identified)
            EndIf
        EndIf

        Core_SendPacket(0xC, $GC_I_HEADER_ITEM_IDENTIFY, $l_i_KitItemID, $l_i_ItemID)

        Local $l_i_Timeout = TimerInit()
        Do
            Sleep(10 + $l_i_Ping)
        Until Item_GetItemInfoByItemID($l_i_ItemID, "IsIdentified") Or TimerDiff($l_i_Timeout) > 2500

        $l_i_KitUses -= 1
        $l_ai2_Kits[$l_i_KitIdx][1] = $l_i_KitUses
        $l_i_Identified += 1

        $l_i_InvIdx += 1
    WEnd

    Return $l_i_Identified
EndFunc   ;==>AddOns_IdentifyInventory

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_SellInventory
; Description....: Sells merchant-eligible items from the selected inventory bags.
; Syntax.........: AddOns_SellInventory ( _
;                  $a_i_IncludeBag1 = True, $a_i_IncludeBag2 = True, _
;                  $a_i_IncludeBag3 = True, $a_i_IncludeBag4 = True )
; Parameters.....: $a_i_IncludeBag1..4 - Bool flags to select bags to process.
; Return values..: Success - Int count of items sold.
;                  Failure - 0 with @error:
;                            | 1 = Inventory array empty
; Author.........: KleuTSchi
; Remarks........: - Decides sellability via ItemFilter_CanSellToMerchant_OS.
;                  - Expects to be at a merchant.
; Related........: AddOns_GetEmptyStorageSlot, AddOns_Out, GUI_PerRunAvg, GUICtrlSetData, Item_GetInventoryArray,
;                  ItemFilter_CanSellToMerchant_OS, Merchant_SellItem, Other_GetPing, Sleep, UBound
; ===============================================================================================================================
Func AddOns_SellInventory($a_i_IncludeBag1 = True, $a_i_IncludeBag2 = True, $a_i_IncludeBag3 = True, $a_i_IncludeBag4 = True)
    Local $l_av2_Inv = Item_GetInventoryArray($a_i_IncludeBag1, $a_i_IncludeBag2, $a_i_IncludeBag3, $a_i_IncludeBag4)
    Local $l_i_ItemCnt = UBound($l_av2_Inv)

    If $l_i_ItemCnt = 0 Then
        AddOns_Out("[ERR] Inventory array is empty")
        Return SetError(1, 0, 0)
    EndIf

    Local $l_i_Ping = Other_GetPing()
    Local $l_i_Sold = 0
    Local $l_ai_SoldIDs[0]

    For $i = 0 To $l_i_ItemCnt - 1
        Local $l_p_Item = $l_av2_Inv[$i][$GC_I_INVENTORY_PTR]
        Local $l_i_Type = $l_av2_Inv[$i][$GC_I_INVENTORY_ITEMTYPE]
        Local $l_i_Value = $l_av2_Inv[$i][$GC_I_INVENTORY_VALUE]
        Local $l_i_ModelID = $l_av2_Inv[$i][$GC_I_INVENTORY_MODELID]

        If Not ItemFilter_CanSellToMerchant_OS($l_p_Item, $l_i_Type, $l_i_ModelID, $l_i_Value) Then ContinueLoop
        ; Fiber farm keeps dual vamp golds and perfect shields (stored afterwards), like gw-suite.
        If Farm_KeepsRares() And (Fiber_IsKeeper($l_p_Item) Or Farm_StoresGold($l_p_Item)) Then ContinueLoop

        Merchant_SellItem($l_p_Item)
        Sleep(50 + $l_i_Ping)
        $l_i_Sold += 1
        ReDim $l_ai_SoldIDs[$l_i_Sold]
        $l_ai_SoldIDs[$l_i_Sold - 1] = $l_av2_Inv[$i][$GC_I_INVENTORY_ITEMID]
    Next

    ; Sell requests are fire-and-forget: on a busy machine some never go through. Wait for every sold item to leave the
    ; bags, resend the ones still there (twice, waiting longer each time) and report anything that is left over, so the
    ; deposit step never mistakes an unsold item for one the farm keeps.
    Local $l_i_Pending = 0
    For $l_i_Try = 1 To 3
        If $l_i_Sold = 0 Then ExitLoop
        Local $l_m_Left = AddOns_InventoryItemMap($a_i_IncludeBag1, $a_i_IncludeBag2, $a_i_IncludeBag3, $a_i_IncludeBag4)
        Local $l_h_Wait = TimerInit()
        Do
            $l_i_Pending = 0
            For $l_i_ID In $l_ai_SoldIDs
                If MapExists($l_m_Left, $l_i_ID) Then $l_i_Pending += 1
            Next
            If $l_i_Pending = 0 Then ExitLoop
            Sleep(100 + $l_i_Ping)
            $l_m_Left = AddOns_InventoryItemMap($a_i_IncludeBag1, $a_i_IncludeBag2, $a_i_IncludeBag3, $a_i_IncludeBag4)
        Until TimerDiff($l_h_Wait) > (2000 * $l_i_Try + $l_i_Ping)
        If $l_i_Pending = 0 Or $l_i_Try = 3 Then ExitLoop

        AddOns_Out("[WARN] " & $l_i_Pending & " item(s) did not sell, retrying")
        For $l_i_ID In $l_ai_SoldIDs
            If Not MapExists($l_m_Left, $l_i_ID) Then ContinueLoop
            Merchant_SellItem($l_i_ID)
            Sleep(150 + $l_i_Ping)
        Next
    Next
    If $l_i_Pending > 0 Then AddOns_Out("[WARN] " & $l_i_Pending & " item(s) still unsold; they stay in the bags until the next merchant visit")

    Return $l_i_Sold - $l_i_Pending
EndFunc   ;==>AddOns_SellInventory

; Returns a Map of item ID -> True for every item currently in the selected bags.
Func AddOns_InventoryItemMap($a_i_IncludeBag1 = True, $a_i_IncludeBag2 = True, $a_i_IncludeBag3 = True, $a_i_IncludeBag4 = True)
    Local $l_m_IDs[]
    Local $l_av2_Inv = Item_GetInventoryArray($a_i_IncludeBag1, $a_i_IncludeBag2, $a_i_IncludeBag3, $a_i_IncludeBag4)
    For $i = 0 To UBound($l_av2_Inv) - 1
        $l_m_IDs[$l_av2_Inv[$i][$GC_I_INVENTORY_ITEMID]] = True
    Next
    Return $l_m_IDs
EndFunc   ;==>AddOns_InventoryItemMap
#EndRegion Inventory

#Region Travel
; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_RndTravel
; Description....: Travels to a target outpost/zone using a randomized district (region + language) selection.
;                  If already in the target map (and not in an explorable instance), optionally hops to a different district.
; Syntax.........: AddOns_RndTravel ( $a_i_MapID [, $a_b_SwitchDistrict = True ] )
; Parameters.....: $a_i_MapID          - Int  : Target MapID.
;                  $a_b_SwitchDistrict - Bool : If True and already in the target outpost,
;                                               switch to a different district; otherwise a
;                                               deterministic default district is used.
;                  $a_i_Mode           - Int  : Mode to set preferred region.
; Return values..: Success - Bool True  (map load completed).
;                  Failure - Bool False (Map_WaitMapIsLoaded failed).
; Author.........: KleuTSchi
; Remarks........: - District pool is defined by two parallel arrays (LC_AI_REGIONS / LC_AI_LANGUAGES). Their lengths MUST match.
;                  - Region/Language order: eu-en, eu-fr, eu-ger, eu-it, eu-sp, eu-po, eu-ru, us-en, int, asia-kr, asia-ch, asia-jp
;                                           [2, 2, 2, 2, 2, 2, 2, 0, -2, 1, 3, 4]
;                                           [0, 2, 3, 4, 5, 9, 10, 0, 0, 0, 0, 0]
;                  - When not currently in the target map OR when in an explorable instance,
;                    a random district index in is chosen.
;                  - When already in the target outpost and $a_b_SwitchDistrict=True, a random
;                    index is chosen and then adjusted to differ from the current (region,
;                    language) pair (simple +1 wrap).
;                  - Uses Map_InitMapIsLoaded/Map_WaitMapIsLoaded as load gates around Ui_MoveMap.
; Related........: Map_GetCharacterInfo, Map_GetInstanceInfo, Map_InitMapIsLoaded, _
;                  Map_WaitMapIsLoaded, Ui_MoveMap, Mod, Random
; ===============================================================================================================================
Func AddOns_RndTravel($a_i_MapID, $a_b_SwitchDistrict = True, $a_i_Mode = 1) ; 0 = All, 1 = EU-only, 2 = US-only, 3 = Asia-only
    Local Const $LC_AI_REGIONS[] = [2, 2, 2, 2, 2, 2, 2, 0, -2, 1, 3, 4]
    Local Const $LC_AI_LANGUAGES[] = [0, 2, 3, 4, 5, 9, 10, 0, 0, 0, 0, 0]

    Local $l_i_DistrictMin = 0, $l_i_DistrictMax = 11
    Switch $a_i_Mode
        Case 1 ; EU-only (No EU-EN)
            $l_i_DistrictMin = 1
            $l_i_DistrictMax = 6
        Case 2 ; EU-only (ALL)
            $l_i_DistrictMax = 6
        Case 3 ; US-only
            $l_i_DistrictMin = 7
            $l_i_DistrictMax = 8
        Case 4 ; Asia-only
            $l_i_DistrictMin = 9
    EndSwitch

    Local $l_i_ValidDistricts = $l_i_DistrictMax - $l_i_DistrictMin + 1

    Local $l_i_CurrentMap = Map_GetCharacterInfo("MapID")
    Local $l_i_CurrentRegion = Map_GetCharacterInfo("Region")
    Local $l_i_CurrentLanguage = Map_GetCharacterInfo("Language")

    If $l_i_CurrentMap <> $a_i_MapID Or Map_GetInstanceInfo("IsExplorable") Then
        Local $l_i_Idx = Random($l_i_DistrictMin, $l_i_DistrictMax, 1)
    Else
        If $a_b_SwitchDistrict Then
            If $l_i_ValidDistricts = 1 Then Return True
            Local $l_i_Idx = Random($l_i_DistrictMin, $l_i_DistrictMax, 1)
            If $LC_AI_REGIONS[$l_i_Idx] = $l_i_CurrentRegion And $LC_AI_LANGUAGES[$l_i_Idx] = $l_i_CurrentLanguage Then
                $l_i_Idx = Mod(($l_i_Idx - $l_i_DistrictMin) + 1, $l_i_ValidDistricts) + $l_i_DistrictMin
            EndIf
        Else
            Return True
        EndIf
    EndIf

    Map_InitMapIsLoaded()
    Ui_MoveMap($a_i_MapID, $LC_AI_REGIONS[$l_i_Idx], $LC_AI_LANGUAGES[$l_i_Idx], 0)
    Return Map_WaitMapIsLoaded()
EndFunc   ;==>AddOns_RndTravel
#EndRegion Travel

#Region Skills
; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetIsRecharged
; Description....: Returns whether a given skillslot is currently recharged (usable).
; Syntax.........: AddOns_GetIsRecharged ( $a_i_Skillslot [, $a_i_HeroNumber = 0 ] )
; Parameters.....: $a_i_Skillslot  - Int  : 1..8 skillslot index.
;                  $a_i_HeroNumber - Int  : 0=player, 1..N=hero bar index.
; Return values..: Success - Bool True/False from Skill_GetSkillbarInfo("IsRecharged").
;                  Failure - Bool False if underlying call fails.
; Remarks........: Thin wrapper over Skill_GetSkillbarInfo; no extra validation done here.
; Related........: AddOns_GetAdrenaline, AddOns_GetAdrenalineReq, AddOns_GetEnergyReq, Skill_GetSkillbarInfo
; ===============================================================================================================================
Func AddOns_GetIsRecharged($a_i_Skillslot = 0, $a_i_HeroNumber = 0)
	Return Skill_GetSkillbarInfo($a_i_Skillslot, "IsRecharged", $a_i_HeroNumber)
EndFunc   ;==>GetIsRecharged

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetAdrenaline
; Description....: Returns current adrenaline pips for a given skillslot.
; Syntax.........: AddOns_GetAdrenaline ( $a_i_Skillslot [, $a_i_HeroNumber = 0 ] )
; Parameters.....: $a_i_Skillslot  - Int  : 1..8 skillslot index.
;                  $a_i_HeroNumber - Int  : 0=player, 1..N=hero bar index.
; Return values..: Success - Int adrenaline value from Skill_GetSkillbarInfo("Adrenaline").
;                  Failure - 0 on failure.
; Remarks........: Adrenaline is tracked per skill; this reads the skillbar slot field.
; Related........: AddOns_GetAdrenalineReq, AddOns_GetEnergyReq, AddOns_GetIsRecharged, Skill_GetSkillbarInfo
; ===============================================================================================================================
Func AddOns_GetAdrenaline($a_i_Skillslot = 0, $a_i_HeroNumber = 0)
	Return Skill_GetSkillbarInfo($a_i_Skillslot, "Adrenaline", $a_i_HeroNumber)
EndFunc	;==>GetAdrenaline

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetEnergyReq
; Description....: Returns the energy cost of a skill, accounting for Quickening Zephyr.
; Syntax.........: AddOns_GetEnergyReq ( $a_i_SkillID )
; Parameters.....: $a_i_SkillID - Int : SkillID row index into $GC_AMX2_SKILL_DATA.
; Return values..: Success - Int energy cost (normal or QZ-adjusted).
;                  Failure - 0 if index is out of bounds.
; Remarks........: If the player has Quickening Zephyr, the QZ-adjusted column is used,
;                  otherwise the normal energy column is returned.
; Related........: AddOns_GetAdrenalineReq, AddOns_GetIsRecharged, AddOns_UseSkillEx, Agent_GetAgentEffectInfo
; ===============================================================================================================================
Func AddOns_GetEnergyReq($a_i_SkillID)
	If $a_i_SkillID < 0 Or $a_i_SkillID > $GC_I_SKILL_DATA_ROWS - 1 Then Return 0
	If Not Agent_GetAgentEffectInfo(-2, $GC_I_SKILL_ID_QUICKENING_ZEPHYR, "HasEffect") Then 
		Return $GC_AMX2_SKILL_DATA[$a_i_SkillID][$GC_I_SKILL_ENERGY_REQ]
	Else
		Return $GC_AMX2_SKILL_DATA[$a_i_SkillID][$GC_F_SKILL_ENERGY_REQ_QZ]
	EndIf
EndFunc   ;==>AddOns_GetEnergyReq

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetAdrenalineReq
; Description....: Returns the adrenaline requirement of a skill.
; Syntax.........: AddOns_GetAdrenalineReq ( $a_i_SkillID )
; Parameters.....: $a_i_SkillID - Int : SkillID row index into $GC_AMX2_SKILL_DATA.
; Return values..: Success - Int adrenaline cost.
;                  Failure - 0 if index is invalid.
; Remarks........: Simple table lookup; no state is considered.
; Related........: AddOns_GetAdrenaline, AddOns_GetEnergyReq, AddOns_GetIsRecharged, AddOns_UseSkillEx
; ===============================================================================================================================
Func AddOns_GetAdrenalineReq($a_i_SkillID)
	Return $GC_AMX2_SKILL_DATA[$a_i_SkillID][$GC_I_SKILL_ADRENALINE_REQ]
EndFunc   ;==>AddOns_GetAdrenalineReq

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_UseSkillEx
; Description....: Skill cast helper. Resolves/changes target, validates recharge/resources, issues the cast, waits for cast/aftercast.
; Syntax.........: AddOns_UseSkillEx ( $a_i_Skillslot [, $a_i_TargetID = -2  [, $a_i_Timeout = 3000 ]] )
; Parameters.....: $a_i_Skillslot - Int  : 1..8 skillslot index on the player bar.
;                  $a_i_TargetID  - Int  : -2=self, -1=current, else AgentID/Ptr convertible.
;                  $a_i_Timeout   - Int  : Max ms to wait while casting before giving up.
; Return values..: Success - Bool True (cast issued; waited through cast/aftercast).
;                  Failure - Bool False on soft conditions (dead, not recharged, insufficient energy/adrenaline), or when timeout hit.
;                  @error  - 1: target resolution failed (ID 0)
;                            2: player agent pointer missing
;                            3: player/skillbar memory read failed
;                            4: player skillbar not found
;                            5: skillslot read failed
; Remarks........: - Reads player/skillslot via cached structs. If the player is dead or the
;                    slot isn’t ready, returns False without setting @error.
;                  - Energy/adrenaline costs are looked up via AddOns_GetEnergyReq /
;                    AddOns_GetAdrenalineReq, so global modifiers (e.g., QZ) are honored.
;                  - Applies small, type-aware sleeps for activation and aftercast to reduce
;                    clipping (spells/signets use a shorter pre-sleep).
;                  - If $a_i_TargetID <> -2, the function will actively switch target.
; Related........: AddOns_GetAdrenalineReq, AddOns_GetEnergyReq, AddOns_GetIsCasting, Agent_ChangeTarget, Agent_ConvertID,
;                  Agent_GetAgentPtr, Agent_GetMyID, BitAND, DllCall, IsPtr, Skill_GetSkillTimer, Skill_UseSkill,
;                  World_GetWorldInfo, Sleep, TimerDiff, TimerInit
; ===============================================================================================================================
Func AddOns_UseSkillEx($a_i_Skillslot, $a_i_TargetID = -2, $a_i_Timeout = 10000)
    ; Determine target ID
    Local $l_i_TargetID
    If $a_i_TargetID = -2 Then
        $l_i_TargetID = Agent_GetMyID()
    Else
        $l_i_TargetID = Agent_ConvertID($a_i_TargetID)
    EndIf
    If $l_i_TargetID = 0 Then Return SetError(1, 0, False)
	
    ; Read player info
    Local $l_i_PlayerID = Agent_GetMyID()
    Local $l_p_Player = Agent_GetAgentPtr($l_i_PlayerID)
    If $l_p_Player = 0 Then Return SetError(2, 0, False)

    Local $l_av_CallPlayer = DllCall($g_h_Kernel32, "bool", "ReadProcessMemory", _
		"handle", $g_h_GWProcess, _
		"ptr", $l_p_Player, _
        "struct*", $g_d_PlayerStruct, _
		"ulong_ptr", $g_i_PlayerStructSize, _
		"ulong_ptr*", 0 _
	)
    If @error Or Not $l_av_CallPlayer[0] Then Return SetError(3, 0, False)

    Local $l_f_EnergyPercent = DllStructGetData($g_d_PlayerStruct, "energyPercent")
    Local $l_i_EnergyMax = DllStructGetData($g_d_PlayerStruct, "energyMax")
    Local $l_i_Effects = DllStructGetData($g_d_PlayerStruct, "effects")

	; Check if player is dead
    If BitAND($l_i_Effects, 0x10) Then Return False

    ; Read skillslot info
    Local $l_p_SkillbarArray = World_GetWorldInfo("SkillbarArray")
    Local $l_i_SkillbarArraySize = World_GetWorldInfo("SkillbarArraySize")
    If Not IsPtr($l_p_SkillbarArray) Or $a_i_Skillslot < 1 Or $a_i_Skillslot > 8 Then Return SetError(4, 0, False)

    Local $l_p_Skillbar
    For $i = 0 To $l_i_SkillbarArraySize - 1
        $l_p_Skillbar = $l_p_SkillbarArray + ($GC_I_STRIDE_SKILLBAR_ARRAY * $i)
        $l_i_AgentID = Memory_Read($l_p_Skillbar, "long")
        If $l_p_Skillbar <> 0 And $l_i_AgentID = $l_i_PlayerID Then ExitLoop
    Next
    If $l_p_Skillbar = 0 Or $l_i_AgentID <> $l_i_PlayerID Then Return SetError(5, 0, False)

    Local $l_p_Skillslot = $l_p_Skillbar + ($a_i_Skillslot - 1) * $GC_I_STRIDE_SKILLSLOTS

    Local $l_av_CallSkillslot = DllCall($g_h_Kernel32, "bool", "ReadProcessMemory", _
		"handle", $g_h_GWProcess, _
		"ptr", $l_p_Skillslot, _
        "struct*", $g_d_SkillslotStruct, _
		"ulong_ptr", $g_i_SkillslotStructSize, _
		"ulong_ptr*", 0 _
	)
    If @error Or Not $l_av_CallSkillslot[0] Then Return SetError(5,0,0)

    Local $l_i_Adrenaline = DllStructGetData($g_d_SkillslotStruct, "adrenaline")
    Local $l_i_Recharge = DllStructGetData($g_d_SkillslotStruct, "recharge")
    Local $l_i_SkillID = DllStructGetData($g_d_SkillslotStruct, "skillID")

    If $l_i_Recharge <> 0 And ($l_i_Recharge - Skill_GetSkillTimer()) <> 0 Then Return False

    ; Check for resources
    Local $l_i_EnergyReq = $GC_AMX2_SKILL_DATA[$l_i_SkillID][$GC_I_SKILL_ENERGY_REQ]
    Local $l_i_AdrenalineReq = $GC_AMX2_SKILL_DATA[$l_i_SkillID][$GC_I_SKILL_ADRENALINE_REQ]
    Local $l_f_Energy = $l_f_EnergyPercent * $l_i_EnergyMax

    If $l_i_EnergyReq <> 0 Then
		;- check for not enough energy
        If $l_f_Energy < AddOns_GetEnergyReq($l_i_SkillID) Then Return False
    ElseIf $l_i_AdrenalineReq <> 0 Then
		;- check for not enough adrenaline
        If $l_i_Adrenaline < AddOns_GetAdrenalineReq($l_i_SkillID) Then Return False
    EndIf

    ; Switch target if required
    If $a_i_TargetID <> -2 Then 
        Agent_ChangeTarget($l_i_TargetID)
    EndIf

    ; Use skill and wait for cast to finish
    Local $l_i_SkillType = $GC_AMX2_SKILL_DATA[$l_i_SkillID][$GC_I_SKILL_TYPE]
    Local $l_i_ActivationTime = $GC_AMX2_SKILL_DATA[$l_i_SkillID][$GC_F_SKILL_ACTIVATION_TIME] * 1000
           
    Skill_UseSkill($a_i_Skillslot, $l_i_TargetID)
    
    Local $l_h_Timeout = TimerInit()
    Do
        Sleep(50)
        Local $l_b_IsCasting = (Memory_Read($l_p_Skillbar + $GC_I_OFFSET_SKILLBAR_CASTING) <> 0)
    Until Not $l_b_IsCasting Or TimerDiff($l_h_Timeout) >= $a_i_Timeout

    Return True
EndFunc   ;==>AddOns_UseSkillEx
#EndRegion Skills

#Region Movement
; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_MoveTo
; Description....: Moves the player toward a target (X,Y) until within a small threshold or a map transition begins.
;                  Includes stuck detection (/stuck after N ticks), optional per-tick callback, and light randomization.
; Syntax.........: AddOns_MoveTo ( $a_f_X, $a_f_Y [, $a_fn_Callback = "" [, $a_i_RandomSeed = 0 ]] )
; Parameters.....: $a_f_X .......... Target X coordinate (float).
;                  $a_f_Y .......... Target Y coordinate (float).
;                  $a_fn_Callback .. Optional function name (string). If non-empty, called each loop tick via Call().
;                  $a_i_RandomSeed . Optional integer forwarded to Map_Move for path randomization.
; Return values..: Success - True
;                  Failure - False with @error set to:
;                            1 -> Player agent pointer not available (Agent_GetAgentPtr failed).
;                            2 -> Position/movement read failed (AddOns_GetXY_ / AddOns_GetMoveXY_ error).
;                  Failure - False without @error when:
;                            - Player is dead (AddOns_GetIsDead).
;                            - Stuck detection trips hard limit (>=20 consecutive stationary checks).
; Author.........: KleuTSchi
; Remarks........: - Uses a squared-distance threshold of 25^2 to consider the destination reached.
;                  - Performs one initial Map_Move(), then reissues it whenever movement vectors are zero.
;                  - Stuck logic: increments a counter each 250 ms tick with zero move vectors. On the 10th tick it sends
;                    "/stuck" (Chat_SendChat("stuck","/")); on the 20th tick it aborts with False.
;                  - If Map_MapIsLoaded() becomes true mid-travel (e.g., zone change), the function exits early with True
;                    so callers can synchronize to the new map.
;                  - The optional callback (if provided) runs every loop iteration; keep it lightweight and side-effect safe.
;                  - Loop cadence: Sleep(250) between checks; ping adjustments are not applied here.
; Related........: AddOns_ComputePseudoDistance, AddOns_GetIsDead, AddOns_GetMoveXY_, AddOns_GetXY_,
;                  Agent_GetAgentPtr, Chat_SendChat, Map_InitMapIsLoaded, Map_MapIsLoaded, Map_Move, Call, Sleep
; ===============================================================================================================================
Func AddOns_MoveTo($a_f_X, $a_f_Y, $a_fn_Callback = "", $a_i_RandomSeed = 0)
    Local $l_p_Player = Agent_GetAgentPtr()
    If $l_p_Player = 0 Then Return SetError(1, 0, False)

    Map_InitMapIsLoaded()

    Local Const $LC_I_DISTANCE_THRESHOLD = $a_i_RandomSeed * $a_i_RandomSeed + 25 * 25

    Local $l_b_InitialMove = True
    Local $l_i_Count_Stuck = 0

    Do
        If AddOns_GetIsDead($l_p_Player) Or $g_b_InvRunAborted Then Return False
        If Map_MapIsLoaded() Then ExitLoop

        $l_af_Pos = AddOns_GetXY_($l_p_Player)
        If @error Then Return SetError(2, 0, False)

        Local $l_f_X = $l_af_Pos[0]
        Local $l_f_Y = $l_af_Pos[1]

        Local $l_i_DistanceSq = AddOns_ComputePseudoDistance($a_f_X, $a_f_Y, $l_f_X, $l_f_Y)
        If $l_i_DistanceSq < $LC_I_DISTANCE_THRESHOLD Then ExitLoop

        If $l_b_InitialMove Then 
            $l_b_InitialMove = False
            Map_Move($a_f_X, $a_f_Y, $a_i_RandomSeed)
        EndIf

        If $a_fn_Callback <> "" Then Call($a_fn_Callback)

        Local $l_af_MoveXY = AddOns_GetMoveXY_($l_p_Player)
        If @error Then Return SetError(2, 0, False)
            
        Local $l_f_MoveX = $l_af_MoveXY[0]
        Local $l_f_MoveY = $l_af_MoveXY[1]

        If $l_f_MoveX = 0 And $l_f_MoveY = 0 Then
            $l_i_Count_Stuck += 1
            If $l_i_Count_Stuck = 10 Then
                Chat_SendChat("stuck", "/")
            ElseIf $l_i_Count_Stuck >= 20 Then
                Return False
            EndIf
            Map_Move($a_f_X, $a_f_Y, $a_i_RandomSeed)
        Else
            $l_i_Count_Stuck = 0
        EndIf

        Sleep(100)
    Until False

    Return True
EndFunc   ;==>AddOns_MoveTo

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_MoveTo_
; Description....: Moves the player toward a target (X,Y) using progress-based anti-stuck logic. Continues until the
;                  squared distance to the goal is below 25^2 or a map transition begins. Sends "/stuck" after repeated
;                  lack of progress and aborts on hard-stuck or death. Invokes an optional per-tick callback.
; Syntax.........: AddOns_MoveTo_ ( $a_f_X, $a_f_Y [, $a_fn_Callback = "" [, $a_i_RandomSeed = 0 ]] )
; Parameters.....: $a_f_X .......... Target X coordinate (float).
;                  $a_f_Y .......... Target Y coordinate (float).
;                  $a_fn_Callback .. Optional function name (string). If non-empty, executed each loop tick via Call().
;                  $a_i_RandomSeed . Optional integer forwarded to Map_Move for path randomization.
; Return values..: Success - True
;                  Failure - False with @error set to:
;                            1 -> Player agent pointer not available (Agent_GetAgentPtr failed).
;                            2 -> Position read failed (AddOns_GetXY_ error).
;                  Failure - False without @error when:
;                            - Player is dead (AddOns_GetIsDead).
;                            - Hard-stuck triggered (≥5 no-progress windows).
; Author.........: KleuTSchi
; Remarks........: - Progress is measured over rolling 1,000 ms windows; movement ≥ 50^2 (squared units) resets the
;                    stuck counter. On the 3rd consecutive no-progress window, "/stuck" is sent and Map_Move is reissued.
;                    On the 5th window, the function aborts with False.
;                  - The destination is considered reached when distance^2 < 25^2.
;                  - Map_InitMapIsLoaded is called upfront; if Map_MapIsLoaded() becomes true mid-travel (e.g., zoning),
;                    the function exits early with True so callers can handle the transition.
;                  - Map_Move($a_f_X, $a_f_Y, $a_i_RandomSeed) is issued every loop iteration to keep pathing active.
;                  - Loop cadence is Sleep(250) per tick; no ping-based delays are applied here.
;                  - The optional callback should be lightweight and side-effect safe; it runs once per loop tick.
; Related........: AddOns_ComputePseudoDistance, AddOns_GetIsDead, AddOns_GetXY_, Agent_GetAgentPtr, Chat_SendChat,
;                  Map_InitMapIsLoaded, Map_MapIsLoaded, Map_Move, Call, Sleep, TimerDiff, TimerInit
; ===============================================================================================================================
Func AddOns_MoveTo_($a_f_X, $a_f_Y, $a_fn_Callback = "", $a_i_RandomSeed = 0)
    Local $l_p_Player = Agent_GetAgentPtr()
    If $l_p_Player = 0 Then Return SetError(1, 0, False)

    Map_InitMapIsLoaded()

    Local Const $LC_I_DISTANCE_THRESHOLD = 25 * 25
    Local Const $LC_I_PROGRESS_SQ = 50 * 50
    Local Const $LC_I_PROGRESS_WINDOW_MS = 1000

    Local $l_f_LastX, $l_f_LastY

    Local $l_h_ProgressTimer = TimerInit()
    Local $l_i_Count_Stuck = 0
    Local $l_b_Seeded = False

    Do
        If AddOns_GetIsDead($l_p_Player) Then Return False
        If Map_MapIsLoaded() Then ExitLoop

        If $a_fn_Callback <> "" Then Call($a_fn_Callback)

        $l_af_Pos = AddOns_GetXY_($l_p_Player)
        If @error Then Return SetError(2, 0, False)

        Local $l_f_X = $l_af_Pos[0], $l_f_Y = $l_af_Pos[1]

        Local $l_i_DistanceSq = AddOns_ComputePseudoDistance($a_f_X, $a_f_Y, $l_f_X, $l_f_Y)
        If $l_i_DistanceSq < $LC_I_DISTANCE_THRESHOLD Then ExitLoop

        Local $l_i_StepSq = 0
        If $l_b_Seeded Then
            $l_i_StepSq = AddOns_ComputePseudoDistance($l_f_X, $l_f_Y, $l_f_LastX, $l_f_LastY)
        Else
            $l_b_Seeded = True
            $l_i_StepSq = $LC_I_PROGRESS_SQ
        EndIf

        If $l_i_StepSq >= $LC_I_PROGRESS_SQ Then
            $l_i_Count_Stuck = 0
            $l_h_ProgressTimer = TimerInit()
            $l_f_LastX = $l_f_X
            $l_f_LastY = $l_f_Y
        Else
            If TimerDiff($l_h_ProgressTimer) > $LC_I_PROGRESS_WINDOW_MS Then
                $l_i_Count_Stuck += 1
                $l_h_ProgressTimer = TimerInit()

                If $l_i_Count_Stuck = 3 Then
                    Chat_SendChat("stuck", "/")
                    Map_Move($a_f_X, $a_f_Y, $a_i_RandomSeed)
                ElseIf $l_i_Count_Stuck >= 5 Then
                    Return False
                EndIf
            EndIf
        EndIf

        Map_Move($a_f_X, $a_f_Y, $a_i_RandomSeed)

        Sleep(250)
    Until False

    Return True
EndFunc   ;==>AddOns_MoveTo_
#EndRegion Movement

#Region Distance Calculation & Coordinates
; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetMoveX
; Description....: Returns the X movement vector of an agent.
; Syntax.........: AddOns_GetMoveX ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID - Int : -2=self, -1=current target, else AgentID/ptr convertible.
; Return values..: Success - Float X component.
;                  Failure - 0 on failure.
; Remarks........: Lightweight wrapper around Agent_GetAgentInfo("MoveX").
; Related........: AddOns_GetMoveXY, AddOns_GetMoveXY_, AddOns_GetMoveY, Agent_GetAgentInfo
; ===============================================================================================================================
Func AddOns_GetMoveX($a_i_AgentID = -2)
	Return Agent_GetAgentInfo($a_i_AgentID, "MoveX")
EndFunc	   ;==>AddOns_GetMoveX

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetMoveY
; Description....: Returns the Y movement vector of an agent.
; Syntax.........: AddOns_GetMoveY ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID - Int : -2=self, -1=current target, else AgentID/ptr convertible.
; Return values..: Success - Float Y component.
;                  Failure - 0 on failure.
; Remarks........: Lightweight wrapper around Agent_GetAgentInfo("MoveY").
; Related........: AddOns_GetMoveX, AddOns_GetMoveXY, AddOns_GetMoveXY_, Agent_GetAgentInfo
; ===============================================================================================================================
Func AddOns_GetMoveY($a_i_AgentID = -2)
	Return Agent_GetAgentInfo($a_i_AgentID, "MoveY")
EndFunc	   ;==>AddOns_GetMoveY

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetMoveXY
; Description....: Returns [X,Y] movement vector of an agent via direct memory reads.
; Syntax.........: AddOns_GetMoveXY ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID - Int : -2=self, -1=current target, else AgentID/ptr convertible.
; Return values..: Success - 1x2 array [moveX, moveY].
;                  Failure - Sets @error:
;                            1=null agent ptr.
; Remarks........: Reads offsets $GC_I_OFFSET_AGENT_POS_X/$GC_I_OFFSET_AGENT_POS_Y from the agent; prefer AddOns_GetMoveXY_ for fewer kernel calls in tight loops.
; Related........: AddOns_GetMoveXY_, AddOns_GetMoveX, AddOns_GetMoveY, Agent_GetAgentPtr, Memory_Read
; ===============================================================================================================================
Func AddOns_GetMoveXY($a_i_AgentID = -2)
	Local $l_af_Vectors[2] = [0, 0]
	Local $l_p_Agent = Agent_GetAgentPtr($a_i_AgentID)
    If $l_p_Agent = 0 Then Return SetError(1, 0, $l_af_Vectors)
        
	$l_af_Vectors[0] = Memory_Read($l_p_Agent + $GC_I_OFFSET_AGENT_POS_X, "float")
	$l_af_Vectors[1] = Memory_Read($l_p_Agent + $GC_I_OFFSET_AGENT_POS_Y, "float")
	Return $l_af_Vectors
EndFunc	   ;==>AddOns_GetMoveXY

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetMoveXY_
; Description....: Returns [X,Y] movement vector using a cached ReadProcessMemory struct.
; Syntax.........: AddOns_GetMoveXY_ ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID - Int : -2=self, -1=current target, else AgentID/ptr convertible.
; Return values..: Success - 1x2 array [moveX, moveY].
;                  Failure - Sets @error:
;                            1=null agent ptr, 2=ReadProcessMemory failed.
; Remarks........: Faster than AddOns_GetMoveXY in hot paths; reuses $g_d_MoveXYStruct.
; Related........: AddOns_GetMoveXY, AddOns_GetXY_, Agent_GetAgentPtr, DllCall, DllStructGetData
; ===============================================================================================================================
Func AddOns_GetMoveXY_($a_i_AgentID = -2)
	Local $l_af_Vectors[2] = [0, 0]
	Local $l_p_Agent = Agent_GetAgentPtr($a_i_AgentID)
    If $l_p_Agent = 0 Then Return SetError(1, 0, $l_af_Vectors)

    Local $l_av_Call = DllCall($g_h_Kernel32, "bool", "ReadProcessMemory", _
        "handle", $g_h_GWProcess, _
        "ptr", $l_p_Agent, _
        "struct*", $g_d_MoveXYStruct, _
        "ulong_ptr", $g_i_MoveXYStructSize, _
        "ulong_ptr*", 0 _
    )
    If @error Or Not $l_av_Call[0] Then Return SetError(2,0,0)

    $l_af_Vectors[0] = DllStructGetData($g_d_MoveXYStruct, "moveX")
    $l_af_Vectors[1] = DllStructGetData($g_d_MoveXYStruct, "moveY")
	Return $l_af_Vectors
EndFunc	   ;==>AddOns_GetMoveXY_

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetX
; Description....: Returns the X coordinate of an agent.
; Syntax.........: AddOns_GetX ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID - Int : -2=self, -1=current target, else AgentID/ptr convertible.
; Return values..: Success - Float X coordinate.
;                  Failure - 0 on failure.
; Remarks........: Wrapper over Agent_GetAgentInfo("X").
; Related........: AddOns_GetXY, AddOns_GetXY_, AddOns_GetY, Agent_GetAgentInfo
; ===============================================================================================================================
Func AddOns_GetX($a_i_AgentID = -2)
	Return Agent_GetAgentInfo($a_i_AgentID, "X")
EndFunc	   ;==>AddOns_GetX

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetY
; Description....: Returns the Y coordinate of an agent.
; Syntax.........: AddOns_GetY ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID - Int : -2=self, -1=current target, else AgentID/ptr convertible.
; Return values..: Success - Float Y coordinate.
;                  Failure - 0 on failure.
; Remarks........: Wrapper over Agent_GetAgentInfo("Y").
; Related........: AddOns_GetX, AddOns_GetXY, AddOns_GetXY_, Agent_GetAgentInfo
; ===============================================================================================================================
Func AddOns_GetY($a_i_AgentID = -2)
	Return Agent_GetAgentInfo($a_i_AgentID, "Y")
EndFunc	   ;==>AddOns_GetY

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetXY
; Description....: Returns [X,Y] coordinates of an agent via direct memory reads.
; Syntax.........: AddOns_GetXY ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID - Int : -2=self, -1=current target, else AgentID/ptr convertible.
; Return values..: Success - 1x2 array [X, Y].
;                  Failure - Sets @error:
;                            1=null agent ptr.
; Remarks........: Reads offsets $GC_I_OFFSET_AGENT_POS_X/$GC_I_OFFSET_AGENT_POS_Y from the agent; prefer AddOns_GetXY_ for fewer kernel calls in tight loops.
; Related........: AddOns_GetXY_, AddOns_GetX, AddOns_GetY, Agent_GetAgentPtr, Memory_Read
; ===============================================================================================================================
Func AddOns_GetXY($a_i_AgentID = -2)
	Local $l_af_Coordinates[2] = [0, 0]
	Local $l_p_Agent = Agent_GetAgentPtr($a_i_AgentID)
    If $l_p_Agent = 0 Then Return SetError(1, 0, $l_af_Coordinates)

	$l_af_Coordinates[0] = Memory_Read($l_p_Agent + $GC_I_OFFSET_AGENT_POS_X, "float")
	$l_af_Coordinates[1] = Memory_Read($l_p_Agent + $GC_I_OFFSET_AGENT_POS_Y, "float")
	Return $l_af_Coordinates
EndFunc	   ;==>AddOns_GetXY

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetXY_
; Description....: Returns [X,Y] coordinates using a cached ReadProcessMemory struct.
; Syntax.........: AddOns_GetXY_ ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID - Int : -2=self, -1=current target, else AgentID/ptr convertible.
; Return values..: Success - 1x2 array [X, Y].
;                  Failure - Sets @error:
;                            1=null agent ptr, 2=ReadProcessMemory failed.
; Remarks........: Faster than AddOns_GetXY in hot paths; reuses $g_d_PosXYStruct.
; Related........: AddOns_GetXY, AddOns_GetDistance, AddOns_GetDistanceToXY, Agent_GetAgentPtr, DllCall, DllStructGetData
; ===============================================================================================================================
Func AddOns_GetXY_($a_i_AgentID = -2)
	Local $l_af_Coordinates[2] = [0, 0]
	Local $l_p_Agent = Agent_GetAgentPtr($a_i_AgentID)
    If $l_p_Agent = 0 Then Return SetError(1, 0, $l_af_Coordinates)

    Local $l_av_Call = DllCall($g_h_Kernel32, "bool", "ReadProcessMemory", _
        "handle", $g_h_GWProcess, _
        "ptr", $l_p_Agent, _
        "struct*", $g_d_PosXYStruct, _
        "ulong_ptr", $g_i_PosXYStructSize, _
        "ulong_ptr*", 0 _
    )
    If @error Or Not $l_av_Call[0] Then Return SetError(2, 0, 0)

    $l_af_Coordinates[0] = DllStructGetData($g_d_PosXYStruct, "posX")
    $l_af_Coordinates[1] = DllStructGetData($g_d_PosXYStruct, "posY")
	Return $l_af_Coordinates
EndFunc	   ;==>AddOns_GetXY_

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_ComputeDistance
; Description....: Euclidean distance between two (x,y) points.
; Syntax.........: AddOns_ComputeDistance ( $a_f_X1, $a_f_Y1, $a_f_X2, $a_f_Y2 )
; Parameters.....: $a_f_X1/$a_f_Y1 - Float : First point.
;                  $a_f_X2/$a_f_Y2 - Float : Second point.
; Return values..: Success - Float distance.
; Remarks........: Pure math; prefer AddOns_ComputePseudoDistance for cheaper comparisons.
; Related........: AddOns_ComputePseudoDistance, AddOns_GetDistance, AddOns_GetDistanceToXY, Sqrt
; ===============================================================================================================================
Func AddOns_ComputeDistance($a_f_X1, $a_f_Y1, $a_f_X2, $a_f_Y2)
    Local $l_f_DeltaX = $a_f_X1 - $a_f_X2
    Local $l_f_DeltaY = $a_f_Y1 - $a_f_Y2
    Return Sqrt($l_f_DeltaX * $l_f_DeltaX + $l_f_DeltaY * $l_f_DeltaY)
EndFunc   ;==>AddOns_ComputeDistance

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetDistance
; Description....: Distance between two agents (uses AddOns_GetXY_ + Euclidean distance).
; Syntax.........: AddOns_GetDistance ( [$a_i_AgentID1 = -1 [, $a_i_AgentID2 = -2]] )
; Parameters.....: $a_i_AgentID1 - Int : -1=current target, otherwise AgentID/ptr convertible.
;                  $a_i_AgentID2 - Int : -2=self, otherwise AgentID/ptr convertible.
; Return values..: Success - Float distance.
;                  Failure - -1 if either coordinate query fails.
;                            Sets @error:
;                            1=query for agent 1 failed, 2=query for agent 2 failed.
; Remarks........: Uses the struct-based coordinate reader for performance.
; Related........: AddOns_GetDistanceToXY, AddOns_GetXY_, AddOns_ComputeDistance
; ===============================================================================================================================
Func AddOns_GetDistance($a_i_AgentID1 = -1, $a_i_AgentID2 = -2)
    Local $l_af_Coordinates_AgentID1 = AddOns_GetXY_($a_i_AgentID1)
    If @error Then Return SetError(1, 0, -1)

    Local $l_af_Coordinates_AgentID2 = AddOns_GetXY_($a_i_AgentID2)
    If @error Then Return SetError(2, 0, -1)

	Return AddOns_ComputeDistance($l_af_Coordinates_AgentID1[0], $l_af_Coordinates_AgentID1[1], $l_af_Coordinates_AgentID2[0], $l_af_Coordinates_AgentID2[1])
EndFunc   ;==>AddOns_GetDistance

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetDistanceToXY
; Description....: Distance from an agent to a map coordinate.
; Syntax.........: AddOns_GetDistanceToXY ( $a_f_X, $a_f_Y [, $a_i_AgentID = -2] )
; Parameters.....: $a_f_X/$a_f_Y - Float : Target coordinate.
;                  $a_i_AgentID  - Int   : -2=self, else AgentID/ptr convertible.
; Return values..: Success - Float distance.
;                  Failure - -1 if agent coordinate query fails.
;                            Sets @error:
;                            1=query for agent 1 failed.
; Remarks........: Struct-based coordinate read; pairs with AddOns_GetDistance.
; Related........: AddOns_GetDistance, AddOns_GetXY_, AddOns_ComputeDistance
; ===============================================================================================================================
Func AddOns_GetDistanceToXY($a_f_X, $a_f_Y, $a_i_AgentID = -2)
    Local $l_af_Coordinates_AgentID = AddOns_GetXY_($a_i_AgentID)
    If @error Then Return SetError(1, 0, -1)

	Return AddOns_ComputeDistance($a_f_X, $a_f_Y, $l_af_Coordinates_AgentID[0], $l_af_Coordinates_AgentID[1])
EndFunc   ;==>AddOns_GetDistanceToXY

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_ComputePseudoDistance
; Description....: Squared Euclidean distance (no sqrt) between two (x,y) points.
; Syntax.........: AddOns_ComputePseudoDistance ( $a_f_X1, $a_f_Y1, $a_f_X2, $a_f_Y2 )
; Parameters.....: $a_f_X1/$a_f_Y1 - Float : First point.
;                  $a_f_X2/$a_f_Y2 - Float : Second point.
; Return values..: Success - Float distance squared.
; Remarks........: Use for cheaper comparisons or threshold checks.
; Related........: AddOns_ComputeDistance, AddOns_GetPseudoDistance, AddOns_GetPseudoDistanceToXY
; ===============================================================================================================================
Func AddOns_ComputePseudoDistance($a_f_X1, $a_f_Y1, $a_f_X2, $a_f_Y2)
    Local $l_f_DeltaX = $a_f_X1 - $a_f_X2
    Local $l_f_DeltaY = $a_f_Y1 - $a_f_Y2
    Return $l_f_DeltaX * $l_f_DeltaX + $l_f_DeltaY * $l_f_DeltaY
EndFunc   ;==>AddOns_ComputePseudoDistance

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetPseudoDistance
; Description....: Squared distance between two agents (struct-based XY read).
; Syntax.........: AddOns_GetPseudoDistance ( [$a_i_AgentID1 = -1 [, $a_i_AgentID2 = -2]] )
; Parameters.....: $a_i_AgentID1 - Int : -1=current target, otherwise AgentID/ptr convertible.
;                  $a_i_AgentID2 - Int : -2=self, otherwise AgentID/ptr convertible.
; Return values..: Success - Float distance squared.
;                  Failure - -1 if either coordinate query fails.
;                  Sets @error:
;                  1=query for agent 1 failed, 2=query for agent 2 failed.
; Remarks........: Avoids sqrt for faster gating (range checks, ordering).
; Related........: AddOns_GetPseudoDistanceToXY, AddOns_GetXY_, AddOns_ComputePseudoDistance
; ===============================================================================================================================
Func AddOns_GetPseudoDistance($a_i_AgentID1 = -1, $a_i_AgentID2 = -2)
	Local $l_af_Coordinates_AgentID1 = AddOns_GetXY_($a_i_AgentID1)
    If @error Then Return SetError(1, 0, -1)

    Local $l_af_Coordinates_AgentID2 = AddOns_GetXY_($a_i_AgentID2)
    If @error Then Return SetError(2, 0, -1)

	Return AddOns_ComputePseudoDistance($l_af_Coordinates_AgentID1[0], $l_af_Coordinates_AgentID1[1], $l_af_Coordinates_AgentID2[0], $l_af_Coordinates_AgentID2[1])
EndFunc   ;==>AddOns_GetDistance

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetPseudoDistanceToXY
; Description....: Squared distance from an agent to a map coordinate.
; Syntax.........: AddOns_GetPseudoDistanceToXY ( $a_f_X, $a_f_Y [, $a_i_AgentID = -2] )
; Parameters.....: $a_f_X/$a_f_Y - Float : Target coordinate.
;                  $a_i_AgentID  - Int   : -2=self, else AgentID/ptr convertible.
; Return values..: Success - Float distance squared.
;                  Failure - -1 if agent coordinate query fails.
;                  Sets @error:
;                  1=query for agent 1 failed.
; Remarks........: Favor this for thresholding and nearest-point scans.
; Related........: AddOns_GetPseudoDistance, AddOns_GetXY_, AddOns_ComputePseudoDistance
; ===============================================================================================================================
Func AddOns_GetPseudoDistanceToXY($a_f_X, $a_f_Y, $a_i_AgentID = -2)
	Local $l_af_Coordinates = AddOns_GetXY_($a_i_AgentID)
    If @error Then Return SetError(1, 0, -1)

	Return AddOns_ComputePseudoDistance($a_f_X, $a_f_Y, $l_af_Coordinates[0], $l_af_Coordinates[1])
EndFunc   ;==>AddOns_GetDistanceToXY
#EndRegion Distance Calculation & Coordinates

#Region Agents
; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_ConvertPlayerNumber
; Description....: Converts a PlayerNumber to a live AgentID.
; Syntax.........: AddOns_ConvertPlayerNumber ( $a_i_PlayerNumber )
; Parameters.....: $a_i_PlayerNumber - PlayerNumber/model ID to resolve.
; Return values..: Success - AgentID (dword)
;                  Failure - 0 (not found)
; Remarks........: Walks World->PlayerArray with stride 0x4C and compares PlayerNumber @+$GC_I_OFFSET_PLAYER_PLAYERNUMBER;
;                  returns the AgentID stored at base of that entry.
; Related........: AddOns_GetIsDead, AddOns_GetIsEnchanted, AddOns_GetHasWeaponSpell, Agent_GetAgentPtr, World_GetWorldInfo, Memory_Read
; ===============================================================================================================================
Func AddOns_ConvertPlayerNumber($a_i_PlayerNumber, $a_s_Info = "")
    Local $l_p_PlayerArray = World_GetWorldInfo("PlayerArray")
    Local $l_i_PlayerArraySize = World_GetWorldInfo("PlayerArraySize")

    For $i = 1 To $l_i_PlayerArraySize - 1
        Local $l_p_Agent = $l_p_PlayerArray + ($i * $GC_I_STRIDE_WORLD_PLAYER_ARRAY)
        If Memory_Read($l_p_Agent + $GC_I_OFFSET_PLAYER_PLAYERNUMBER, "dword") = $a_i_PlayerNumber Then 
            Switch $a_s_Info
                Case "AgentID"
                    Return Memory_Read($l_p_Agent, "dword")
                Case "AppearanceBitmap"
                    Return Memory_Read($l_p_Agent + $GC_I_OFFSET_PLAYER_APPEARANCE_BITMAP, "dword")
                Case "Flags"
                    Return Memory_Read($l_p_Agent + $GC_I_OFFSET_PLAYER_FLAGS, "dword")
                Case "Primary"
                    Return Memory_Read($l_p_Agent + $GC_I_OFFSET_PLAYER_PRIMARY, "dword")
                Case "Secondary"
                    Return Memory_Read($l_p_Agent + $GC_I_OFFSET_PLAYER_SECONDARY, "dword")
                Case "Name"
                    Local $l_p_Name = Memory_Read($l_p_Agent + $GC_I_OFFSET_PLAYER_NAME, "ptr")
                    Return Memory_Read($l_p_Name, "wchar[20]")
                Case "PartyLeaderPlayerNumber"
                    Return Memory_Read($l_p_Agent + $GC_I_OFFSET_PLAYER_PARTY_LEADER_PLAYERNUMBER, "dword")
                Case "ActiveTitle"
                    Return Memory_Read($l_p_Agent + $GC_I_OFFSET_PLAYER_ACTIVE_TITLE, "dword")
                Case "ActiveChallenge"
                    Return Memory_Read($l_p_Agent + $GC_I_OFFSET_PLAYER_ACTIVE_CHALLENGE, "dword")
                Case "PartySize"
                    Return Memory_Read($l_p_Agent + $GC_I_OFFSET_PLAYER_PARTY_SIZE, "dword")
                Case Else
                    Return 0
            EndSwitch
        EndIf
    Next

    Return 0
EndFunc

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetIsDead
; Description....: Returns whether an agent is dead.
; Syntax.........: AddOns_GetIsDead ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID - AgentID to inspect.
; Return values..: Success - True/False
;                  Failure - True : @error set (1=invalid agent ptr).
; Remarks........: Reads effects dword at +$GC_I_OFFSET_AGENT_EFFECTS and tests bit 0x10.
; Related........: AddOns_GetIsEnchanted, AddOns_GetHasWeaponSpell, Agent_GetAgentPtr, Memory_Read
; ===============================================================================================================================
Func AddOns_GetIsDead($a_i_AgentID = -2)
    Local $l_p_Agent = Agent_GetAgentPtr($a_i_AgentID)
    If $l_p_Agent = 0 Then Return SetError(1, 0, True)
	Return BitAND(Memory_Read($l_p_Agent + $GC_I_OFFSET_AGENT_EFFECTS, "dword"), 0x10) <> 0
EndFunc   ;==>AddOns_GetIsDead

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetIsEnchanted
; Description....: Returns whether an agent is enchanted.
; Syntax.........: AddOns_GetIsEnchanted ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID - AgentID to inspect.
; Return values..: Success - True/False
;                  Failure - False : @error set (1=invalid agent ptr).
; Remarks........: Reads effects dword at +$GC_I_OFFSET_AGENT_EFFECTS and tests bit 0x80.
; Related........: AddOns_GetHasEffect, AddOns_GetHasWeaponSpell, Agent_GetAgentPtr, Memory_Read
; ===============================================================================================================================
Func AddOns_GetIsEnchanted($a_i_AgentID = -2)
    Local $l_p_Agent = Agent_GetAgentPtr($a_i_AgentID)
    If $l_p_Agent = 0 Then Return SetError(1, 0, False)
	Return BitAND(Memory_Read($l_p_Agent + $GC_I_OFFSET_AGENT_EFFECTS, "dword"), 0x80) <> 0
EndFunc   ;==>AddOns_GetIsEnchanted

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetHasWeaponSpell
; Description....: Checks whether an agent has a Weapon Spell effect.
; Syntax.........: AddOns_GetHasWeaponSpell ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID - AgentID to inspect.
; Return values..: Success - True/False
;                  Failure - False : @error set (1=invalid agent ptr).
; Remarks........: Reads effects dword at +$GC_I_OFFSET_AGENT_EFFECTS; tests bit 0x8000.
; Related........: AddOns_GetIsEnchanted, AddOns_GetHasEffect, Agent_GetAgentPtr, Memory_Read
; ===============================================================================================================================
Func AddOns_GetHasWeaponSpell($a_i_AgentID = -2)
    Local $l_p_Agent = Agent_GetAgentPtr($a_i_AgentID)
    If $l_p_Agent = 0 Then Return SetError(1, 0, False)
	Return BitAND(Memory_Read($l_p_Agent + $GC_I_OFFSET_AGENT_EFFECTS, "dword"), 0x8000) <> 0
EndFunc   ;==>AddOns_GetIsEnchanted

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetIsAttacking
; Description....: Returns whether an agent is in an attacking model state.
; Syntax.........: AddOns_GetIsAttacking ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID - AgentID to inspect.
; Return values..: Success - True/False
;                  Failure - False : @error set (1=invalid agent ptr).
; Remarks........: Reads ModelState dword at +$GC_I_OFFSET_AGENT_MODEL_STATE.
; Related........: AddOns_GetIsCasting_, AddOns_GetIsMoving_, Agent_GetAgentPtr, Memory_Read
; ===============================================================================================================================
Func AddOns_GetIsAttacking($a_i_AgentID = -2)
    Local $l_p_Agent = Agent_GetAgentPtr($a_i_AgentID)
    If $l_p_Agent = 0 Then Return SetError(1, 0, False)
    Local $l_i_ModelState = Memory_Read($l_p_Agent + $GC_I_OFFSET_AGENT_MODEL_STATE, "dword")
    
    Local $l_b_IsAttacking = ($l_i_ModelState = 0x60 Or $l_i_ModelState = 0x460 _
        Or $l_i_ModelState = 0x40 Or $l_i_ModelState = 0x440)
	Return $l_b_IsAttacking
EndFunc   ;==>AddOns_GetIsAttacking

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetIsCasting
; Description....: Returns whether an agent is casting, based on the cast state only.
; Syntax.........: AddOns_GetIsCasting ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID - AgentID to inspect.
; Return values..: Success - True/False
;                  Failure - False : @error set (1=invalid agent ptr, 2=ReadProcessMemory failed).
; Remarks........: Reads a cached struct and tests the "cast" field != 0.
; Related........: AddOns_GetIsCasting_, AddOns_GetIsAttacking, Agent_GetAgentPtr, DllCall
; ===============================================================================================================================
Func AddOns_GetIsCasting($a_i_AgentID = -2)
    Local $l_p_Agent = Agent_GetAgentPtr($a_i_AgentID)
    If $l_p_Agent = 0 Then Return SetError(1, 0, False)

    Local $l_av_Call = DllCall($g_h_Kernel32, "bool", "ReadProcessMemory", _
		"handle", $g_h_GWProcess, _
		"ptr", $l_p_Agent, _
        "struct*", $g_d_CastStateStruct, _
		"ulong_ptr", $g_i_CastStateStructSize, _
		"ulong_ptr*", 0 _
	)
    If @error Or Not $l_av_Call[0] Then Return SetError(2, 0, False)

    Local $l_i_Cast = DllStructGetData($g_d_CastStateStruct, "cast")

    Local $l_b_IsCasting = ($l_i_Cast <> 0)
    Return $l_b_IsCasting
EndFunc   ;==>AddOns_GetIsCasting

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetIsCasting_
; Description....: Returns whether an agent is casting, considering both cast and model states.
; Syntax.........: AddOns_GetIsCasting_ ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID - AgentID to inspect.
; Return values..: Success - True/False
;                  Failure - False : @error set (1=invalid agent ptr, 2=ReadProcessMemory failed).
; Remarks........: True if Cast != 0 OR ModelState is 0x41 or 0x245 Or 0x40 or 0x440.
; Related........: AddOns_GetIsCasting, AddOns_GetIsAttacking, Agent_GetAgentPtr, DllCall
; ===============================================================================================================================
Func AddOns_GetIsCasting_($a_i_AgentID = -2)
    Local $l_p_Agent = Agent_GetAgentPtr($a_i_AgentID)
    If $l_p_Agent = 0 Then Return SetError(1, 0, False)

    Local $l_av_Call = DllCall($g_h_Kernel32, "bool", "ReadProcessMemory", _
		"handle", $g_h_GWProcess, _
		"ptr", $l_p_Agent, _
        "struct*", $g_d_CastStateStruct, _
		"ulong_ptr", $g_i_CastStateStructSize, _
		"ulong_ptr*", 0 _
	)
    If @error Or Not $l_av_Call[0] Then Return SetError(2, 0, False)

    Local $l_i_ModelState = DllStructGetData($g_d_CastStateStruct, "modelState")
    Local $l_i_Cast = DllStructGetData($g_d_CastStateStruct, "cast")

    Local $l_b_IsCasting = (($l_i_Cast <> 0) _
        And ($l_i_ModelState = 0x41 Or $l_i_ModelState = 0x245 _ ; Non-Attack Skills
        Or $l_i_ModelState = 0x40 Or $l_i_ModelState = 0x440)) ; Attack Skills
    Return $l_b_IsCasting
EndFunc   ;==>AddOns_GetIsCasting_

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetSkillbarCasting
; Description....: Returns whether an agent is casting based on his skillbar state.
; Syntax.........: AddOns_GetSkillbarCasting ( [$a_v_Skillbar = 0] )
; Parameters.....: $a_v_Skillbar - SkillbarPtr or HeroNumber (0 = Player).
; Return values..: Success - True/False
;                  Failure - False : @error set (1=invalid skillbar ptr).
; Remarks........: True if Casting value for respective skillbar != 0.
; Related........: AddOns_GetSkillbarPtr, Memory_Read
; ===============================================================================================================================
Func AddOns_GetSkillbarCasting($a_v_Skillbar = 0)
    Local $l_p_Skillbar = $a_v_Skillbar
    If Not IsPtr($a_v_Skillbar) Then $l_p_Skillbar = AddOns_GetSkillbarPtr($a_v_Skillbar)
    If $l_p_Skillbar = 0 Then Return SetError(1, 0, 0)

    Local $l_b_IsCasting = (Memory_Read($l_p_Skillbar + $GC_I_OFFSET_SKILLBAR_CASTING) <> 0)
    Return $l_b_IsCasting
EndFunc   ;==>AddOns_GetSkillbarCasting

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetIsMoving
; Description....: Returns whether an agent is moving (vector check only).
; Syntax.........: AddOns_GetIsMoving ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID - AgentID to inspect.
; Return values..: Success - True/False
;                  Failure - False : @error set (1=invalid agent ptr, 2=ReadProcessMemory failed).
; Remarks........: Reads moveX/moveY via a cached MoveState struct.
; Related........: AddOns_GetIsMoving_, AddOns_GetIsAttacking, Agent_GetAgentPtr, DllCall
; ===============================================================================================================================
Func AddOns_GetIsMoving($a_i_AgentID = -2)
    Local $l_p_Agent = Agent_GetAgentPtr($a_i_AgentID)
    If $l_p_Agent = 0 Then Return SetError(1, 0, False)

    Local $l_av_Call = DllCall($g_h_Kernel32, "bool", "ReadProcessMemory", _
		"handle", $g_h_GWProcess, _
		"ptr", $l_p_Agent, _
        "struct*", $g_d_MoveStateStruct, _
		"ulong_ptr", $g_i_MoveStateStructSize, _
		"ulong_ptr*", 0 _
	)
    If @error Or Not $l_av_Call[0] Then Return SetError(2, 0, False)

    Local $l_f_MoveX = DllStructGetData($g_d_MoveStateStruct, "moveX")
    Local $l_f_MoveY = DllStructGetData($g_d_MoveStateStruct, "moveY")

    Local $l_b_IsMoving = ($l_f_MoveX <> 0 Or $l_f_MoveY <> 0)
    Return $l_b_IsMoving
EndFunc   ;==>AddOns_GetIsMoving

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetIsMoving_
; Description....: Returns whether an agent is moving (vector or specific model states).
; Syntax.........: AddOns_GetIsMoving_ ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID - AgentID to inspect.
; Return values..: Success - True/False
;                  Failure - False : @error set (1=invalid agent ptr, 2=ReadProcessMemory failed).
; Remarks........: Superset of AddOns_GetIsMoving; also checks movement-related ModelStates.
; Related........: AddOns_GetIsMoving, AddOns_GetIsAttacking, Agent_GetAgentPtr, DllCall
; ===============================================================================================================================
Func AddOns_GetIsMoving_($a_i_AgentID = -2)
    Local $l_p_Agent = Agent_GetAgentPtr($a_i_AgentID)
    If $l_p_Agent = 0 Then Return SetError(1, 0, False)

    Local $l_av_Call = DllCall($g_h_Kernel32, "bool", "ReadProcessMemory", _
		"handle", $g_h_GWProcess, _
		"ptr", $l_p_Agent, _
        "struct*", $g_d_MoveStateStruct, _
		"ulong_ptr", $g_i_MoveStateStructSize, _
		"ulong_ptr*", 0 _
	)
    If @error Or Not $l_av_Call[0] Then Return SetError(2, 0, False)

    Local $l_f_MoveX = DllStructGetData($g_d_MoveStateStruct, "moveX")
    Local $l_f_MoveY = DllStructGetData($g_d_MoveStateStruct, "moveY")
    Local $l_i_ModelState = DllStructGetData($g_d_MoveStateStruct, "modelState")

    Local $l_b_IsMoving = ($l_f_MoveX <> 0 Or $l_f_MoveY <> 0 _
        Or $l_i_ModelState = 0xC Or $l_i_ModelState = 0x4C Or $l_i_ModelState = 0xCC)
    Return $l_b_IsMoving
EndFunc   ;==>AddOns_GetIsMoving_

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetWeaponType
; Description....: Returns an agent’s weapon type code.
; Syntax.........: AddOns_GetWeaponType ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID - AgentID to inspect.
; Return values..: Success - WeaponType (short)
;                  Failure - 0 with @error set (1=invalid agent ptr).
; Remarks........: Reads short at offset +$GC_I_OFFSET_AGENT_WEAPON_TYPE from the Agent struct. (<8 martial, >=8 caster)
; Related........: AddOns_GetMartialWeapon, AddOns_GetCasterWeapon, Agent_GetAgentPtr, Memory_Read
; ===============================================================================================================================
Func AddOns_GetWeaponType($a_i_AgentID = -2)
    Local $l_p_Agent = Agent_GetAgentPtr($a_i_AgentID)
    If $l_p_Agent = 0 Then Return SetError(1, 0, 0)    
	Return Memory_Read($l_p_Agent + $GC_I_OFFSET_AGENT_WEAPON_TYPE, "short")
EndFunc   ;==>AddOns_GetWeaponType

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetMartialWeapon
; Description....: Checks whether an agent wields a martial weapon.
; Syntax.........: AddOns_GetMartialWeapon ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID - AgentID to inspect (defaults to the player).
; Return values..: Success - True  : WeaponType < 8
;                  Failure - False : WeaponType >= 8 or read failed (@error from AddOns_GetWeaponType).
; Remarks........: Wrapper over AddOns_GetWeaponType; @error bubbles from that helper.
; Related........: AddOns_GetCasterWeapon, AddOns_GetWeaponType, Agent_GetAgentPtr, Memory_Read
; ===============================================================================================================================
Func AddOns_GetMartialWeapon($a_i_AgentID = -2)
	Return AddOns_GetWeaponType($a_i_AgentID) < 8
EndFunc   ;==>GetWieldsMartialWeapon

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetCasterWeapon
; Description....: Checks whether an agent wields a caster weapon.
; Syntax.........: AddOns_GetCasterWeapon ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID - AgentID to inspect (defaults to the player).
; Return values..: Success - True  : WeaponType >= 8
;                  Failure - False : WeaponType < 8 or read failed (@error set by AddOns_GetWeaponType).
; Remarks........: Wrapper over AddOns_GetWeaponType; @error bubbles from that helper.
; Related........: AddOns_GetMartialWeapon, AddOns_GetWeaponType, Agent_GetAgentPtr, Memory_Read
; ===============================================================================================================================
Func AddOns_GetCasterWeapon($a_i_AgentID = -2)
	Return AddOns_GetWeaponType($a_i_AgentID) >= 8
EndFunc   ;==>GetWieldsMartialWeapon

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetIsQueued
; Description....: Tests whether any of a hero’s skills is queued.
; Syntax.........: AddOns_GetIsQueued ( $a_i_HeroNumber )
; Parameters.....: $a_i_HeroNumber - 1..N hero index (0 invalid).
; Return values..: Success - True  : A skill is queued (API returns 0..7)
;                  Failure - False : No skill queued (API returns 8) or invalid input (@error=1).
; Remarks........: Calls Skill_GetSkillbarInfo(1, "Queued", hero). Returns <> 8 means queued.
; Related........: AddOns_GetQueuedSkill, Skill_GetSkillbarInfo
; ===============================================================================================================================
Func AddOns_GetIsQueued($a_i_HeroNumber)
    If $a_i_HeroNumber = 0 Then Return SetError(1, 0, False)
    Return Skill_GetSkillbarInfo(1, "Queued", $a_i_HeroNumber) <> 8
EndFunc   ;==>AddOns_GetIsQueued

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetQueuedSkill
; Description....: Returns the queued skill slot for a hero (1..8), or 0 if none.
; Syntax.........: AddOns_GetQueuedSkill ( $a_i_HeroNumber )
; Parameters.....: $a_i_HeroNumber - 1..N hero index (0 invalid).
; Return values..: Success - 1..8 : Slot index of the queued skill
;                  Failure - 0    : No skill queued or invalid input (@error=1).
; Remarks........: Maps the result (0..7 or 8 for “none”) to 1..8,0 via (result+1)*(result<>8).
; Related........: AddOns_GetIsQueued, Skill_GetSkillbarInfo
; ===============================================================================================================================
Func AddOns_GetQueuedSkill($a_i_HeroNumber)
    If $a_i_HeroNumber = 0 Then Return SetError(1, 0, 0)
    Local $l_i_Skill = Skill_GetSkillbarInfo(1, "Queued", $a_i_HeroNumber)
    Return ($l_i_Skill + 1) * ($l_i_Skill <> 8)
EndFunc   ;==>AddOns_GetQueuedSkill

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetEnergy
; Description....: Returns an agent’s current energy percentage.
; Syntax.........: AddOns_GetEnergy ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID - AgentID to inspect.
; Return values..: Success - Energy% (float 0..1)
;                  Failure - 0 with @error set (1=invalid agent ptr).
; Remarks........: Reads float at offset +$GC_I_OFFSET_AGENT_ENERGY_PERCENT from the Agent ptr.
; Related........: AddOns_GetCurrentEnergy, Agent_GetAgentPtr, Memory_Read
; ===============================================================================================================================
Func AddOns_GetEnergy($a_i_AgentID = -2)
	Local $l_p_Agent = Agent_GetAgentPtr($a_i_AgentID)
    If $l_p_Agent = 0 Then Return SetError(1, 0, 0)     
    Return Memory_Read($l_p_Agent + $GC_I_OFFSET_AGENT_ENERGY_PERCENT, "float")
EndFunc	;==>AddOns_GetEnergy

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetCurrentEnergy
; Description....: Returns an agent’s current energy (absolute, not percent).
; Syntax.........: AddOns_GetCurrentEnergy ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID - AgentID to inspect.
; Return values..: Success - Current energy (float)
;                  Failure - 0 with @error set (1=invalid agent ptr, 2=ReadProcessMemory failed).
; Remarks........: Reads a cached struct containing energyPercent (float) and energyMax (int),
;                  then returns energyPercent * energyMax.
; Related........: AddOns_GetEnergy, Agent_GetAgentPtr, Memory_Read, DllCall
; ===============================================================================================================================
Func AddOns_GetCurrentEnergy($a_i_AgentID = -2)
	Local $l_p_Agent = Agent_GetAgentPtr($a_i_AgentID)
    If $l_p_Agent = 0 Then Return SetError(1, 0, 0)

    Local $l_av_Call = DllCall($g_h_Kernel32, "bool", "ReadProcessMemory", _
		"handle", $g_h_GWProcess, _
		"ptr", $l_p_Agent, _
        "struct*", $g_d_EnergyStruct, _
		"ulong_ptr", $g_i_EnergyStructSize, _
		"ulong_ptr*", 0 _
	)
    If @error Or Not $l_av_Call[0] Then Return SetError(2, 0, 0)

    Local $l_f_EnergyPercent = DllStructGetData($g_d_EnergyStruct, "energyPercent")
    Local $l_i_EnergyMax = DllStructGetData($g_d_EnergyStruct, "energyMax")
    
    Return $l_f_EnergyPercent * $l_i_EnergyMax
EndFunc	;==>AddOns_GetCurrentEnergy

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetHP
; Description....: Returns an agent’s current HP percentage.
; Syntax.........: AddOns_GetHP ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID - AgentID to inspect.
; Return values..: Success - HP% (float 0..1)
;                  Failure - 0 with @error set (1=invalid agent ptr).
; Remarks........: Reads float at offset +$GC_I_OFFSET_AGENT_HP_PERCENT from the Agent ptr.
; Related........: AddOns_GetCurrentHP, Agent_GetAgentPtr, Memory_Read
; ===============================================================================================================================
Func AddOns_GetHP($a_i_AgentID = -2)
	Local $l_p_Agent = Agent_GetAgentPtr($a_i_AgentID)
    If $l_p_Agent = 0 Then Return SetError(1, 0, 0)     
    Return Memory_Read($l_p_Agent + $GC_I_OFFSET_AGENT_HP_PERCENT, "float")
EndFunc	;==>AddOns_GetHP

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetCurrentHP
; Description....: Returns an agent’s current HP (absolute, not percent).
; Syntax.........: AddOns_GetCurrentHP ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID - AgentID to inspect.
; Return values..: Success - Current HP (float)
;                  Failure - 0 with @error set (1=invalid agent ptr, 2=ReadProcessMemory failed).
; Remarks........: Reads a cached struct containing hpPercent (float) and hpMax (int),
;                  then returns hpPercent * hpMax.
; Related........: AddOns_GetHP, Agent_GetAgentPtr, Memory_Read, DllCall
; ===============================================================================================================================
Func AddOns_GetCurrentHP($a_i_AgentID = -2)
	Local $l_p_Agent = Agent_GetAgentPtr($a_i_AgentID)
    If $l_p_Agent = 0 Then Return SetError(1, 0, 0)

    Local $l_av_Call = DllCall($g_h_Kernel32, "bool", "ReadProcessMemory", _
		"handle", $g_h_GWProcess, _
		"ptr", $l_p_Agent, _
        "struct*", $g_d_HealthStruct, _
		"ulong_ptr", $g_i_HealthStructSize, _
		"ulong_ptr*", 0 _
	)
    If @error Or Not $l_av_Call[0] Then Return SetError(2, 0, 0)

    Local $l_f_HPPercent = DllStructGetData($g_d_HealthStruct, "hpPercent")
    Local $l_i_HPMax = DllStructGetData($g_d_HealthStruct, "hpMax")
    
    Return $l_f_HPPercent * $l_i_HPMax
EndFunc	;==>AddOns_GetCurrentHP

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetHasEffect
; Description....: Tests whether an agent currently has a specific effect (skill ID).
; Syntax.........: AddOns_GetHasEffect ( [$a_i_SkillID = 0] [, $a_i_AgentID = -2] )
; Parameters.....: $a_i_SkillID  - Skill/effect ID to check.
;                  $a_i_AgentID  - AgentID to inspect.
; Return values..: Success - True/False
; Remarks........: Thin wrapper over Agent_GetAgentEffectInfo(..., "HasEffect").
; Related........: AddOns_GetIsEnchanted, AddOns_GetHasWeaponSpell, Agent_GetAgentEffectInfo
; ===============================================================================================================================
Func AddOns_GetHasEffect($a_i_SkillID = 0, $a_i_AgentID = -2)
	Return Agent_GetAgentEffectInfo($a_i_AgentID, $a_i_SkillID, "HasEffect")
EndFunc   ;==>GetIsRecharged

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetAgentArrayEx
; Description....: Builds or filters a list of Agent pointers with specified criteria (type, allegiance, effects, model id,
;                  ownership, death state, range around a point/agent, etc.).
; Syntax.........: AddOns_GetAgentArrayEx ( _
;                  [$a_ap_PtrArray = -1[, _
;                  $a_i_Type = -1[, _
;                  $a_i_Range = -1[, _
;                  $a_i_AgentID = -2[, _
;                  $a_b_UseCoords = False[, _
;                  $a_f_X = 0[, _
;                  $a_f_Y = 0[, _
;                  $a_i_Allegiance = -1[, _
;                  $a_b_ExcludeAllegiance = False[, _
;                  $a_b_ExcludeDead = True[, _
;                  $a_i_PlayerNumber = -1[, _
;                  $a_i_Effect = -1[, _
;                  $a_b_ExcludeEffect = False[, _
;                  $a_b_ExcludeSpirits = True[, 
;                  $a_b_ExcludeMinions = True[, _
;                  $a_b_ExcludeUnowned = True] _
;                  ]]]]]]]]]]]]]]])
; Parameters.....: $a_ap_PtrArray         - Extern agent-pointer array to filter (same shape as return) or -1 to snapshot internally.
;                  $a_i_Type              - Agent type filter (-1=any).
;                  $a_i_Range             - Range gate radius in world units (-1=disabled).
;                  $a_i_AgentID           - Center agent for range test when not using coords (-2=self).
;                  $a_b_UseCoords         - True to center range test on ($a_f_X, $a_f_Y) instead of an agent.
;                  $a_f_X, $a_f_Y         - Explicit center coordinates when $a_b_UseCoords=True.
;                  $a_i_Allegiance        - Specific allegiance to include or exclude (-1=ignore).
;                  $a_b_ExcludeAllegiance - If True, *exclude* matching allegiance; else require it.
;                  $a_b_ExcludeDead       - If True, remove dead agents (effects bit 0x10).
;                  $a_i_PlayerNumber      - Require exact PlayerNumber/ModelID (-1=ignore).
;                  $a_i_Effect            - Effect/bitmask gate (-1=ignore). With $a_b_ExcludeEffect=False require, else exclude.
;                  $a_b_ExcludeEffect     - True to exclude agents having $a_i_Effect; False to require it.
;                  $a_b_ExcludeSpirits    - If True, exclude spirits (by PlayerNumber ranges).
;                  $a_b_ExcludeMinions    - If True, exclude minions (by PlayerNumber ranges).
;                  $a_b_ExcludeUnowned    - If True, skip entries owned by someone else (owner!=0 and owner!=me).
; Return values..: Success - 1D array A where:
;                              A[0]   = count N
;                              A[1..N]= ptrs to Agent structures that passed all filters
;                  Failure -  Array with A[0]=0 and @error set:
;                             @error=1  -> External array invalid/empty (UBound-1 <= 0)
;                             @error=2  -> Agent_GetMaxAgents() returned <= 0
;                             @error=3  -> Failed to snapshot base agent pointer list (ReadProcessMemory)
;                             @error=4  -> Could not resolve center XY (invalid agent / read failed)
; Remarks........: - If $a_ap_PtrArray=-1, the function snapshots the raw agent-pointer table:
;                    uses $g_p_AgentBase (ptr-to-array), Agent_GetMaxAgents(), and ReadProcessMemory into a temporary ptr buffer.
;                  - Fast path: if no filters are set (type, allegiance, effect, range, playerNumber all “off”), it simply
;                    compacts non-null pointers and returns.
;                  - Range test uses squared distance around either the provided coords or the resolved coords of $a_i_AgentID.
;                  - Type 0xDB: applies death, allegiance (include/exclude), PlayerNumber, effect include/exclude,
;                    and optional spirit/minion filters (via AddOns_GetIsSpirit_/AddOns_GetIsMinion_).
;                  - Type 0x400: when $a_b_ExcludeUnowned=True, keeps only entries with owner==0 or owner==me.
;                  - Unknown types are skipped unless explicitly requested via $a_i_Type.
;                  - Requires pre-initialized structures/globals: $g_d_InfoStruct / $g_i_InfoStructSize expecting fields
;                    "type","effects","allegiance","player","owner","posX","posY", plus $g_h_Kernel32, $g_h_GWProcess, $g_p_AgentBase.
; Related........: AddOns_GetXY_, AddOns_GetIsSpirit_, AddOns_GetIsMinion_, Agent_GetMyID, Agent_GetMaxAgents, Memory_Read,
;                  DllCall, DllStructCreate, DllStructGetData
; ===============================================================================================================================
Func AddOns_GetAgentArrayEx( _
        $a_ap_PtrArray          = -1, _
        $a_i_Type               = -1, _
        $a_i_Range              = -1, _
        $a_i_AgentID            = -2, _
        $a_b_UseCoords          = False, _
        $a_f_X                  = 0, _
        $a_f_Y                  = 0, _
        _ ; ===== only for type 0xDB =====
        $a_i_Allegiance         = -1, _
        $a_b_ExcludeAllegiance  = False, _
        $a_b_ExcludeDead        = True, _
        $a_i_PlayerNumber       = -1, _
        $a_i_Effect             = -1, _
        $a_b_ExcludeEffect      = False, _
        $a_b_ExcludeSpirits     = True, _
        $a_b_ExcludeMinions     = True, _
        _ ; ===== only for type 0x400 =====
        $a_b_ExcludeUnowned     = True _
    )

    Local $l_ap_Result[1] = [0]
    Local $l_b_UseArray = IsArray($a_ap_PtrArray)
    Local $l_i_MaxAgents = 0
    Local $l_d_PtrBuffer, $l_p_AgentBase

    ; Source list (build or filter)
    If $l_b_UseArray Then
        $l_i_MaxAgents = UBound($a_ap_PtrArray) - 1
        If $l_i_MaxAgents <= 0 Then Return SetError(1, 0, $l_ap_Result)
        ReDim $l_ap_Result[$l_i_MaxAgents + 1]
    Else
        $l_i_MaxAgents = Agent_GetMaxAgents()
        If $l_i_MaxAgents <= 0 Then Return SetError(2, 0, $l_ap_Result)
        ReDim $l_ap_Result[$l_i_MaxAgents + 1]

        $l_p_AgentBase = Memory_Read($g_p_AgentBase)
        $l_d_PtrBuffer = DllStructCreate("ptr[" & $l_i_MaxAgents & "]")
        Local $l_av_MaxAgentsCall = DllCall($g_h_Kernel32, "bool", "ReadProcessMemory", _
            "handle", $g_h_GWProcess, _
            "ptr", $l_p_AgentBase, _
            "struct*", $l_d_PtrBuffer, _
            "ulong_ptr", 4 * $l_i_MaxAgents, _
            "ulong_ptr*", 0)
        If @error Or Not $l_av_MaxAgentsCall[0] Then Return SetError(3, 0, $l_ap_Result)
    EndIf

    ; Fast path (no filters)
    If $a_i_Type = -1 And $a_i_Allegiance = -1 And $a_i_Effect = -1 _
    And $a_i_Range < 0 And $a_i_PlayerNumber = -1 Then

        Local $l_i_Count = 0, $l_p_Agent
        If $l_b_UseArray Then
            For $i = 1 To $l_i_MaxAgents
                $l_p_Agent = $a_ap_PtrArray[$i]
                If $l_p_Agent <> 0 Then
                    $l_i_Count += 1
                    $l_ap_Result[$l_i_Count] = $l_p_Agent
                EndIf
            Next
        Else
            For $i = 1 To $l_i_MaxAgents
                $l_p_Agent = DllStructGetData($l_d_PtrBuffer, 1, $i)
                If $l_p_Agent <> 0 Then
                    $l_i_Count += 1
                    $l_ap_Result[$l_i_Count] = $l_p_Agent
                EndIf
            Next
        EndIf

        $l_ap_Result[0] = $l_i_Count
        ReDim $l_ap_Result[$l_i_Count + 1]
        Return $l_ap_Result
    EndIf

    ; Range/center resolve
    Local $l_b_UseRange = ($a_i_Range >= 0)
    Local $l_i_RangeSq = 0
    If $l_b_UseRange Then
        If Not $a_b_UseCoords Then
            Local $l_af_XY = AddOns_GetXY_($a_i_AgentID)
            If @error Then Return SetError(4, 0, $l_ap_Result)

            $a_f_X = $l_af_XY[0]
            $a_f_Y = $l_af_XY[1]
        EndIf
        $l_i_RangeSq = $a_i_Range * $a_i_Range
    EndIf

    ; Main filter loop
    Local $l_i_Count = 0, $l_p_Ptr = 0, $l_i_PlayerID = 0
    If $a_i_Type = 0x400 Then $l_i_PlayerID = Agent_GetMyID()

    For $i = 1 To $l_i_MaxAgents
        If $l_b_UseArray Then
            $l_p_Ptr = $a_ap_PtrArray[$i]
        Else
            $l_p_Ptr = DllStructGetData($l_d_PtrBuffer, 1, $i)
        EndIf
        If $l_p_Ptr = 0 Then ContinueLoop

        Local $l_av_AgentInfoCall = DllCall($g_h_Kernel32, "bool", "ReadProcessMemory", _
            "handle", $g_h_GWProcess, _
            "ptr", $l_p_Ptr, _
            "struct*", $g_d_InfoStruct, _
            "ulong_ptr", $g_i_InfoStructSize, _
            "ulong_ptr*", 0)
        If @error Or Not $l_av_AgentInfoCall[0] Then ContinueLoop

        ; Type gate
        Local $l_i_Type = DllStructGetData($g_d_InfoStruct, "type")
        If $a_i_Type <> -1 And $l_i_Type <> $a_i_Type Then ContinueLoop

        ; Type-specific filters
        Switch $l_i_Type
            Case 0xDB
                Local $l_i_Effects = DllStructGetData($g_d_InfoStruct, "effects")
                ; Living/dead
                If $a_b_ExcludeDead And BitAND($l_i_Effects, 0x10) Then ContinueLoop

                ; Allegiance (+ exclude/require)
                If $a_i_Allegiance <> -1 Then
                    Local $l_i_Allegiance = DllStructGetData($g_d_InfoStruct, "allegiance")
                    If $a_b_ExcludeAllegiance Then
                        If $l_i_Allegiance = $a_i_Allegiance Then ContinueLoop
                    Else
                        If $l_i_Allegiance <> $a_i_Allegiance Then ContinueLoop
                    EndIf

                    ; Foe sub-filters: spirits/minions
                    If $l_i_Allegiance = 0x3 Then
                        Local $l_i_PlayerNumber = DllStructGetData($g_d_InfoStruct, "player")
                        If $a_b_ExcludeSpirits And AddOns_GetIsSpirit_($l_i_PlayerNumber) Then ContinueLoop
                        If $a_b_ExcludeMinions And AddOns_GetIsMinion_($l_i_PlayerNumber) Then ContinueLoop
                    EndIf
                EndIf

                ; Player number
                If $a_i_PlayerNumber <> -1 Then
                    If DllStructGetData($g_d_InfoStruct, "player") <> $a_i_PlayerNumber Then ContinueLoop
                EndIf

                ; Effect include/exclude
                If $a_i_Effect <> -1 Then
                    If $a_b_ExcludeEffect Then
                        If BitAND($l_i_Effects, $a_i_Effect) Then ContinueLoop
                    Else
                        If Not BitAND($l_i_Effects, $a_i_Effect) Then ContinueLoop
                    EndIf
                EndIf

            Case 0x200
                ; No extra rules

            Case 0x400
                If $a_i_PlayerNumber <> -1 Then
                    Local $l_i_ItemID = DllStructGetData($g_d_InfoStruct, "itemID")
                    $l_p_Item = Item_GetItemPtr($l_i_ItemID)
		            If $l_p_Item = 0 Then ContinueLoop

                    Local $l_i_ModelID = Memory_Read($l_p_Item + $GC_I_OFFSET_ITEM_MODEL_ID, "dword")    
                    If $l_i_ModelID <> $a_i_PlayerNumber Then ContinueLoop
                EndIf

                If $a_b_ExcludeUnowned Then
                    Local $l_i_Owner = DllStructGetData($g_d_InfoStruct, "owner")
                    If $l_i_Owner <> 0 And $l_i_Owner <> $l_i_PlayerID Then ContinueLoop
                EndIf

            Case Else
                ; Unknown type
                If $a_i_Type = -1 Then ContinueLoop
        EndSwitch

        ; Range gate (only if requested)
        If $l_b_UseRange Then
            Local $l_f_DistX = DllStructGetData($g_d_InfoStruct, "posX") - $a_f_X
            Local $l_f_DistY = DllStructGetData($g_d_InfoStruct, "posY") - $a_f_Y
            If ($l_f_DistX * $l_f_DistX + $l_f_DistY * $l_f_DistY) > $l_i_RangeSq Then ContinueLoop
        EndIf

        $l_i_Count += 1
        $l_ap_Result[$l_i_Count] = $l_p_Ptr
    Next

    ; Trim & return
    $l_ap_Result[0] = $l_i_Count
    ReDim $l_ap_Result[$l_i_Count + 1]
    Return $l_ap_Result
EndFunc   ;==>AddOns_GetAgentArrayEx

; ===============================================================================================================================
; Note: Various wrappers for AddOns_GetAgentArrayEx
Func AddOns_GetAgentArray_AnyLiving($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y)
EndFunc   ;==>AddOns_GetAgentArray_AnyLiving

Func AddOns_GetAgentArray_AnyDead($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, -1, False, False, -1, 0x10)
EndFunc   ;==>AddOns_GetAgentArray_AnyDead

Func AddOns_GetAgentArray_AllyLiving($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x1)
EndFunc   ;==>AddOns_GetAgentArray_AllyLiving

Func AddOns_GetAgentArray_AllyDead($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, -1, False, False, -1, 0x10)
EndFunc   ;==>AddOns_GetAgentArray_AllyDead

Func AddOns_GetAgentArray_EnemyLiving_NoSM($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x3)
EndFunc   ;==>AddOns_GetAgentArray_EnemyLiving_NoSM

Func AddOns_GetAgentArray_EnemyLiving_WithSM($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x3, False, True, -1, -1, False, False, False)
EndFunc   ;==>AddOns_GetAgentArray_EnemyLiving_WithSM

Func AddOns_GetAgentArray_EnemyDead_NoSM($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x3, False, False, -1, 0x10)
EndFunc   ;==>AddOns_GetAgentArray_EnemyDead_NoSM

Func AddOns_GetAgentArray_EnemyDead_WithSM($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x3, False, False, -1, 0x10, False, False, False)
EndFunc   ;==>AddOns_GetAgentArray_EnemyDead_WithSM

Func AddOns_GetAgentArray_SpiritLiving($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x4, False, True, -1, -1, False, False)
EndFunc   ;==>AddOns_GetAgentArray_SpiritLiving

Func AddOns_GetAgentArray_MinionLiving($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x5, False, True, -1, -1, False, True, False)
EndFunc   ;==>AddOns_GetAgentArray_MinionLiving

Func AddOns_GetAgentArray_NPCLiving($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x6)
EndFunc   ;==>AddOns_GetAgentArray_NPCLiving

Func AddOns_GetAgentArray_NPCDead($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB,  $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x6, False, False, -1, 0x10)
EndFunc   ;==>AddOns_GetAgentArray_NPCDead

Func AddOns_GetAgentArray_Object($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetAgentArrayEx($a_ap_PtrArray, 0x200, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y)
EndFunc   ;==>AddOns_GetAgentArray_Object

Func AddOns_GetAgentArray_ItemAny($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetAgentArrayEx($a_ap_PtrArray, 0x400, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0, 0, 0, 0, 0, 0, 0, 0, False)
EndFunc   ;==>AddOns_GetAgentArray_ItemAny

Func AddOns_GetAgentArray_ItemOwned($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetAgentArrayEx($a_ap_PtrArray, 0x400, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y)
EndFunc   ;==>AddOns_GetAgentArray_ItemOwned

Func AddOns_GetNumberOfAgent_AnyLiving($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Local $l_ap_AgentArray = AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y)
	Return $l_ap_AgentArray[0]
EndFunc   ;==>AddOns_GetNumberOfAgent_AnyLiving

Func AddOns_GetNumberOfAgent_AnyDead($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Local $l_ap_AgentArray = AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, -1, False, False, -1, 0x10)
	Return $l_ap_AgentArray[0]
EndFunc   ;==>AddOns_GetNumberOfAgent_AnyDead

Func AddOns_GetNumberOfAgent_AllyLiving($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Local $l_ap_AgentArray = AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x1)
	Return $l_ap_AgentArray[0]
EndFunc   ;==>AddOns_GetNumberOfAgent_AllyLiving

Func AddOns_GetNumberOfAgent_AllyDead($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Local $l_ap_AgentArray = AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, -1, False, False, -1, 0x10)
	Return $l_ap_AgentArray[0]
EndFunc   ;==>AddOns_GetNumberOfAgent_AllyDead

Func AddOns_GetNumberOfAgent_EnemyLiving_NoSM($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Local $l_ap_AgentArray = AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x3)
	Return $l_ap_AgentArray[0]
EndFunc   ;==>AddOns_GetNumberOfAgent_EnemyLiving_NoSM

Func AddOns_GetNumberOfAgent_EnemyLiving_WithSM($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Local $l_ap_AgentArray = AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x3, False, True, -1, -1, False, False, False)
	Return $l_ap_AgentArray[0]
EndFunc   ;==>AddOns_GetNumberOfAgent_EnemyLiving_WithSM

Func AddOns_GetNumberOfAgent_EnemyDead_NoSM($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Local $l_ap_AgentArray = AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x3, False, False, -1, 0x10)
	Return $l_ap_AgentArray[0]
EndFunc   ;==>AddOns_GetNumberOfAgent_EnemyDead_NoSM

Func AddOns_GetNumberOfAgent_EnemyDead_WithSM($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Local $l_ap_AgentArray = AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x3, False, False, -1, 0x10, False, False, False)
	Return $l_ap_AgentArray[0]
EndFunc   ;==>AddOns_GetNumberOfAgent_EnemyDead_WithSM

Func AddOns_GetNumberOfAgent_SpiritLiving($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Local $l_ap_AgentArray = AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x4, False, True, -1, -1, False, False)
	Return $l_ap_AgentArray[0]
EndFunc   ;==>AddOns_GetNumberOfAgent_SpiritLiving

Func AddOns_GetNumberOfAgent_MinionLiving($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Local $l_ap_AgentArray = AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x5, False, True, -1, -1, False, True, False)
	Return $l_ap_AgentArray[0]
EndFunc   ;==>AddOns_GetNumberOfAgent_MinionLiving

Func AddOns_GetNumberOfAgent_NPCLiving($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Local $l_ap_AgentArray = AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x6)
	Return $l_ap_AgentArray[0]
EndFunc   ;==>AddOns_GetNumberOfAgent_NPCLiving

Func AddOns_GetNumberOfAgent_NPCDead($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Local $l_ap_AgentArray = AddOns_GetAgentArrayEx($a_ap_PtrArray, 0xDB,  $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x6, False, False, -1, 0x10)
	Return $l_ap_AgentArray[0]
EndFunc   ;==>AddOns_GetNumberOfAgent_NPCDead

Func AddOns_GetNumberOfAgent_Object($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Local $l_ap_AgentArray = AddOns_GetAgentArrayEx($a_ap_PtrArray, 0x200, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y)
	Return $l_ap_AgentArray[0]
EndFunc   ;==>AddOns_GetNumberOfAgent_Object

Func AddOns_GetNumberOfAgent_ItemAny($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Local $l_ap_AgentArray = AddOns_GetAgentArrayEx($a_ap_PtrArray, 0x400, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0, 0, 0, 0, 0, 0, 0, 0, False)
	Return $l_ap_AgentArray[0]
EndFunc   ;==>AddOns_GetNumberOfAgent_ItemAny

Func AddOns_GetNumberOfAgent_ItemOwned($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Local $l_ap_AgentArray = AddOns_GetAgentArrayEx($a_ap_PtrArray, 0x400, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y)
	Return $l_ap_AgentArray[0]
EndFunc   ;==>AddOns_GetNumberOfAgent_ItemOwned
; ===============================================================================================================================

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetNearestAgentEx
; Description....: Returns the nearest agent pointer that matches the supplied filters. Supports optional center (agent or coords),
;                  type/allegiance/effect filters, and specialized rules for creatures and owned objects/items.
; Syntax.........: AddOns_GetNearestAgentEx( _
;                  [$a_ap_PtrArray = -1[, _
;                  $a_i_Type = -1[, _
;                  $a_i_Range = -1[, _
;                  $a_i_AgentID = -2[, _
;                  $a_b_UseCoords = False[, _
;                  $a_f_X = 0[, _
;                  $a_f_Y = 0[, _
;                  $a_i_Allegiance = -1[, _
;                  $a_b_ExcludeAllegiance = False[, _
;                  $a_b_ExcludeDead = True[, _
;                  $a_i_PlayerNumber = -1[, _
;                  $a_i_Effect = -1[, _
;                  $a_b_ExcludeEffect = False[, _
;                  $a_b_ExcludeSpirits = True[, 
;                  $a_b_ExcludeMinions = True[, _
;                  $a_b_ExcludeUnowned = True] _
;                  ]]]]]]]]]]]]]]])
; Parameters.....: $a_ap_PtrArray         - Existing agent pointer array to filter, or -1 to snapshot from memory.
;                  $a_i_Type              - Agent type filter (-1 any).
;                  $a_i_Range             - Search radius in world units (-1 disables range filtering).
;                  $a_i_AgentID           - Center agent for range (use -2 for self). Ignored if $a_b_UseCoords=True.
;                  $a_b_UseCoords         - If True, use ($a_f_X,$a_f_Y) as the range center instead of an agent.
;                  $a_f_X, $a_f_Y         - Center coordinates when $a_b_UseCoords=True.
;                  $a_i_Allegiance        - Allegiance to match (e.g., 0x1=ally, 0x3=enemy, project-specific values allowed). -1 disables.
;                  $a_b_ExcludeAllegiance - If True, excludes agents of $a_i_Allegiance (instead of requiring them).
;                  $a_b_ExcludeDead       - If True, skips dead agents (default True). Death effect bit is 0x10.
;                  $a_i_PlayerNumber      - Match specific PlayerNumber/ModelID (-1 disables).
;                  $a_i_Effect            - Effect bitmask to include/exclude (-1 disables).
;                  $a_b_ExcludeEffect     - If True, excludes agents that have $a_i_Effect; otherwise requires it.
;                  $a_b_ExcludeSpirits    - If True, excludes spirits (default True; project rules via AddOns_GetIsSpirit_()).
;                  $a_b_ExcludeMinions    - If True, excludes minions (default True; project rules via AddOns_GetIsMinion_()).
;                  $a_b_ExcludeUnowned    - If True (default), excludes items owned by others (keeps self/unowned).
; Return values..: Success  - Ptr to the nearest matching agent (non-zero).
;                  Failure  - 0 if no candidates found, center cannot be resolved, or reads fail for all candidates.
; Remarks........: - Uses squared distance via AddOns_ComputePseudoDistance for performance (no Sqrt).
;                  - When centered on an agent, that center agent is skipped from consideration.
;                  - This function does not set @error; it simply returns 0 if no suitable agent is found.
;                  - For repeated queries, pass a cached $a_ap_PtrArray to avoid re-snapshotting memory.
; Related........: AddOns_ComputePseudoDistance, AddOns_GetAgentArrayEx, AddOns_GetXY_, Agent_GetAgentPtr, Memory_Read, DllCall
; ===============================================================================================================================
Func AddOns_GetNearestAgentEx( _
        $a_ap_PtrArray          = -1, _
        $a_i_Type               = -1, _
        $a_i_Range              = -1, _
        $a_i_AgentID            = -2, _
        $a_b_UseCoords          = False, _
        $a_f_X                  = 0, _
        $a_f_Y                  = 0, _
        _ ; ===== only for type 0xDB =====
        $a_i_Allegiance         = -1, _
        $a_b_ExcludeAllegiance  = False, _
        $a_b_ExcludeDead        = True, _
        $a_i_PlayerNumber       = -1, _
        $a_i_Effect             = -1, _
        $a_b_ExcludeEffect      = False, _
        $a_b_ExcludeSpirits     = True, _
        $a_b_ExcludeMinions     = True, _
        _ ; ===== only for type 0x400 =====
        $a_b_ExcludeUnowned     = True _
    )

    Local $l_p_CenterAgent = 0, $l_f_CenterPosX = 0, $l_f_CenterPosY = 0

    If $a_b_UseCoords Then
        $l_f_CenterPosX = $a_f_X
        $l_f_CenterPosY = $a_f_Y
    Else
        $l_p_CenterAgent = Agent_GetAgentPtr($a_i_AgentID)
        If $l_p_CenterAgent = 0 Then Return 0

        Local $l_af_XY = AddOns_GetXY_($l_p_CenterAgent)
        If @error Then Return 0

        $l_f_CenterPosX = $l_af_XY[0]
        $l_f_CenterPosY = $l_af_XY[1]
    EndIf

    Local $l_ap_List = AddOns_GetAgentArrayEx($a_ap_PtrArray, _
            $a_i_Type, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, _
            $a_i_Allegiance, $a_b_ExcludeAllegiance, $a_b_ExcludeDead, _
            $a_i_PlayerNumber, $a_i_Effect, $a_b_ExcludeEffect, _
            $a_b_ExcludeSpirits, $a_b_ExcludeMinions, $a_b_ExcludeUnowned)
    If $l_ap_List[0] = 0 Then Return 0

    Local $l_p_Nearest = 0, $l_f_BestDist = 0x7FFFFFFF
    Local $l_p_Agent, $l_f_X, $l_f_Y, $l_f_Dist

    For $i = 1 To $l_ap_List[0]
        $l_p_Agent = $l_ap_List[$i]
        If $l_p_Agent = 0 Then ContinueLoop
        If $l_p_CenterAgent <> 0 And $l_p_Agent = $l_p_CenterAgent Then ContinueLoop

        Local $l_av_Call = DllCall($g_h_Kernel32, "bool", "ReadProcessMemory", _
            "handle", $g_h_GWProcess, _
            "ptr", $l_p_Agent, _
            "struct*", $g_d_EffectsStruct, _
            "ulong_ptr", $g_i_EffectsStructSize, _
            "ulong_ptr*", 0)
        If @error Or Not $l_av_Call[0] Then ContinueLoop

        $l_f_X = DllStructGetData($g_d_EffectsStruct, "posX")
        $l_f_Y = DllStructGetData($g_d_EffectsStruct, "posY")
        $l_f_Dist = AddOns_ComputePseudoDistance($l_f_X, $l_f_Y, $l_f_CenterPosX, $l_f_CenterPosY)

        If $l_f_Dist < $l_f_BestDist Then
            $l_f_BestDist = $l_f_Dist
            $l_p_Nearest = $l_p_Agent
        EndIf
    Next

    Return $l_p_Nearest
EndFunc

; ===============================================================================================================================
; Note: Various wrappers for AddOns_GetNearestAgentEx
Func AddOns_GetNearestAgent_AnyLiving($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetNearestAgentEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y)
EndFunc

Func AddOns_GetNearestAgent_AnyDead($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetNearestAgentEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, -1, False, False, -1, 0x10)
EndFunc

Func AddOns_GetNearestAgent_AllyLiving($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetNearestAgentEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x1)
EndFunc

Func AddOns_GetNearestAgent_AllyDead($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetNearestAgentEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, -1, False, False, -1, 0x10)
EndFunc

Func AddOns_GetNearestAgent_EnemyLiving_NoSM($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetNearestAgentEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x3)
EndFunc

Func AddOns_GetNearestAgent_EnemyLiving_WithSM($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetNearestAgentEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x3, False, True, -1, -1, False, False, False)
EndFunc

Func AddOns_GetNearestAgent_EnemyDead_NoSM($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetNearestAgentEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x3, False, False, -1, 0x10)
EndFunc

Func AddOns_GetNearestAgent_EnemyDead_WithSM($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetNearestAgentEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x3, False, False, -1, 0x10, False, False, False)
EndFunc

Func AddOns_GetNearestAgent_SpiritLiving($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetNearestAgentEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x4, False, True, -1, -1, False, False)
EndFunc

Func AddOns_GetNearestAgent_MinionLiving($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetNearestAgentEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x5, False, True, -1, -1, False, True, False)
EndFunc

Func AddOns_GetNearestAgent_NPCLiving($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetNearestAgentEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x6)
EndFunc

Func AddOns_GetNearestAgent_NPCDead($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetNearestAgentEx($a_ap_PtrArray, 0xDB,  $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x6, False, False, -1, 0x10)
EndFunc

Func AddOns_GetNearestAgent_Object($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetNearestAgentEx($a_ap_PtrArray, 0x200, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y)
EndFunc

Func AddOns_GetNearestAgent_ItemAny($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetNearestAgentEx($a_ap_PtrArray, 0x400, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0, 0, 0, 0, 0, 0, 0, 0, False)
EndFunc

Func AddOns_GetNearestAgent_ItemOwned($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetNearestAgentEx($a_ap_PtrArray, 0x400, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y)
EndFunc
; ===============================================================================================================================

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetInRangeEx
; Description....: Tests whether any agent that matches the given filters exists within the specified range, centered on either
;                  an agent or an arbitrary coordinate pair.
; Syntax.........: AddOns_GetInRangeEx( _
;                  [$a_ap_PtrArray = -1[, _
;                  $a_i_Type = -1[, _
;                  $a_i_Range = -1[, _
;                  $a_i_AgentID = -2[, _
;                  $a_b_UseCoords = False[, _
;                  $a_f_X = 0[, _
;                  $a_f_Y = 0[, _
;                  $a_i_Allegiance = -1[, _
;                  $a_b_ExcludeAllegiance = False[, _
;                  $a_b_ExcludeDead = True[, _
;                  $a_i_PlayerNumber = -1[, _
;                  $a_i_Effect = -1[, _
;                  $a_b_ExcludeEffect = False[, _
;                  $a_b_ExcludeSpirits = True[, 
;                  $a_b_ExcludeMinions = True[, _
;                  $a_b_ExcludeUnowned = True] _
;                  ]]]]]]]]]]]]]]])
; Parameters.....: $a_ap_PtrArray         - Existing agent pointer array to filter, or -1 to snapshot from memory.
;                  $a_i_Type              - Agent type filter (-1 any).
;                  $a_i_Range             - Search radius in world units. Use -1 to match anywhere (no radial gate).
;                  $a_i_AgentID           - Center agent for range (use -2 for self). Ignored when $a_b_UseCoords=True.
;                  $a_b_UseCoords         - If True, uses ($a_f_X,$a_f_Y) as the center instead of an agent.
;                  $a_f_X, $a_f_Y         - Center coordinates when $a_b_UseCoords=True.
;                  $a_i_Allegiance        - Allegiance to require/exclude (-1 disables).
;                  $a_b_ExcludeAllegiance - If True, excludes $a_i_Allegiance; otherwise requires it.
;                  $a_b_ExcludeDead       - If True, excludes dead agents (death bit 0x10). Default True.
;                  $a_i_PlayerNumber      - Match specific PlayerNumber/ModelID (-1 disables).
;                  $a_i_Effect            - Effect bitmask gate (-1 disables).
;                  $a_b_ExcludeEffect     - If True, excludes agents that HAVE $a_i_Effect; otherwise requires it.
;                  $a_b_ExcludeSpirits    - Exclude spirits (via AddOns_GetIsSpirit_()). Default True.
;                  $a_b_ExcludeMinions    - Exclude minions (via AddOns_GetIsMinion_()). Default True.
;                  $a_b_ExcludeUnowned    - If True (default), excludes items owned by others (keeps self/unowned).
; Return values..: Success  - True  (at least one matching agent is within range; if range=-1, True if any match exists).
;                  Failure  - False (no matching agent found under the given filters).
;                  Special  - When **no filters** are applied (type=-1, allegiance/effect/player=-1) **and** range<0, returns an
;                              array of agent pointers instead of a Boolean (fast-path snapshot): [$count, ptr1, ptr2, ...].
; Errors.........: On initialization failures, returns an **empty array** ([$count=0]) and sets:
;                  @error=1  invalid external array (too small) |
;                  @error=2  Agent_GetMaxAgents() <= 0 |
;                  @error=3  failed ReadProcessMemory() for base list |
;                  @error=4  failed to resolve center position (agent/coords).
; Remarks........: - Uses squared distances (no Sqrt) for speed. For $a_i_Type=0x400, $a_b_ExcludeUnowned filters by owner vs self.
;                  - If centered on an agent and range>=0, the function resolves that agent’s XY once and compares against it.
;                  - For repeated queries, pass a cached $a_ap_PtrArray to avoid re-snapshotting memory.
; Related........: AddOns_GetIsMinion_, AddOns_GetIsSpirit_, AddOns_GetXY_, Agent_GetMaxAgents, Agent_GetMyID, DllCall, DllStructCreate, DllStructGetData, Memory_Read
; ===============================================================================================================================
Func AddOns_GetInRangeEx( _
        $a_ap_PtrArray          = -1, _
        $a_i_Type               = -1, _
        $a_i_Range              = -1, _
        $a_i_AgentID            = -2, _
        $a_b_UseCoords          = False, _
        $a_f_X                  = 0, _
        $a_f_Y                  = 0, _
        _ ; ===== only for type 0xDB =====
        $a_i_Allegiance         = -1, _
        $a_b_ExcludeAllegiance  = False, _
        $a_b_ExcludeDead        = True, _
        $a_v_PlayerNumber       = -1, _
        $a_v_Effect             = -1, _
        $a_b_ExcludeEffect      = False, _
        $a_b_ExcludeSpirits     = True, _
        $a_b_ExcludeMinions     = True, _
        _ ; ===== only for type 0x400 =====
        $a_b_ExcludeUnowned     = True _
    )

    Local $l_ap_Result[1] = [0]
    Local $l_b_UseArray = IsArray($a_ap_PtrArray)
    Local $l_i_MaxAgents = 0
    Local $l_d_PtrBuffer, $l_p_AgentBase

    ; Source list (build or filter)
    If $l_b_UseArray Then
        $l_i_MaxAgents = UBound($a_ap_PtrArray) - 1
        If $l_i_MaxAgents <= 0 Then Return SetError(1, 0, $l_ap_Result)
        ReDim $l_ap_Result[$l_i_MaxAgents + 1]
    Else
        $l_i_MaxAgents = Agent_GetMaxAgents()
        If $l_i_MaxAgents <= 0 Then Return SetError(2, 0, $l_ap_Result)
        ReDim $l_ap_Result[$l_i_MaxAgents + 1]

        $l_p_AgentBase = Memory_Read($g_p_AgentBase)
        $l_d_PtrBuffer = DllStructCreate("ptr[" & $l_i_MaxAgents & "]")
        Local $l_av_MaxAgentsCall = DllCall($g_h_Kernel32, "bool", "ReadProcessMemory", _
            "handle", $g_h_GWProcess, _
            "ptr", $l_p_AgentBase, _
            "struct*", $l_d_PtrBuffer, _
            "ulong_ptr", 4 * $l_i_MaxAgents, _
            "ulong_ptr*", 0)
        If @error Or Not $l_av_MaxAgentsCall[0] Then Return SetError(3, 0, $l_ap_Result)
    EndIf

    ; Fast path (no filters)
    If $a_i_Type = -1 And $a_i_Allegiance = -1 And $a_v_Effect = -1 _
    And $a_i_Range < 0 And $a_v_PlayerNumber = -1 Then

        Local $l_i_Count = 0, $l_p_Agent
        If $l_b_UseArray Then
            For $i = 1 To $l_i_MaxAgents
                $l_p_Agent = $a_ap_PtrArray[$i]
                If $l_p_Agent <> 0 Then
                    $l_i_Count += 1
                    $l_ap_Result[$l_i_Count] = $l_p_Agent
                EndIf
            Next
        Else
            For $i = 1 To $l_i_MaxAgents
                $l_p_Agent = DllStructGetData($l_d_PtrBuffer, 1, $i)
                If $l_p_Agent <> 0 Then
                    $l_i_Count += 1
                    $l_ap_Result[$l_i_Count] = $l_p_Agent
                EndIf
            Next
        EndIf

        $l_ap_Result[0] = $l_i_Count
        ReDim $l_ap_Result[$l_i_Count + 1]
        Return $l_ap_Result
    EndIf

    ; Range/center resolve
    Local $l_b_UseRange = ($a_i_Range >= 0)
    Local $l_i_RangeSq = 0x7FFFFFFF
    If $l_b_UseRange Then
        If Not $a_b_UseCoords Then
            Local $l_af_XY = AddOns_GetXY_($a_i_AgentID)
            If @error Then Return SetError(4, 0, $l_ap_Result)

            $a_f_X = $l_af_XY[0]
            $a_f_Y = $l_af_XY[1]
        EndIf
        $l_i_RangeSq = $a_i_Range * $a_i_Range
    EndIf

    ; Main filter loop
    Local $l_i_Count = 0, $l_p_Ptr = 0, $l_i_PlayerID = 0
    If $a_i_Type = 0x400 Then $l_i_PlayerID = Agent_GetMyID()

    For $i = 1 To $l_i_MaxAgents
        If $l_b_UseArray Then
            $l_p_Ptr = $a_ap_PtrArray[$i]
        Else
            $l_p_Ptr = DllStructGetData($l_d_PtrBuffer, 1, $i)
        EndIf
        If $l_p_Ptr = 0 Then ContinueLoop

        Local $l_av_AgentInfoCall = DllCall($g_h_Kernel32, "bool", "ReadProcessMemory", _
            "handle", $g_h_GWProcess, _
            "ptr", $l_p_Ptr, _
            "struct*", $g_d_InfoStruct, _
            "ulong_ptr", $g_i_InfoStructSize, _
            "ulong_ptr*", 0)
        If @error Or Not $l_av_AgentInfoCall[0] Then ContinueLoop

        ; Type gate
        Local $l_i_Type = DllStructGetData($g_d_InfoStruct, "type")
        If $a_i_Type <> -1 And $l_i_Type <> $a_i_Type Then ContinueLoop

        ; Type-specific filters
        Switch $l_i_Type
            Case 0xDB
                Local $l_i_Effects = DllStructGetData($g_d_InfoStruct, "effects")
                ; Living/dead
                If $a_b_ExcludeDead And BitAND($l_i_Effects, 0x10) Then ContinueLoop

                ; Allegiance (+ exclude/require)
                If $a_i_Allegiance <> -1 Then
                    Local $l_i_Allegiance = DllStructGetData($g_d_InfoStruct, "allegiance")
                    If $a_b_ExcludeAllegiance Then
                        If $l_i_Allegiance = $a_i_Allegiance Then ContinueLoop
                    Else
                        If $l_i_Allegiance <> $a_i_Allegiance Then ContinueLoop
                    EndIf

                    ; Foe sub-filters: spirits/minions
                    If $l_i_Allegiance = 0x3 Then
                        Local $l_i_PlayerNumber = DllStructGetData($g_d_InfoStruct, "player")
                        If $a_b_ExcludeSpirits And AddOns_GetIsSpirit_($l_i_PlayerNumber) Then ContinueLoop
                        If $a_b_ExcludeMinions And AddOns_GetIsMinion_($l_i_PlayerNumber) Then ContinueLoop
                    EndIf
                EndIf

                ; Player number
                If $a_v_PlayerNumber <> -1 Then
                    Local $l_i_PlayerNumber = DllStructGetData($g_d_InfoStruct, "player")
                    Local $l_b_PlayerNumberMatch = False

                    If IsArray($a_v_PlayerNumber) Then
                        For $playerNumber In $a_v_PlayerNumber
                            If $l_i_PlayerNumber = $playerNumber Then
                                $l_b_PlayerNumberMatch = True
                                ExitLoop
                            EndIf
                        Next
                    Else
                        $l_b_PlayerNumberMatch = ($l_i_PlayerNumber = $a_v_PlayerNumber)
                    EndIf

                    If Not $l_b_PlayerNumberMatch Then ContinueLoop
                EndIf

                ; Effect include/exclude
                If $a_v_Effect <> -1 Then
                    Local $l_b_EffectMatch = False

                    If IsArray($a_v_Effect) Then
                        For $effect In $a_v_Effect
                            If BitAND($l_i_Effects, $effect) <> 0 Then
                                $l_b_EffectMatch = True
                                ExitLoop
                            EndIf
                        Next
                    Else
                        $l_b_EffectMatch = (BitAND($l_i_Effects, $a_v_Effect) <> 0)
                    EndIf

                    If $a_b_ExcludeEffect Then
                        If $l_b_EffectMatch Then ContinueLoop
                    Else
                        If Not $l_b_EffectMatch Then ContinueLoop
                    EndIf
                EndIf

            Case 0x200
                ; No extra rules

            Case 0x400
                If $a_b_ExcludeUnowned Then
                    Local $l_i_Owner = DllStructGetData($g_d_InfoStruct, "owner")
                    If $l_i_Owner <> 0 And $l_i_Owner <> $l_i_PlayerID Then ContinueLoop
                EndIf

            Case Else
                ; Unknown type
                If $a_i_Type = -1 Then ContinueLoop
        EndSwitch

        ; Range check
        Local $l_f_DistX = DllStructGetData($g_d_InfoStruct, "posX") - $a_f_X
        Local $l_f_DistY = DllStructGetData($g_d_InfoStruct, "posY") - $a_f_Y
        If ($l_f_DistX * $l_f_DistX + $l_f_DistY * $l_f_DistY) <= $l_i_RangeSq Then Return True
    Next

    Return False
EndFunc   ;==>AddOns_GetInRangeEx

; ===============================================================================================================================
; Note: Various wrappers for AddOns_GetInRangeEx
Func AddOns_GetInRange_AnyLiving($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetInRangeEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y)
EndFunc

Func AddOns_GetInRange_AnyDead($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetInRangeEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, -1, False, False, -1, 0x10)
EndFunc

Func AddOns_GetInRange_AllyLiving($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetInRangeEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x1)
EndFunc

Func AddOns_GetInRange_AllyDead($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetInRangeEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, -1, False, False, -1, 0x10)
EndFunc

Func AddOns_GetInRange_EnemyLiving_NoSM($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetInRangeEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x3)
EndFunc

Func AddOns_GetInRange_EnemyLiving_WithSM($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetInRangeEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x3, False, True, -1, -1, False, False, False)
EndFunc

Func AddOns_GetInRange_EnemyDead_NoSM($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetInRangeEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x3, False, False, -1, 0x10)
EndFunc

Func AddOns_GetInRange_EnemyDead_WithSM($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetInRangeEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x3, False, False, -1, 0x10, False, False, False)
EndFunc

Func AddOns_GetInRange_SpiritLiving($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetInRangeEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x4, False, True, -1, -1, False, False)
EndFunc

Func AddOns_GetInRange_MinionLiving($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetInRangeEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x5, False, True, -1, -1, False, True, False)
EndFunc

Func AddOns_GetInRange_NPCLiving($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetInRangeEx($a_ap_PtrArray, 0xDB, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x6)
EndFunc

Func AddOns_GetInRange_NPCDead($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetInRangeEx($a_ap_PtrArray, 0xDB,  $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0x6, False, False, -1, 0x10)
EndFunc

Func AddOns_GetInRange_Object($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetInRangeEx($a_ap_PtrArray, 0x200, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y)
EndFunc

Func AddOns_GetInRange_ItemAny($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetInRangeEx($a_ap_PtrArray, 0x400, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y, 0, 0, 0, 0, 0, 0, 0, 0, False)
EndFunc

Func AddOns_GetInRange_ItemOwned($a_i_AgentID = -2, $a_i_Range = -1, $a_b_UseCoords = False, $a_f_X = 0, $a_f_Y = 0, $a_ap_PtrArray = -1)
    Return AddOns_GetInRangeEx($a_ap_PtrArray, 0x400, $a_i_Range, $a_i_AgentID, $a_b_UseCoords, $a_f_X, $a_f_Y)
EndFunc
; ===============================================================================================================================

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetIsSpirit
; Description....: Checks whether the given agent’s PlayerNumber (model ID) corresponds to a spirit.
; Syntax.........: AddOns_GetIsSpirit ( $a_i_AgentID )
; Parameters.....: $a_i_AgentID  - AgentID to inspect (use -2 for the player, -1 for current target, etc., per Agent_* helpers).
; Return values..: Success - True  : Agent’s PlayerNumber falls within known spirit ranges (Nature/Binding rituals, EVA, spirits).
;                  Failure - False : Not a spirit or lookup failed (invalid agent pointer / unexpected ID).
; Remarks........: Reads PlayerNumber from Agent struct @+0xF4. No @error is set; invalid pointers simply fall through to False.
;                  Ranges include Nature Rituals (2870–2888, 4230–4239, 5711–5719, 5776), Binding Rituals (4209–4231, 5720, 5721,
;                  5723, 5853, 5854), and EVA + spirits (5848–5850).
; Related........: AddOns_GetIsMinion, AddOns_GetIsMinion_, AddOns_GetIsSpirit_, Agent_GetAgentPtr, Memory_Read
; ===============================================================================================================================
Func AddOns_GetIsSpirit($a_i_AgentID)
	$l_i_PlayerNumber = Memory_Read(Agent_GetAgentPtr($a_i_AgentID) + 0xF4, "short")
	Switch $l_i_PlayerNumber
		Case 2870 To 2888, 4230 To 4239, 5711 To 5719, 5776
			Return True
		Case 4209 To 4231, 5720, 5721, 5723, 5853, 5854
			Return True
		Case 5848 To 5850
			Return True
	EndSwitch
	Return False
EndFunc   ;==>AddOns_GetIsSpirit

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetIsSpirit_
; Description....: Pure check against a PlayerNumber (model ID) value to determine if it is a spirit.
; Syntax.........: AddOns_GetIsSpirit_ ( $a_i_PlayerNumber )
; Parameters.....: $a_i_PlayerNumber  - PlayerNumber/model ID to test.
; Return values..: Success - True  : ID is in known spirit ranges.
;                  Failure - False : ID not in spirit ranges.
; Remarks........: Use this when you already have the PlayerNumber; avoids memory reads. Mirrors the ranges used by AddOns_GetIsSpirit.
; Related........: AddOns_GetIsMinion, AddOns_GetIsMinion_, AddOns_GetIsSpirit, Agent_GetAgentPtr, Memory_Read
; ===============================================================================================================================
Func AddOns_GetIsSpirit_($a_i_PlayerNumber)
	Switch $a_i_PlayerNumber
		Case 2870 To 2888, 4230 To 4239, 5711 To 5719, 5776
			Return True
		Case 4209 To 4231, 5720, 5721, 5723, 5853, 5854
			Return True
		Case 5848 To 5850
			Return True
	EndSwitch
	Return False
EndFunc   ;==>AddOns_GetIsSpirit_

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetIsMinion
; Description....: Checks whether the given agent’s PlayerNumber (model ID) corresponds to a necromancer minion.
; Syntax.........: AddOns_GetIsMinion ( [$a_i_AgentID = -2] )
; Parameters.....: $a_i_AgentID  - AgentID to inspect (defaults to player with -2 per Agent_* helpers).
; Return values..: Success - True  : Agent’s PlayerNumber matches known minion IDs (bone minions, flesh golem, horrors, etc.).
;                  Failure - False : Not a minion or lookup failed (invalid agent pointer / unexpected ID).
; Remarks........: Reads PlayerNumber from Agent struct @+0xF4. No @error is set; invalid pointers simply fall through to False.
;                  Covered IDs: 2226–2228 (Bone Minions), 3962, 3963, 4205, 4206 (Corrupted Scale/Spore, Flesh Golem, Vampiric Horror),
;                  5709, 5710 (Shambling/Jagged Horror).
; Related........: AddOns_GetIsMinion_, AddOns_GetIsSpirit, AddOns_GetIsSpirit_, Agent_GetAgentPtr, Memory_Read
; ===============================================================================================================================
Func AddOns_GetIsMinion($a_i_AgentID = -2)
	$l_i_PlayerNumber = Memory_Read(Agent_GetAgentPtr($a_i_AgentID) + 0xF4, "short")
	Switch $l_i_PlayerNumber
		Case 2226 To 2228
			Return True
		Case 3962, 3963, 4205, 4206
			Return True
		Case 5709, 5710
			Return True
	EndSwitch
	Return False
EndFunc   ;==>AddOns_GetIsMinion

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetIsMinion_
; Description....: Pure check against a PlayerNumber (model ID) value to determine if it is a necromancer minion.
; Syntax.........: AddOns_GetIsMinion_ ( $a_i_PlayerNumber )
; Parameters.....: $a_i_PlayerNumber  - PlayerNumber/model ID to test.
; Return values..: Success - True  : ID matches known minion IDs.
;                  Failure - False : ID not in minion list.
; Remarks........: Use this when you already have the PlayerNumber; avoids memory reads. Mirrors the IDs used by AddOns_GetIsMinion.
; Related........: AddOns_GetIsMinion, AddOns_GetIsSpirit, AddOns_GetIsSpirit_, Agent_GetAgentPtr, Memory_Read
; ===============================================================================================================================
Func AddOns_GetIsMinion_($a_i_PlayerNumber)
	Switch $a_i_PlayerNumber
		Case 2226 To 2228
			Return True
		Case 3962, 3963, 4205, 4206
			Return True
		Case 5709, 5710
			Return True
	EndSwitch
	Return False
EndFunc   ;==>AddOns_GetIsMinion_
#EndRegion Agents

#Region PointerUpdates
; #GLOBALS – NULL SENTINELS# ====================================================================================================
; Standardized null constants for pointer and array values.
Global Const $GC_P_NULL = Ptr(0)
Global Const $GC_A_NULL[1] = [0]
; ===============================================================================================================================

; #GLOBALS – PLAYER POINTER# ====================================================================================================
; Current player’s agent pointer.
Global $g_p_Player = $GC_P_NULL
; ===============================================================================================================================

; #GLOBALS – PARTY POINTERS# ====================================================================================================
; Party-wide agent pointers and metadata.
Global $g_i_PartySize = 0
Global $g_ap_PartyArray = $GC_A_NULL
Global $g_p_PartyMember_1 = $GC_P_NULL
Global $g_p_PartyMember_2 = $GC_P_NULL
Global $g_p_PartyMember_3 = $GC_P_NULL
Global $g_p_PartyMember_4 = $GC_P_NULL
Global $g_p_PartyMember_5 = $GC_P_NULL
Global $g_p_PartyMember_6 = $GC_P_NULL
Global $g_p_PartyMember_7 = $GC_P_NULL
Global $g_p_PartyMember_8 = $GC_P_NULL
Global $g_p_PartyMember_9 = $GC_P_NULL
Global $g_p_PartyMember_10 = $GC_P_NULL
Global $g_p_PartyMember_11 = $GC_P_NULL
Global $g_p_PartyMember_12 = $GC_P_NULL
; ===============================================================================================================================

; #GLOBALS – HERO POINTERS# =====================================================================================================
; Owned hero pointers and count.
Global $g_i_HeroCnt = 0
Global $g_ap_HeroArray = $GC_A_NULL
Global $g_p_Hero_1 = $GC_P_NULL
Global $g_p_Hero_2 = $GC_P_NULL
Global $g_p_Hero_3 = $GC_P_NULL
Global $g_p_Hero_4 = $GC_P_NULL
Global $g_p_Hero_5 = $GC_P_NULL
Global $g_p_Hero_6 = $GC_P_NULL
Global $g_p_Hero_7 = $GC_P_NULL
; ===============================================================================================================================

; #GLOBALS – SKILLBAR POINTERS# ==================================================================================================
; Player’s and owned heroes’ skillbar structures.
Global $g_p_PlayerSkillbar = $GC_P_NULL
Global $g_p_HeroSkillbar_1 = $GC_P_NULL
Global $g_p_HeroSkillbar_2 = $GC_P_NULL
Global $g_p_HeroSkillbar_3 = $GC_P_NULL
Global $g_p_HeroSkillbar_4 = $GC_P_NULL
Global $g_p_HeroSkillbar_5 = $GC_P_NULL
Global $g_p_HeroSkillbar_6 = $GC_P_NULL
Global $g_p_HeroSkillbar_7 = $GC_P_NULL
; ===============================================================================================================================

; #GLOBALS – FOE POINTERS# ======================================================================================================
; Array for nearby foe pointers used by combat routines.
Global $g_ap_Foes = $GC_A_NULL
; ===============================================================================================================================

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_UpdatePartyPtrs
; Description....: Rebuilds all pointer-based globals for the current session:
;                  - Player pointer ($g_p_Player)
;                  - Party array [$count, ptr...] and mirrors (g_p_PartyMember_1..12)
;                  - Owned hero array [$count, ptr...] and mirrors (g_p_Hero_1..7) + $g_i_HeroCnt
;                  - Skillbar pointers for player/heroes (g_p_PlayerSkillbar + g_p_HeroSkillbar_1..7)
;                  - Resets $g_ap_Foes to an empty sentinel
; Syntax.........: AddOns_UpdatePartyPtrs ( )
; Parameters.....: None
; Return values..: Success - None (globals are updated in-place).
;                  Failure - None (function best-effort; invalid entries are skipped).
; Author.........: KleuTSchi
; Remarks........: - Reads Party / World / Skillbar tables, then resolves agent pointers:
;                    * World_GetWorldInfo("PlayerArray"/"PlayerArraySize"/"SkillbarArray"/"SkillbarArraySize")
;                    * Party_GetMyPartyInfo("Array*PartyMember"/"Array*PartyMemberSize")
;                  - The local player is detected via Agent_GetMyID(); its agent pointer becomes $g_p_Player and its
;                    skillbar pointer is assigned to g_p_Skillbar_1. Owned heroes follow as g_p_Skillbar_2..N.
;                  - Hero pointers are only resolved in explorable instances ($GC_I_MAP_TYPE_EXPLORABLE).
;                  - Numbered globals (PartyMember_1..12, Hero_1..7, Skillbar_1..8) are assigned via Assign() to mirror
;                    the arrays for quick direct access.
;                  - Function fully re-initializes all related globals each call (idempotent refresh).
; Related........: Agent_GetAgentPtr, Agent_GetMyID, World_GetWorldInfo, Party_GetMyPartyInfo, Memory_Read,
;                  Map_GetInstanceInfo
; ===============================================================================================================================
Func AddOns_UpdatePartyPtrs()
    Local $l_i_InstanceType = Map_GetInstanceInfo("Type")

    Local $l_p_WorldPlayerArray = World_GetWorldInfo("PlayerArray")
    Local $l_i_WorldPlayerCnt = World_GetWorldInfo("PlayerArraySize")

    Local $l_p_SkillbarArray = World_GetWorldInfo("SkillbarArray")
    Local $l_i_SkillbarCnt = World_GetWorldInfo("SkillbarArraySize")

    Local $l_i_PartyPlayerCnt = Party_GetMyPartyInfo("ArrayPlayerPartyMemberSize")
    Local $l_i_PartyHeroCnt = Party_GetMyPartyInfo("ArrayHeroPartyMemberSize")
    Local $l_i_PartyHenchmanCnt = Party_GetMyPartyInfo("ArrayHenchmanPartyMemberSize")

    Local $l_p_PartyPlayerArray = Party_GetMyPartyInfo("ArrayPlayerPartyMember")
    Local $l_p_PartyHeroArray, $l_p_PartyHenchmanArray
    If $l_i_PartyHeroCnt > 0 Then $l_p_PartyHeroArray = Party_GetMyPartyInfo("ArrayHeroPartyMember")
    If $l_i_PartyHenchmanCnt > 0 Then $l_p_PartyHenchmanArray = Party_GetMyPartyInfo("ArrayHenchmanPartyMember")

    ; Reset all existing ptr-related global variables
    $g_ap_Foes = $GC_A_NULL
    $g_ap_PartyArray = $GC_A_NULL
    $g_ap_HeroArray = $GC_A_NULL

    $g_p_Player = $GC_P_NULL
    $g_p_PlayerSkillbar = $GC_P_NULL
    
    For $i = 1 To 12
        Assign("g_p_PartyMember_" & $i, $GC_P_NULL)
    Next
    For $i = 1 To 7
        Assign("g_p_Hero_" & $i, $GC_P_NULL)
    Next
    For $i = 1 To 7
        Assign("g_p_HeroSkillbar_" & $i, $GC_P_NULL)
    Next

    ; Fetch player AgentID for later comparison
    Local $l_i_MyAgentID = Agent_GetMyID()

    ; Update $g_i_PartySize and resize $g_ap_PartyArray, size is final
    $g_i_PartySize = $l_i_PartyPlayerCnt + $l_i_PartyHeroCnt + $l_i_PartyHenchmanCnt
    ReDim $g_ap_PartyArray[$g_i_PartySize + 1]
    $g_ap_PartyArray[0] = $g_i_PartySize

    ; Loop through $l_p_PartyPlayerArray fetching PlayerNumber and AgentID for every player
    Local $l_i_PartyIdx = 0
    For $i = 0 To $l_i_PartyPlayerCnt - 1
        Local $l_p_CurrentPartyPlayerPtr = $l_p_PartyPlayerArray + ($i * $GC_I_STRIDE_PARTY_PLAYER_ARRAY)
        If Not $l_p_CurrentPartyPlayerPtr Then ContinueLoop

        Local $l_i_CurrentPlayerNumber = Memory_Read($l_p_CurrentPartyPlayerPtr, "long")
        If $l_i_CurrentPlayerNumber = 0 Then ContinueLoop

        Local $l_i_CurrentPlayerAgentID = 0
        For $j = 1 To $l_i_WorldPlayerCnt - 1
            Local $l_p_WorldPlayerPtr = $l_p_WorldPlayerArray + ($j * $GC_I_STRIDE_WORLD_PLAYER_ARRAY)
            If Not $l_p_WorldPlayerPtr Then ContinueLoop

            Local $l_i_WorldPlayerNumber = Memory_Read($l_p_WorldPlayerPtr + $GC_I_OFFSET_PLAYER_PLAYERNUMBER, "long")
            If $l_i_WorldPlayerNumber = $l_i_CurrentPlayerNumber Then
                $l_i_CurrentPlayerAgentID = Memory_Read($l_p_WorldPlayerPtr, "long")
                ExitLoop
            EndIf
        Next
        If $l_i_CurrentPlayerAgentID = 0 Then ContinueLoop

        Local $l_p_CurrentAgentPtr = Agent_GetAgentPtr($l_i_CurrentPlayerAgentID)
        If $l_p_CurrentAgentPtr = 0 Then ContinueLoop

        ; Assign PlayerPtr to global variable
        $l_i_PartyIdx += 1
        $g_ap_PartyArray[$l_i_PartyIdx] = $l_p_CurrentAgentPtr
        Assign("g_p_PartyMember_" & $l_i_PartyIdx, $l_p_CurrentAgentPtr)

        ; Path A: Current player is NOT "me"
        If $l_i_CurrentPlayerAgentID <> $l_i_MyAgentID Then
            ; Loop through $l_p_PartyHeroArray when present, fetching OwnerPlayerNumber and AgentID for every hero
            If $l_i_PartyHeroCnt > 0 Then               
                For $l_i_Height = 0 To $l_i_PartyHeroCnt - 1
                    Local $l_p_CurrentHeroPtr = $l_p_PartyHeroArray + ($l_i_Height * $GC_I_STRIDE_PARTY_HERO_ARRAY)
                    If Not $l_p_CurrentHeroPtr Then ContinueLoop

                    DllCall($g_h_Kernel32, "bool", "ReadProcessMemory", _
                        "handle", $g_h_GWProcess, _
                        "ptr", $l_p_CurrentHeroPtr, _
                        "struct*", $g_d_HeroOwnerStruct, _
                        "ulong_ptr", $g_i_HeroOwnerStructSize, _
                        "ulong_ptr*", 0 _
                    )
                    Local $l_i_HeroOwnerPlayerNumber = DllStructGetData($g_d_HeroOwnerStruct, "owner")
                    Local $l_i_HeroAgentID = DllStructGetData($g_d_HeroOwnerStruct, "agentID")

                    If $l_i_HeroOwnerPlayerNumber <> $l_i_CurrentPlayerNumber Or $l_i_HeroAgentID = 0 Then ContinueLoop

                    ; Assign HeroPtr only in explorable area
                    $l_i_PartyIdx += 1
                    If $l_i_InstanceType = $GC_I_MAP_TYPE_EXPLORABLE Then
                        Local $l_p_HeroAgentPtr = Agent_GetAgentPtr($l_i_HeroAgentID)
                        If $l_p_HeroAgentPtr Then
                            $g_ap_PartyArray[$l_i_PartyIdx] = $l_p_HeroAgentPtr
                            Assign("g_p_PartyMember_" & $l_i_PartyIdx, $l_p_HeroAgentPtr)
                        EndIf
                    EndIf
                Next
            EndIf
        ; Path B: Current player is "me"
        Else
            $g_p_Player = $l_p_CurrentAgentPtr

            ; Loop through $l_p_SkillbarArray to find player's SkillbarPtr
            For $k = 0 To $l_i_SkillbarCnt - 1
                Local $l_p_PlayerSkillbarPtr = $l_p_SkillbarArray + ($k * $GC_I_STRIDE_SKILLBAR_ARRAY)
                If Not $l_p_PlayerSkillbarPtr Then ContinueLoop
                
                ; Assign player SkillbarPtr once found
                Local $l_i_PlayerSkillbarAgentID = Memory_Read($l_p_PlayerSkillbarPtr, "dword")
                If $l_i_PlayerSkillbarAgentID = $l_i_MyAgentID Then
                    $g_p_PlayerSkillbar = $l_p_PlayerSkillbarPtr
                    ExitLoop
                EndIf
            Next

            Local $l_i_HeroIdx = 0
            ; Loop through $l_p_PartyHeroArray when present, fetching OwnerPlayerNumber and AgentID for every hero
            If $l_i_PartyHeroCnt > 0 Then
                ; Resize $g_ap_HeroArray to its temporary limit
                ReDim $g_ap_HeroArray[$l_i_PartyHeroCnt + 1]
                For $l_i_Height = 0 To $l_i_PartyHeroCnt - 1
                    Local $l_p_CurrentHeroPtr = $l_p_PartyHeroArray + ($l_i_Height * $GC_I_STRIDE_PARTY_HERO_ARRAY)
                    If Not $l_p_CurrentHeroPtr Then ContinueLoop

                    DllCall($g_h_Kernel32, "bool", "ReadProcessMemory", _
                        "handle", $g_h_GWProcess, _
                        "ptr", $l_p_CurrentHeroPtr, _
                        "struct*", $g_d_HeroOwnerStruct, _
                        "ulong_ptr", $g_i_HeroOwnerStructSize, _
                        "ulong_ptr*", 0 _
                    )
                    Local $l_i_HeroOwnerPlayerNumber = DllStructGetData($g_d_HeroOwnerStruct, "owner")
                    Local $l_i_HeroAgentID = DllStructGetData($g_d_HeroOwnerStruct, "agentID")
                    
                    If $l_i_HeroOwnerPlayerNumber <> $l_i_CurrentPlayerNumber Or $l_i_HeroAgentID = 0 Then ContinueLoop

                    ; Assign HeroPtr only in explorable area
                    $l_i_PartyIdx += 1
                    $l_i_HeroIdx += 1

                    If $l_i_InstanceType = $GC_I_MAP_TYPE_EXPLORABLE Then
                        Local $l_p_HeroAgentPtr = Agent_GetAgentPtr($l_i_HeroAgentID)
                        If $l_p_HeroAgentPtr Then
                            $g_ap_PartyArray[$l_i_PartyIdx] = $l_p_HeroAgentPtr
                            $g_ap_HeroArray[$l_i_HeroIdx] = $l_p_HeroAgentPtr
                            Assign("g_p_PartyMember_" & $l_i_PartyIdx, $l_p_HeroAgentPtr)
                            Assign("g_p_Hero_" & $l_i_HeroIdx, $l_p_HeroAgentPtr)
                        EndIf
                    EndIf

                    ; Loop through $l_p_SkillbarArray to find hero's SkillbarPtr
                    For $m = 0 To $l_i_SkillbarCnt - 1
                        Local $l_p_HeroSkillbarPtr = $l_p_SkillbarArray + ($m * $GC_I_STRIDE_SKILLBAR_ARRAY)
                        If Not $l_p_HeroSkillbarPtr Then ContinueLoop
                        
                        ; Assign hero SkillbarPtr once found
                        Local $l_i_HeroSkillbarAgentID = Memory_Read($l_p_HeroSkillbarPtr, "dword")
                        If $l_i_HeroSkillbarAgentID = $l_i_HeroAgentID Then
                            Assign("g_p_HeroSkillbar_" & $l_i_HeroIdx, $l_p_HeroSkillbarPtr)
                            ExitLoop
                        EndIf
                    Next
                Next
                ; Update $g_i_HeroCnt and resize $g_ap_HeroArray to its final size
                $g_i_HeroCnt = $l_i_HeroIdx
                ReDim $g_ap_HeroArray[$g_i_HeroCnt + 1]
                $g_ap_HeroArray[0] = $g_i_HeroCnt
            EndIf
        EndIf
    Next

    ; Loop through $l_p_PartyHenchmanArray when present, fetching AgentID for every henchman
    If $l_i_PartyHenchmanCnt > 0 Then
        For $n = 0 To $l_i_PartyHenchmanCnt - 1
            Local $l_p_CurrentPartyHenchmanPtr = $l_p_PartyHenchmanArray + ($n * $GC_I_STRIDE_PARTY_HENCHMAN_ARRAY)
            If Not $l_p_CurrentPartyHenchmanPtr Then ContinueLoop

            Local $l_i_HenchmanAgentID = Memory_Read($l_p_CurrentPartyHenchmanPtr, "long")
            If $l_i_HenchmanAgentID = 0 Then ContinueLoop

            ; Assign HenchmanPtr
            $l_i_PartyIdx += 1
            Local $l_p_HenchmanAgentPtr = Agent_GetAgentPtr($l_i_HenchmanAgentID)
            If $l_p_HenchmanAgentPtr Then
                $g_ap_PartyArray[$l_i_PartyIdx] = $l_p_HenchmanAgentPtr
                Assign("g_p_PartyMember_" & $l_i_PartyIdx, $l_p_HenchmanAgentPtr)
            EndIf
        Next
    EndIf
EndFunc   ;==>AddOns_UpdatePartyPtrs

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetSkillbarPtr
; Description....: Returns the Skillbar pointer for the given HeroNumber; exposes the matched AgentID via @extended if found.
; Syntax.........: AddOns_GetSkillbarPtr ( [$a_i_HeroNumber = 0] )
; Parameters.....: $a_i_HeroNumber - Int : 0 = player; 1..n = hero index in your party.
; Return values..: Success - Ptr to the skillbar.
;                  Failure - 0 and @error set (1=invalid skillbar ptr, 2=hero not found).
; Remarks........: Uses each skillbar’s AgentID to check for a respective hero number. Pass 0 to get the player’s own skillbar.
; Related........: AddOns_GetHeroNumber, AddOns_GetSkillbarPtrArray, Memory_Read, World_GetWorldInfo
; ===============================================================================================================================
Func AddOns_GetSkillbarPtr($a_i_HeroNumber = 0)
    Local $l_p_SkillbarArray = World_GetWorldInfo("SkillbarArray")
    Local $l_i_SkillbarArraySize = World_GetWorldInfo("SkillbarArraySize")

    If Not $l_p_SkillbarArray Then Return SetError(1, 0, 0)

    For $i = 0 To $l_i_SkillbarArraySize - 1
        Local $l_p_SkillbarPtr = $l_p_SkillbarArray + ($i * $GC_I_STRIDE_SKILLBAR_ARRAY)
        If Not $l_p_SkillbarPtr Then ContinueLoop

        Local $l_i_AgentID = Memory_Read($l_p_SkillbarPtr, "long")
        Local $l_i_HeroNumber = AddOns_GetHeroNumber($l_i_AgentID)
        If $l_i_HeroNumber = $a_i_HeroNumber Then Return SetExtended($l_i_AgentID, $l_p_SkillbarPtr)
    Next

    Return SetError(2, 0, 0)
EndFunc   ;==>AddOns_GetSkillbarPtr

; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GetSkillbarPtrArray
; Description....: Returns an Nx2 array of [AgentID, SkillbarPtr] for all entries in the skillbar array (debug helper).
; Syntax.........: AddOns_GetSkillbarPtrArray ( )
; Parameters.....: None
; Return values..: Success - Nx2 array: [i][0] = AgentID, [i][1] = SkillbarPtr.
;                  Failure - Zero-length array if the skillbar array is unavailable.
; Remarks........: Array is sized using World_GetWorldInfo("SkillbarArraySize"); entries may be 0 if not populated.
; Related........: AddOns_GetSkillbarPtr, Memory_Read, World_GetWorldInfo
; ===============================================================================================================================
Func AddOns_GetSkillbarPtrArray()
    Local $l_p_SkillbarArray = World_GetWorldInfo("SkillbarArray")
    Local $l_i_SkillbarArraySize = World_GetWorldInfo("SkillbarArraySize")
    Local $l_ap_SkillbarPtrs[$l_i_SkillbarArraySize][2]

    If Not $l_p_SkillbarArray Then Return $l_ap_SkillbarPtrs

    For $i = 0 To $l_i_SkillbarArraySize - 1
        Local $l_p_SkillbarPtr = $l_p_SkillbarArray + ($i * $GC_I_STRIDE_SKILLBAR_ARRAY)
        If Not $l_p_SkillbarPtr Then ContinueLoop

        Local $l_i_AgentID = Memory_Read($l_p_SkillbarPtr, "long")

        $l_ap_SkillbarPtrs[$i][0] = $l_i_AgentID
        $l_ap_SkillbarPtrs[$i][1] = $l_p_SkillbarPtr
    Next

    Return $l_ap_SkillbarPtrs
EndFunc   ;==>AddOns_GetSkillbarPtrArray
#EndRegion PointerUpdates

#Region GWProcess
; #FUNCTION# ====================================================================================================================
; Name...........: AddOns_GWRunning
; Description....: Lightweight liveness check for the Guild Wars client. Verifies the GW process is
;                  present and that the client reports no error.
; Syntax.........: AddOns_GWRunning ( )
; Parameters.....: None
; Return values..: Success - True  : Process exists AND Core_GetStatusError() == 0.
;                  Failure - False : Process not found OR Core_GetStatusError() != 0.
; Remarks........: Intended for frequent heartbeat polling. Does not throw or set @error.
; Related........: AddOns_Out, Core_GetStatusError, ProcessExists
; ===============================================================================================================================
Func AddOns_GWRunning()
	If Not ProcessExists($g_i_GWProcessId) Then Return False
	If Core_GetStatusError() Then Return False
	Return True
EndFunc
#EndRegion GWProcess
#Region TradeGuest
; GH Guest Inv: when the trade routine starts, invite the character set in the hub (Config\supply.ini [Trade] GuildGuest)
; to the guild as a guest. Empty name = off.
Func AddOns_InviteTradeGuest()
	Local $l_s_Name = StringStripWS(IniRead(Supply_ConfigPath(), "Trade", "GuildGuest", ""), 7)
	If $l_s_Name = "" Then Return False
	If StringLen($l_s_Name) > 19 Or StringRegExp($l_s_Name, "[^A-Za-z' -]") Then
		AddOns_Out("[WARN] GH Guest Inv name '" & $l_s_Name & "' is not a valid character name; no invite sent")
		Return False
	EndIf
	Guild_InviteGuest($l_s_Name)
	Sleep(250 + Other_GetPing())
	AddOns_Out("[INFO] Invited " & $l_s_Name & " to the guild as a guest")
	Return True
EndFunc   ;==>AddOns_InviteTradeGuest
#EndRegion TradeGuest

#Region StoreNotify
; #STORE NOTIFY# ================================================================================================================
; Reports every item the Ministerial farm moves into Xunlai storage to a Discord channel through a webhook.
;   * The webhook URL is read from Config\discord.ini:  [Discord] StoredItemsWebhook=https://discord.com/api/webhooks/...
;   * Each stored item is appended to Log\discord_<character>.queue (one JSON-escaped message per line), then the queue is
;     flushed after every deposit batch. Messages that fail to send (no URL yet, network error, rate limit) stay queued
;     and go out on a later flush, so every item is eventually posted.
;   * Log\stored_items_<character>.log keeps a plain-text history including the raw mod struct.
; ===============================================================================================================================
Global Const $GC_S_STORENOTIFY_INI = @ScriptDir & "\Config\discord.ini"
Global Const $GC_I_STORENOTIFY_MAX_MESSAGE = 1900
Global $g_i_StoreNotify_ComError = 0
Global $g_o_StoreNotify_ComHandler = ObjEvent("AutoIt.Error", "StoreNotify_ComError")

; COM error handler: without one a failed WinHttp call (no network, timeout) would end the script.
Func StoreNotify_ComError($a_o_Error)
	$g_i_StoreNotify_ComError = $a_o_Error.number
	If $g_i_StoreNotify_ComError = 0 Then $g_i_StoreNotify_ComError = -1
EndFunc   ;==>StoreNotify_ComError

; Notifications are on for the Ministerial farm only.
Func StoreNotify_Enabled()
	Return Farm_Name() = "Ministerial"
EndFunc   ;==>StoreNotify_Enabled

Func StoreNotify_FileKey()
	Return StringRegExpReplace(Supply_CharacterName(), "[^A-Za-z0-9 _-]", "_")
EndFunc   ;==>StoreNotify_FileKey

Func StoreNotify_QueuePath()
	Return @ScriptDir & "\Log\discord_" & StoreNotify_FileKey() & ".queue"
EndFunc   ;==>StoreNotify_QueuePath

Func StoreNotify_AttributeName($a_i_Attribute)
	Local Static $s_as_Names[45] = ["Fast Casting", "Illusion Magic", "Domination Magic", "Inspiration Magic", "Blood Magic", _
		"Death Magic", "Soul Reaping", "Curses", "Air Magic", "Earth Magic", "Fire Magic", "Water Magic", "Energy Storage", _
		"Healing Prayers", "Smiting Prayers", "Protection Prayers", "Divine Favor", "Strength", "Axe Mastery", "Hammer Mastery", _
		"Swordsmanship", "Tactics", "Beast Mastery", "Expertise", "Wilderness Survival", "Marksmanship", "", "", "", _
		"Dagger Mastery", "Deadly Arts", "Shadow Arts", "Communing", "Restoration Magic", "Channeling Magic", "Critical Strikes", _
		"Spawning Power", "Spear Mastery", "Command", "Motivation", "Leadership", "Scythe Mastery", "Wind Prayers", _
		"Earth Prayers", "Mysticism"]
	If $a_i_Attribute >= 0 And $a_i_Attribute < UBound($s_as_Names) And $s_as_Names[$a_i_Attribute] <> "" Then Return $s_as_Names[$a_i_Attribute]
	Return "attribute " & $a_i_Attribute
EndFunc   ;==>StoreNotify_AttributeName

Func StoreNotify_SpeciesName($a_i_Species)
	Local Static $s_as_Names[11] = ["Undead", "Charr", "Trolls", "Plants", "Skeletons", "Giants", "Dwarves", "Tengu", "Demons", "Dragons", "Ogres"]
	If $a_i_Species >= 0 And $a_i_Species < UBound($s_as_Names) Then Return $s_as_Names[$a_i_Species]
	Return "species " & $a_i_Species
EndFunc   ;==>StoreNotify_SpeciesName

Func StoreNotify_DamageTypeName($a_i_Type)
	Switch $a_i_Type
		Case 0
			Return "Blunt"
		Case 1
			Return "Piercing"
		Case 2
			Return "Slashing"
		Case 3
			Return "Cold"
		Case 4
			Return "Lightning"
		Case 5
			Return "Fire"
		Case 6
			Return "Chaos"
		Case 7
			Return "Dark"
		Case 8
			Return "Holy"
		Case 11
			Return "Earth"
	EndSwitch
	Return "damage type " & $a_i_Type
EndFunc   ;==>StoreNotify_DamageTypeName

Func StoreNotify_ConditionName($a_i_SkillID)
	Switch $a_i_SkillID
		Case 478
			Return "Bleeding"
		Case 479
			Return "Blindness"
		Case 480
			Return "Burning"
		Case 481
			Return "Crippled"
		Case 482
			Return "Deep Wound"
		Case 483
			Return "Disease"
		Case 484
			Return "Poison"
		Case 485
			Return "Dazed"
		Case 486
			Return "Weakness"
	EndSwitch
	Return "condition " & $a_i_SkillID
EndFunc   ;==>StoreNotify_ConditionName

Func StoreNotify_RarityName($a_i_Rarity)
	Switch $a_i_Rarity
		Case $GC_I_RARITY_WHITE
			Return "White"
		Case $GC_I_RARITY_BLUE
			Return "Blue"
		Case $GC_I_RARITY_PURPLE
			Return "Purple"
		Case $GC_I_RARITY_GOLD
			Return "Gold"
		Case $GC_I_RARITY_GREEN
			Return "Green"
	EndSwitch
	Return ""
EndFunc   ;==>StoreNotify_RarityName

Func StoreNotify_TypeName($a_i_Type)
	Switch $a_i_Type
		Case $GC_I_TYPE_AXE
			Return "Axe"
		Case $GC_I_TYPE_BOW
			Return "Bow"
		Case $GC_I_TYPE_OFFHAND
			Return "Focus Item"
		Case $GC_I_TYPE_HAMMER
			Return "Hammer"
		Case $GC_I_TYPE_WAND
			Return "Wand"
		Case $GC_I_TYPE_SHIELD
			Return "Shield"
		Case $GC_I_TYPE_STAFF
			Return "Staff"
		Case $GC_I_TYPE_SWORD
			Return "Sword"
		Case $GC_I_TYPE_DAGGERS
			Return "Daggers"
		Case $GC_I_TYPE_SCYTHE
			Return "Scythe"
		Case $GC_I_TYPE_SPEAR
			Return "Spear"
	EndSwitch
	Return ""
EndFunc   ;==>StoreNotify_TypeName

; Decodes the item's mod struct into readable lines. Each 4-byte entry reads as "AABBIIII" in the hex string:
; AA and BB are the two arguments, IIII the mod identifier (same layout Item_GetItemReq / ItemFilter use).
; $a_s_Stat receives the base stat line ("Armor 16 (Requires 9 Tactics)"); unrecognised entries go to $a_s_Unknown.
Func StoreNotify_DescribeMods($a_s_ModStruct, ByRef $a_s_Stat, ByRef $a_s_Unknown)
	Local $l_s_Lines = "", $l_s_Base = "", $l_s_Req = ""
	Local $l_m_Seen[]
	Local $l_s_Struct = StringUpper($a_s_ModStruct)
	For $i = 0 To Int(StringLen($l_s_Struct) / 8) - 1
		Local $l_s_Chunk = StringMid($l_s_Struct, $i * 8 + 1, 8)
		Local $l_i_A = Dec(StringMid($l_s_Chunk, 1, 2))
		Local $l_i_B = Dec(StringMid($l_s_Chunk, 3, 2))
		Local $l_s_Text = ""
		Switch StringMid($l_s_Chunk, 5, 4)
			Case "9827"
				$l_s_Req = "Requires " & $l_i_A & " " & StoreNotify_AttributeName($l_i_B)
			Case "A8A7"
				$l_s_Base = "Damage " & $l_i_A & "-" & $l_i_B
			Case "B8A7"
				$l_s_Base = "Armor " & $l_i_B
			Case "C867"
				$l_s_Base = "Energy +" & $l_i_B
			Case "4823"
				$l_s_Text = "Health +" & $l_i_B
			Case "6823"
				$l_s_Text = "Health +" & $l_i_B & " (while Enchanted)"
			Case "7823"
				$l_s_Text = "Health +" & $l_i_B & " (while Hexed)"
			Case "8823"
				$l_s_Text = "Health +" & $l_i_B & " (while in a Stance)"
			Case "4821"
				$l_s_Text = "Armor +" & $l_i_A & " (vs. " & StoreNotify_SpeciesName($l_i_B) & ")"
			Case "1821"
				$l_s_Text = "Armor +" & $l_i_A & " (vs. " & StoreNotify_DamageTypeName($l_i_B) & " damage)"
			Case "7824"
				$l_s_Text = "Reduces " & StoreNotify_ConditionName($l_i_B * 256 + $l_i_A) & " duration on you by 20%"
			Case "9820"
				$l_s_Text = "Received physical damage -" & $l_i_A & " (while Hexed)"
			Case "A820"
				$l_s_Text = "Received physical damage -" & $l_i_A & " (while in a Stance)"
			Case "8820"
				$l_s_Text = "Received physical damage -" & $l_i_A & " (while Enchanted)"
			Case "7820"
				$l_s_Text = "Received physical damage -" & $l_i_A & " (Chance: " & $l_i_B & "%)"
			Case "1824"
				$l_s_Text = StoreNotify_AttributeName($l_i_B) & " +1 (" & $l_i_A & "% chance while using skills)"
			Case "1820"
				$l_s_Text = "Armor -" & $l_i_A & " (while attacking)"
			Case "B820"
				$l_s_Text = "Energy -" & $l_i_A
			Case "E820"
				$l_s_Text = "Health regeneration -" & $l_i_A
			Case "C820"
				$l_s_Text = "Energy regeneration -" & $l_i_A
			Case "3822"
				$l_s_Text = "Damage +" & $l_i_A & "%"
			Case "7822"
				$l_s_Text = "Damage +" & $l_i_A & "% (while Health is above " & $l_i_B & "%)"
			Case "6822"
				$l_s_Text = "Damage +" & $l_i_A & "% (while Enchanted)"
			Case "A822"
				$l_s_Text = "Damage +" & $l_i_A & "% (while in a Stance)"
			Case "0822"
				$l_s_Text = "Halves casting time of spells (Chance: " & $l_i_B & "%)"
			Case "1822"
				$l_s_Text = "Halves casting time of " & StoreNotify_AttributeName($l_i_A) & " spells (Chance: " & $l_i_B & "%)"
			Case "A823"
				$l_s_Text = "Halves skill recharge of spells (Chance: " & $l_i_B & "%)"
			Case "9823"
				$l_s_Text = "Halves skill recharge of " & StoreNotify_AttributeName($l_i_A) & " spells (Chance: " & $l_i_B & "%)"
			Case "0823"
				$l_s_Text = "Energy +" & $l_i_A & " (while Health is above " & $l_i_B & "%)"
			Case "F822"
				$l_s_Text = "Energy +" & $l_i_A & " (while Enchanted)"
			Case "D822"
				$l_s_Text = "Energy +" & $l_i_A
			Case Else
				$a_s_Unknown &= ($a_s_Unknown = "" ? "" : " ") & $l_s_Chunk
		EndSwitch
		If $l_s_Text <> "" And Not MapExists($l_m_Seen, $l_s_Text) Then
			$l_m_Seen[$l_s_Text] = True
			$l_s_Lines &= $l_s_Text & @LF
		EndIf
	Next
	$a_s_Stat = $l_s_Base
	If $l_s_Req <> "" Then $a_s_Stat &= ($a_s_Stat = "" ? "" : " ") & "(" & $l_s_Req & ")"
	Return $l_s_Lines
EndFunc   ;==>StoreNotify_DescribeMods

Func StoreNotify_CleanName($a_s_Name)
	Return StringStripWS(StringRegExpReplace($a_s_Name, "<[^>]*>", ""), 7)
EndFunc   ;==>StoreNotify_CleanName

; Builds the Discord message for an item that is about to be stored. Call it BEFORE moving the item: a stack that merges
; into an existing storage stack stops existing afterwards. Returns "" when notifications are off.
Func StoreNotify_Describe($a_p_Item, $a_i_Quantity = -1)
	If $a_p_Item = 0 Or Not StoreNotify_Enabled() Then Return ""

	Local $l_i_Type = Item_GetItemInfoByPtr($a_p_Item, "ItemType")
	Local $l_i_ModelID = Item_GetItemInfoByPtr($a_p_Item, "ModelID")
	; Basic materials are only parked in storage to free bag space: no post, no history.
	Switch $l_i_ModelID
		Case $GC_I_MODELID_BONES, $GC_I_MODELID_DUST, $GC_I_MODELID_FEATHERS, $GC_I_MODELID_PLANT_FIBRES, $GC_I_MODELID_IRON
			Return ""
	EndSwitch
	If $a_i_Quantity < 0 Then $a_i_Quantity = Item_GetItemInfoByPtr($a_p_Item, "Quantity")
	Local $l_s_Full = StoreNotify_CleanName(Item_GetItemInfoByPtr($a_p_Item, "CompleteName"))
	Local $l_s_Skin = StoreNotify_CleanName(Item_GetItemInfoByPtr($a_p_Item, "Name"))
	If $l_s_Full = "" Then $l_s_Full = $l_s_Skin
	If $l_s_Full = "" Then $l_s_Full = "Item model " & $l_i_ModelID
	; Stack names already carry their count ("250 Bones"); strip it so the quantity is not shown twice.
	If $a_i_Quantity > 1 Then $l_s_Full = StringRegExpReplace($l_s_Full, "^\d+\s+", "")

	Local $l_s_Rarity = StoreNotify_RarityName(Item_GetItemInfoByPtr($a_p_Item, "Rarity"))
	Local $l_s_TypeName = StoreNotify_TypeName($l_i_Type)
	Local $l_s_Kind = StringStripWS($l_s_Rarity & " " & $l_s_TypeName, 3)

	Local $l_s_Msg = "**" & ($a_i_Quantity > 1 ? $a_i_Quantity & "x " : "") & $l_s_Full & "**"
	If $l_s_Kind <> "" And $l_s_TypeName <> "" Then $l_s_Msg &= " - " & $l_s_Kind
	$l_s_Msg &= @LF & "Stored by " & Supply_CharacterName() & " at " & @YEAR & "-" & @MON & "-" & @MDAY & " " & @HOUR & ":" & @MIN

	Local $l_s_ModStruct = ""
	If $l_s_TypeName <> "" Then
		$l_s_ModStruct = StringTrimLeft(String(Item_GetModStruct(Ptr($a_p_Item))), 2)
		Local $l_s_Stat = "", $l_s_Unknown = ""
		Local $l_s_Mods = StoreNotify_DescribeMods($l_s_ModStruct, $l_s_Stat, $l_s_Unknown)
		If $l_s_Skin <> "" And $l_s_Skin <> $l_s_Full Then $l_s_Msg &= @LF & "Skin: " & $l_s_Skin
		If $l_s_Stat <> "" Then $l_s_Msg &= @LF & $l_s_Stat
		If $l_s_Mods <> "" Then $l_s_Msg &= @LF & StringTrimRight($l_s_Mods, 1)
		If $l_s_Unknown <> "" Then $l_s_Msg &= @LF & "-# other mod codes: " & $l_s_Unknown
	EndIf

	If StringLen($l_s_Msg) > 1500 Then $l_s_Msg = StringLeft($l_s_Msg, 1497) & "..."

	; The raw model/modstruct line rides along after a record separator; StoreNotify_Queue writes it to the history only.
	Local $l_s_Out = $l_s_Msg & Chr(30) & "model " & $l_i_ModelID & " modstruct " & $l_s_ModStruct
	; Items Discord may delete carry their record as a third part: model, mod struct, quantity, name.
	If StoreNotify_Deletable($l_i_ModelID, $l_s_Full) Then $l_s_Out &= Chr(30) & $l_i_ModelID & Chr(31) & $l_s_ModStruct & Chr(31) & $a_i_Quantity & Chr(31) & ($a_i_Quantity > 1 ? $a_i_Quantity & "x " : "") & $l_s_Full
	Return $l_s_Out
EndFunc   ;==>StoreNotify_Describe

; Plain-text history next to the bot logs, written only once the item really landed in storage.
Func StoreNotify_History($a_s_Msg, $a_s_Raw)
	Local $l_h_File = FileOpen(@ScriptDir & "\Log\stored_items_" & StoreNotify_FileKey() & ".log", $FO_APPEND + $FO_CREATEPATH + $FO_UTF8_NOBOM)
	If $l_h_File = -1 Then Return
	FileWrite($l_h_File, StringReplace($a_s_Msg, @LF, @CRLF) & @CRLF & $a_s_Raw & @CRLF & @CRLF)
	FileClose($l_h_File)
EndFunc   ;==>StoreNotify_History

; Queues a message built by StoreNotify_Describe once the item really landed in storage.
Func StoreNotify_Queue($a_s_Msg)
	If $a_s_Msg = "" Then Return
	Local $l_as_Parts = StringSplit($a_s_Msg, Chr(30), 2) ; 2 = $STR_NOCOUNT
	$a_s_Msg = $l_as_Parts[0]
	StoreNotify_History($a_s_Msg, (UBound($l_as_Parts) > 1 ? $l_as_Parts[1] : ""))
	Local $l_s_ID = ""
	If UBound($l_as_Parts) > 2 Then $l_s_ID = StoreNotify_AddDeletable($l_as_Parts[2])
	StoreNotify_QueueLine(StoreNotify_JsonEscape($a_s_Msg), $l_s_ID)
EndFunc   ;==>StoreNotify_Queue

; Appends one escaped message to the queue; with an id it is posted on its own with a Delete button.
Func StoreNotify_QueueLine($a_s_Escaped, $a_s_ID = "")
	Local $l_h_File = FileOpen(StoreNotify_QueuePath(), $FO_APPEND + $FO_CREATEPATH + $FO_UTF8_NOBOM)
	If $l_h_File = -1 Then Return
	FileWrite($l_h_File, ($a_s_ID = "" ? "" : "@del " & $a_s_ID & " ") & $a_s_Escaped & @CRLF)
	FileClose($l_h_File)
EndFunc   ;==>StoreNotify_QueueLine

; JSON string escaping; everything outside printable ASCII becomes \uXXXX so the request body is pure ASCII.
Func StoreNotify_JsonEscape($a_s_Text)
	Local $l_s_Out = ""
	For $i = 1 To StringLen($a_s_Text)
		Local $l_s_Char = StringMid($a_s_Text, $i, 1)
		Local $l_i_Code = AscW($l_s_Char)
		Switch $l_i_Code
			Case 34
				$l_s_Out &= '\"'
			Case 92
				$l_s_Out &= '\\'
			Case 10
				$l_s_Out &= '\n'
			Case 9
				$l_s_Out &= '\t'
			Case 0 To 31
				; drop other control characters (including CR)
			Case 32 To 126
				$l_s_Out &= $l_s_Char
			Case Else
				$l_s_Out &= '\u' & Hex($l_i_Code, 4)
		EndSwitch
	Next
	Return $l_s_Out
EndFunc   ;==>StoreNotify_JsonEscape

; Returns the HTTP status code, or 0 when the request could not be made.
Func StoreNotify_Post($a_s_Url, $a_s_Body)
	$g_i_StoreNotify_ComError = 0
	Local $l_o_Http = ObjCreate("WinHttp.WinHttpRequest.5.1")
	If Not IsObj($l_o_Http) Then Return 0
	$l_o_Http.SetTimeouts(5000, 5000, 10000, 10000)
	$l_o_Http.Open("POST", $a_s_Url, False)
	$l_o_Http.SetRequestHeader("Content-Type", "application/json")
	$l_o_Http.Send($a_s_Body)
	If $g_i_StoreNotify_ComError <> 0 Then Return 0
	Local $l_i_Status = $l_o_Http.Status
	If $g_i_StoreNotify_ComError <> 0 Then Return 0
	Return Int($l_i_Status)
EndFunc   ;==>StoreNotify_Post

; Sends queued messages, packing several items into one Discord message (max ~1900 characters). Stops at the first
; failure and keeps the rest queued for the next flush. Returns the number of items sent.
Func StoreNotify_Flush()
	Local $l_s_Path = StoreNotify_QueuePath()
	If Not FileExists($l_s_Path) Then Return 0
	Local $l_s_Url = StringStripWS(IniRead($GC_S_STORENOTIFY_INI, "Discord", "StoredItemsWebhook", ""), 3)
	If Not StringRegExp($l_s_Url, "^https://(\w+\.)?discord(app)?\.com/api/webhooks/") Then Return 0

	Local $l_as_Lines = FileReadToArray($l_s_Path)
	If @error Then
		FileDelete($l_s_Path)
		Return 0
	EndIf

	Local $l_i_Total = UBound($l_as_Lines), $l_i_Next = 0, $l_i_Sent = 0
	While $l_i_Next < $l_i_Total
		Local $l_s_Content = "", $l_i_End = $l_i_Next, $l_i_Count = 0, $l_s_DeleteID = ""
		While $l_i_End < $l_i_Total
			Local $l_s_Entry = StringStripWS($l_as_Lines[$l_i_End], 3)
			If $l_s_Entry = "" Then
				$l_i_End += 1
				ContinueLoop
			EndIf
			; An item with a Delete button is posted on its own: the button belongs to exactly one item.
			If StringLeft($l_s_Entry, 5) = "@del " Then
				If $l_s_Content <> "" Then ExitLoop
				$l_s_DeleteID = StringMid($l_s_Entry, 6, 8)
				$l_s_Content = StringTrimLeft($l_s_Entry, 14)
				$l_i_Count = 1
				$l_i_End += 1
				ExitLoop
			EndIf
			Local $l_s_Joined = ($l_s_Content = "" ? $l_s_Entry : $l_s_Content & "\n\n" & $l_s_Entry)
			If $l_s_Content <> "" And StringLen($l_s_Joined) > $GC_I_STORENOTIFY_MAX_MESSAGE Then ExitLoop
			$l_s_Content = $l_s_Joined
			$l_i_Count += 1
			$l_i_End += 1
		WEnd
		If $l_s_Content = "" Then
			$l_i_Next = $l_i_End
			ExitLoop
		EndIf

		Local $l_s_Body = '{"username":"Encounter Hub","content":"' & $l_s_Content & '","allowed_mentions":{"parse":[]}}'
		Local $l_i_Status
		If $l_s_DeleteID <> "" Then
			; Buttons need a webhook owned by the RunsForming bot (it answers the clicks). Any other webhook refuses
			; them with 400, so the item is then posted without a button instead of staying queued.
			Local $l_s_Buttons = ',"components":[{"type":1,"components":[{"type":2,"style":4,"label":"Delete",' & _
				'"emoji":{"name":"\ud83d\uddd1\ufe0f"},"custom_id":"ehdel:' & $l_s_DeleteID & '"}]}]}'
			$l_i_Status = StoreNotify_Post($l_s_Url & (StringInStr($l_s_Url, "?") ? "&" : "?") & "with_components=true", StringTrimRight($l_s_Body, 1) & $l_s_Buttons)
			If $l_i_Status = 400 Then $l_i_Status = StoreNotify_Post($l_s_Url, $l_s_Body)
		Else
			$l_i_Status = StoreNotify_Post($l_s_Url, $l_s_Body)
		EndIf
		If $l_i_Status < 200 Or $l_i_Status >= 300 Then
			AddOns_Out("[WARN] Discord stored-item post failed (status " & $l_i_Status & "), " & ($l_i_Total - $l_i_Next) & " line(s) stay queued")
			ExitLoop
		EndIf
		$l_i_Sent += $l_i_Count
		$l_i_Next = $l_i_End
		If $l_i_Next < $l_i_Total Then Sleep(500)
	WEnd

	If $l_i_Next >= $l_i_Total Then
		FileDelete($l_s_Path)
	ElseIf $l_i_Next > 0 Then
		Local $l_s_Rest = ""
		For $i = $l_i_Next To $l_i_Total - 1
			If StringStripWS($l_as_Lines[$i], 3) <> "" Then $l_s_Rest &= $l_as_Lines[$i] & @CRLF
		Next
		Local $l_h_File = FileOpen($l_s_Path, $FO_OVERWRITE + $FO_UTF8_NOBOM)
		If $l_h_File <> -1 Then
			FileWrite($l_h_File, $l_s_Rest)
			FileClose($l_h_File)
		EndIf
	EndIf

	If $l_i_Sent > 0 Then AddOns_Out("[INFO] Posted " & $l_i_Sent & " stored item(s) to Discord")
	Return $l_i_Sent
EndFunc   ;==>StoreNotify_Flush
#Region StoreDelete
; Discord's Delete button (RunsForming bot) -> Encounter Hub POST /delete -> Log\delete_<character>.queue -> this bot destroys
; the item from Xunlai storage at its next outpost visit. Deletable items are listed in Log\deletable_<character>.ini under
; an 8-hex-digit id: Name, Character, Model, Mod (weapon mod struct), Qty, Stored.

; Ministerial Commendations, consumables (cons, scrolls, pcons) and basic materials never get a Delete button.
Func StoreNotify_Deletable($a_i_ModelID, $a_s_Name)
	Switch $a_i_ModelID
		Case $GC_I_MODELID_MINISTERIAL_COMMENDATION, $GC_I_SUPPLY_RES_SCROLL, $GC_I_MODELID_ARMOR_OF_SALVATION, _
			$GC_I_MODELID_ESSENCE_OF_CELERITY, $GC_I_MODELID_GRAIL_OF_MIGHT, $GC_I_MODELID_BONES, $GC_I_MODELID_DUST, _
			$GC_I_MODELID_FEATHERS, $GC_I_MODELID_PLANT_FIBRES, $GC_I_MODELID_IRON
			Return False
	EndSwitch
	For $i = 0 To UBound($GC_AI_MODELIDS_TRADE_PCONS) - 1
		If $GC_AI_MODELIDS_TRADE_PCONS[$i] = $a_i_ModelID Then Return False
	Next
	If StringInStr($a_s_Name, "Scroll") Then Return False
	Return True
EndFunc   ;==>StoreNotify_Deletable

Func StoreNotify_DeletablePath()
	Return @ScriptDir & "\Log\deletable_" & StoreNotify_FileKey() & ".ini"
EndFunc   ;==>StoreNotify_DeletablePath

Func StoreNotify_DeleteQueuePath()
	Return @ScriptDir & "\Log\delete_" & StoreNotify_FileKey() & ".queue"
EndFunc   ;==>StoreNotify_DeleteQueuePath

; Records a stored item (model|mod|qty|name, Chr(31)-separated) and returns its new id.
Func StoreNotify_AddDeletable($a_s_Record)
	Local $l_as_F = StringSplit($a_s_Record, Chr(31), 2)
	If UBound($l_as_F) < 4 Then Return ""
	Local $l_s_Path = StoreNotify_DeletablePath(), $l_s_ID
	DirCreate(@ScriptDir & "\Log")
	Do
		$l_s_ID = StringLower(Hex(Random(0, 0x7FFFFFFF, 1), 8))
	Until IniRead($l_s_Path, $l_s_ID, "Model", "") = ""
	IniWrite($l_s_Path, $l_s_ID, "Name", StringReplace($l_as_F[3], @LF, " "))
	IniWrite($l_s_Path, $l_s_ID, "Character", Supply_CharacterName())
	IniWrite($l_s_Path, $l_s_ID, "Model", $l_as_F[0])
	IniWrite($l_s_Path, $l_s_ID, "Mod", $l_as_F[1])
	IniWrite($l_s_Path, $l_s_ID, "Qty", $l_as_F[2])
	IniWrite($l_s_Path, $l_s_ID, "Stored", @YEAR & "-" & @MON & "-" & @MDAY & " " & @HOUR & ":" & @MIN)
	Return $l_s_ID
EndFunc   ;==>StoreNotify_AddDeletable

; Called from the main loop: destroys queued items once the bot is in an outpost. Cheap when nothing is queued.
Func StoreNotify_ProcessDeletes()
	Local $l_s_Queue = StoreNotify_DeleteQueuePath()
	If Not FileExists($l_s_Queue) Then Return
	If Not Map_GetInstanceInfo("IsOutpost") Or Map_GetMapID() = 0 Then Return
	If Item_GetBagPtr($GC_I_INVENTORY_STORAGE1) = 0 Then Return ; storage not loaded yet
	Local $l_as_IDs = FileReadToArray($l_s_Queue)
	If @error Then
		FileDelete($l_s_Queue)
		Return
	EndIf
	Local $l_s_Keep = ""
	For $i = 0 To UBound($l_as_IDs) - 1
		Local $l_s_ID = StringLower(StringStripWS($l_as_IDs[$i], 8))
		If Not StringRegExp($l_s_ID, "^[0-9a-f]{8}$") Then ContinueLoop
		If $l_s_Keep <> "" Then
			$l_s_Keep &= $l_s_ID & @CRLF
			ContinueLoop
		EndIf
		If StoreNotify_DeleteOne($l_s_ID) = -1 Then $l_s_Keep &= $l_s_ID & @CRLF ; no free bag slot: try again later
	Next
	FileDelete($l_s_Queue)
	If $l_s_Keep <> "" Then
		Local $l_h_File = FileOpen($l_s_Queue, $FO_OVERWRITE + $FO_UTF8_NOBOM)
		If $l_h_File <> -1 Then
			FileWrite($l_h_File, $l_s_Keep)
			FileClose($l_h_File)
		EndIf
	EndIf
	StoreNotify_Flush()
EndFunc   ;==>StoreNotify_ProcessDeletes

; Returns 1 deleted, 0 failed (reported, request dropped), -1 no free bag slot (request kept).
Func StoreNotify_DeleteOne($a_s_ID)
	Local $l_s_Path = StoreNotify_DeletablePath()
	Local $l_s_Name = IniRead($l_s_Path, $a_s_ID, "Name", "")
	Local $l_i_Model = Int(IniRead($l_s_Path, $a_s_ID, "Model", "0"))
	Local $l_s_Mod = IniRead($l_s_Path, $a_s_ID, "Mod", "")
	Local $l_i_Qty = Int(IniRead($l_s_Path, $a_s_ID, "Qty", "1"))
	If $l_i_Model = 0 Then Return 0
	If $l_i_Qty < 1 Then $l_i_Qty = 1

	; Find it in storage: a weapon by model + mod struct; a stack by model, preferring one of exactly the stored size.
	Local $l_av2_Stg = Item_GetStorageArray()
	Local $l_p_Item = 0, $l_i_ItemQty = 0
	For $j = 0 To UBound($l_av2_Stg) - 1
		If $l_av2_Stg[$j][$GC_I_INVENTORY_MODELID] <> $l_i_Model Then ContinueLoop
		Local $l_p_Cand = $l_av2_Stg[$j][$GC_I_INVENTORY_PTR], $l_i_CandQty = $l_av2_Stg[$j][$GC_I_INVENTORY_QUANTITY]
		If $l_s_Mod <> "" Then
			If StringTrimLeft(String(Item_GetModStruct(Ptr($l_p_Cand))), 2) <> $l_s_Mod Then ContinueLoop
			$l_p_Item = $l_p_Cand
			$l_i_ItemQty = $l_i_CandQty
			ExitLoop
		EndIf
		If $l_i_CandQty < $l_i_Qty Then ContinueLoop
		If $l_p_Item = 0 Or $l_i_CandQty = $l_i_Qty Then
			$l_p_Item = $l_p_Cand
			$l_i_ItemQty = $l_i_CandQty
		EndIf
		If $l_i_CandQty = $l_i_Qty Then ExitLoop
	Next
	If $l_p_Item = 0 Then
		AddOns_Out("[WARN] Delete: " & $l_s_Name & " is no longer in storage; nothing deleted")
		IniDelete($l_s_Path, $a_s_ID)
		StoreNotify_QueueLine(StoreNotify_JsonEscape(ChrW(0x26A0) & " Couldn't delete **" & $l_s_Name & "** (" & Supply_CharacterName() & "): it is no longer in storage. Nothing was deleted."))
		Return 0
	EndIf

	Local $l_ai_Slot = AddOns_GetEmptyInventorySlot()
	If $l_ai_Slot[0] = 0 Then
		AddOns_Out("[WARN] Delete: no free bag slot for " & $l_s_Name & "; trying again at the next outpost visit")
		Return -1
	EndIf

	; Take only the stored amount out of a bigger stack, then destroy it from the bags.
	Local $l_i_Ping = Other_GetPing()
	Item_MoveItem_($l_p_Item, $l_ai_Slot[0], $l_ai_Slot[1], ($l_s_Mod = "" And $l_i_ItemQty > $l_i_Qty) ? $l_i_Qty : 0)
	Local $l_p_Bag = 0, $l_h_Timer = TimerInit()
	Do
		Sleep(50 + $l_i_Ping)
		$l_p_Bag = Item_GetItemBySlot($l_ai_Slot[0], $l_ai_Slot[1])
	Until $l_p_Bag <> 0 Or TimerDiff($l_h_Timer) > 5000 + $l_i_Ping
	If $l_p_Bag = 0 Or Item_GetItemInfoByPtr($l_p_Bag, "ModelID") <> $l_i_Model Then
		AddOns_Out("[WARN] Delete: moving " & $l_s_Name & " out of storage was not confirmed; nothing deleted")
		StoreNotify_QueueLine(StoreNotify_JsonEscape(ChrW(0x26A0) & " Couldn't delete **" & $l_s_Name & "** (" & Supply_CharacterName() & "): moving it out of storage failed. Press Delete to try again."), $a_s_ID)
		Return 0
	EndIf
	Item_DestroyItem($l_p_Bag)
	$l_h_Timer = TimerInit()
	Do
		Sleep(50 + $l_i_Ping)
	Until Item_GetItemBySlot($l_ai_Slot[0], $l_ai_Slot[1]) = 0 Or TimerDiff($l_h_Timer) > 5000 + $l_i_Ping
	If Item_GetItemBySlot($l_ai_Slot[0], $l_ai_Slot[1]) <> 0 Then
		AddOns_Out("[WARN] Delete: destroying " & $l_s_Name & " was not confirmed; it is in the bags")
		StoreNotify_QueueLine(StoreNotify_JsonEscape(ChrW(0x26A0) & " Couldn't delete **" & $l_s_Name & "** (" & Supply_CharacterName() & "): destroying it was not confirmed; it is in the bags now."))
		IniDelete($l_s_Path, $a_s_ID)
		Return 0
	EndIf
	IniDelete($l_s_Path, $a_s_ID)
	AddOns_Out("[INFO] Deleted " & $l_s_Name & " from storage (Discord request)")
	StoreNotify_QueueLine(StoreNotify_JsonEscape(ChrW(0xD83D) & ChrW(0xDDD1) & " Deleted **" & $l_s_Name & "** (" & Supply_CharacterName() & ")"))
	Return 1
EndFunc   ;==>StoreNotify_DeleteOne
#EndRegion StoreDelete

#EndRegion StoreNotify

#Region Inventory
; Encounter Hub's Inventory tab.
;   Log\inv_<base>__<character>.tsv   what that character carries (bags, equipment pack, equipped weapons)
;   Log\inv_<base>___storage.tsv      the account's shared Xunlai chest (with material storage)
;   Log\inv_<base>___roster.tsv       every character on the account, read at character select
; <base> is the character this bot was started for. The farming character and the chest are refreshed between runs; the
; other characters only by a scan or a trade job: Config\invjob_<base>.tsv, picked up once right after login.
Global Const $GC_S_INV_STORAGE = "@storage"
Global Const $GC_I_INV_PASSIVE_MS = 60000 ; shortest time between two passive refreshes
Global Const $GC_I_INV_PASSIVE_NAMES = 25 ; item names decoded per passive refresh (each one waits for a game frame)
Global Const $GC_I_INV_REWRITE_MS = 600000 ; an unchanged snapshot still gets a new time this often
Global Const $GC_I_INV_TRADE_WAIT_MS = 600000 ; how long two of our own bots wait for each other
Global Const $GC_I_INV_PLAYER_WAIT_MS = 300000 ; how long to wait for a player to come and finish a trade before the job is given up
Global Const $GC_I_INV_COLLECT_IDLE_MS = 90000 ; "take this stuff" ends this long after the last trade
Global Const $GC_I_INV_TRADE_SLOTS = 7
Global Const $GC_I_INV_UIMSG_LOGOUT = 0x1000009D ; wparam { 0, 0 } = back to character select

Global Enum $GC_I_INVJOB_WHO, $GC_I_INVJOB_MODEL, $GC_I_INVJOB_EXTRA, $GC_I_INVJOB_QTY, $GC_I_INVJOB_MOD, $GC_I_INVJOB_NAME, _
	$GC_I_INVJOB_DONE, $GC_I_INVJOB_CUSTOM, $GC_I_INVJOB_OWNER, $GC_I_INVJOB_OP, $GC_I_INVJOB_COLS
Global Enum $GC_I_INVROW_ITEMID, $GC_I_INVROW_QTY, $GC_I_INVROW_JOB, $GC_I_INVROW_BAG, $GC_I_INVROW_SLOT, $GC_I_INVROW_CHEST, _
	$GC_I_INVROW_COLS

Global $g_m_InvNames[]
Global $g_b_InvNamesLoaded = False
Global $g_m_InvWritten[], $g_m_InvWrittenAt[]
Global $g_as_InvRoster[0]
Global $g_b_InvFriendsBusy = False ; the friend list is being changed: the other caller leaves it alone
Global $g_m_InvFriendTries[], $g_m_InvFriendTriedAt[], $g_m_InvFriendWarned[], $g_m_InvFriendSeen[] ; by trader name
Global $g_s_InvJobID = "", $g_s_InvJobKind = "", $g_s_InvJobAfter = "", $g_s_InvJobPartner = ""
Global $g_b_InvHeld = False ; organizing: idle on whichever character the last step ended, until the next one
Global $g_b_InvJobOnce = False ; the partner is no registered trader: only that very character, and no friend entry
Global $g_i_InvJobRegion = 0, $g_i_InvJobLanguage = 0, $g_i_InvJobDistrict = 0
Global $g_av2_InvJobItems[0][$GC_I_INVJOB_COLS]
Global $g_b_InvJobHold = False ; items of the layout are stuck in the bags: do not go on to the farm, which sells loot
Global Const $GC_S_INV_TRADER_ACCOUNTS = @ScriptDir & "\Log\trader_accounts.ini"
Global Const $GC_I_INV_FRIENDS_MS = 5000 ; time between two looks at the registered traders
Global Const $GC_I_INV_FRIEND_PLAYING = 0x40 ; friend entry: character played now (GwAu3's 0x2C lies inside the 20-character alias at 0x18)
Global $g_s_InvPartnerNow = "" ; character of the trader's account in the open trade window
Global $g_s_InvJobText = "", $g_s_InvJobErrors = "", $g_s_InvJobScanned = ""

Func Inv_FileKey($a_s_Name)
	Return StringRegExpReplace($a_s_Name, "[^A-Za-z0-9 _-]", "_")
EndFunc   ;==>Inv_FileKey

Func Inv_SnapshotPath($a_s_Who)
	Return @ScriptDir & "\Log\inv_" & Supply_CharacterFileKey() & "__" & Inv_FileKey($a_s_Who) & ".tsv"
EndFunc   ;==>Inv_SnapshotPath

Func Inv_JobPath($a_s_Extension = ".tsv")
	Return @ScriptDir & "\Config\invjob_" & Supply_CharacterFileKey() & $a_s_Extension
EndFunc   ;==>Inv_JobPath

Func Inv_Now()
	Return @YEAR & "-" & @MON & "-" & @MDAY & " " & @HOUR & ":" & @MIN & ":" & @SEC
EndFunc   ;==>Inv_Now

; Written beside the target and moved over it, so the hub never reads half a file.
Func Inv_WriteFile($a_s_Path, $a_s_Text)
	Local $l_s_Temp = $a_s_Path & ".tmp"
	Local $l_h_File = FileOpen($l_s_Temp, $FO_OVERWRITE + $FO_CREATEPATH + $FO_UTF8_NOBOM)
	If $l_h_File = -1 Then Return False
	Local $l_b_Written = FileWrite($l_h_File, $a_s_Text)
	FileClose($l_h_File)
	If Not $l_b_Written Then Return False
	For $i = 1 To 5 ; the hub may be reading it right now
		If FileMove($l_s_Temp, $a_s_Path, 1) Then Return True
		Sleep(50)
	Next
	Return False
EndFunc   ;==>Inv_WriteFile

Func Inv_CurrentName()
	If Map_GetMapID() = 0 Then Return ""
	Return StringStripWS(Map_GetCharacterInfo("PlayerName"), 3)
EndFunc   ;==>Inv_CurrentName

Func Inv_Loaded()
	Return Map_GetMapID() <> 0 And Item_GetBagPtr($GC_I_INVENTORY_BACKPACK) <> 0 And Item_GetBagPtr($GC_I_INVENTORY_STORAGE1) <> 0
EndFunc   ;==>Inv_Loaded

#Region InventorySnapshot
; Names already decoded in an earlier session, taken back from this bot's own snapshots.
Func Inv_LoadNames()
	$g_b_InvNamesLoaded = True
	Local $l_s_Folder = @ScriptDir & "\Log\"
	Local $l_h_Search = FileFindFirstFile($l_s_Folder & "inv_" & Supply_CharacterFileKey() & "__*.tsv")
	If $l_h_Search = -1 Then Return
	While True
		Local $l_s_File = FileFindNextFile($l_h_Search)
		If @error Then ExitLoop
		Local $l_as_Lines = FileReadToArray($l_s_Folder & $l_s_File)
		If @error Then ContinueLoop
		For $i = 1 To UBound($l_as_Lines) - 1
			Local $l_as_F = StringSplit($l_as_Lines[$i], @TAB, 2)
			If UBound($l_as_F) < 12 Or $l_as_F[11] = "" Then ContinueLoop
			$g_m_InvNames[Inv_NameKey($l_as_F[2], $l_as_F[6], $l_as_F[7], $l_as_F[10])] = $l_as_F[11]
		Next
	WEnd
	FileClose($l_h_Search)
EndFunc   ;==>Inv_LoadNames

; Identifying an item changes its name, nothing else in the key would show it.
Func Inv_NameKey($a_v_Model, $a_v_Extra, $a_v_Interaction, $a_s_Mod)
	Return $a_v_Model & "|" & $a_v_Extra & "|" & BitAND(Int($a_v_Interaction), 1) & "|" & $a_s_Mod
EndFunc   ;==>Inv_NameKey

; $a_i_Budget: names that may still be decoded in this pass (-1 = all); "" when the name has to wait for a later pass.
Func Inv_ItemName($a_p_Item, $a_s_Key, $a_b_Stackable, ByRef $a_i_Budget)
	If MapExists($g_m_InvNames, $a_s_Key) Then Return $g_m_InvNames[$a_s_Key]
	If $a_i_Budget = 0 Then Return ""
	If $a_i_Budget > 0 Then $a_i_Budget -= 1
	Local $l_s_Name = ""
	If $a_b_Stackable Then $l_s_Name = StoreNotify_CleanName(Item_GetItemInfoByPtr($a_p_Item, "SingleItemName"))
	If $l_s_Name = "" Then $l_s_Name = StoreNotify_CleanName(Item_GetItemInfoByPtr($a_p_Item, "CompleteName"))
	If $l_s_Name = "" Then $l_s_Name = StoreNotify_CleanName(Item_GetItemInfoByPtr($a_p_Item, "Name"))
	$l_s_Name = StringStripWS(StringRegExpReplace($l_s_Name, "[\x00-\x1F]+", " "), 7)
	If $a_b_Stackable Then $l_s_Name = StringRegExpReplace($l_s_Name, "^\d+\s+", "") ; "250 Bones"
	If $l_s_Name <> "" Then $g_m_InvNames[$a_s_Key] = $l_s_Name
	Return $l_s_Name
EndFunc   ;==>Inv_ItemName

; Character an item is customized for; "" when it is not customized or the text is not a character name.
Func Inv_CustomizedFor($a_p_Item)
	Local $l_p_Name = Item_GetItemInfoByPtr($a_p_Item, "Customized")
	If $l_p_Name = 0 Then Return ""
	Local $l_s_Name = Memory_Read($l_p_Name, "wchar[20]")
	Return StringRegExp($l_s_Name, "^[A-Za-z][A-Za-z' -]{1,18}$") ? $l_s_Name : ""
EndFunc   ;==>Inv_CustomizedFor

; bag, slot, model, type, rarity, quantity, extra id (dye), interaction flags, customized, equipped, mod struct, name, customized for, gold value
Func Inv_ItemLine($a_p_Item, $a_i_Bag, $a_i_Slot, $a_b_Equipped, ByRef $a_i_Budget)
	Local $l_i_Model = Item_GetItemInfoByPtr($a_p_Item, "ModelID")
	Local $l_i_Extra = Item_GetItemInfoByPtr($a_p_Item, "ExtraID")
	Local $l_i_Flags = Item_GetItemInfoByPtr($a_p_Item, "Interaction")
	Local $l_i_Quantity = Item_GetItemInfoByPtr($a_p_Item, "Quantity")
	Local $l_s_Mod = StringTrimLeft(String(Item_GetModStruct($a_p_Item)), 2)
	Local $l_s_Name = Inv_ItemName($a_p_Item, Inv_NameKey($l_i_Model, $l_i_Extra, $l_i_Flags, $l_s_Mod), BitAND($l_i_Flags, 0x80000) <> 0, $a_i_Budget)
	Return $a_i_Bag & @TAB & $a_i_Slot & @TAB & $l_i_Model & @TAB & Item_GetItemInfoByPtr($a_p_Item, "ItemType") & @TAB & _
		Item_GetItemInfoByPtr($a_p_Item, "Rarity") & @TAB & $l_i_Quantity & @TAB & $l_i_Extra & @TAB & $l_i_Flags & @TAB & _
		(Item_GetItemInfoByPtr($a_p_Item, "Customized") <> 0 ? 1 : 0) & @TAB & ($a_b_Equipped ? 1 : 0) & @TAB & $l_s_Mod & @TAB & $l_s_Name & @TAB & _
		Inv_CustomizedFor($a_p_Item) & @TAB & BitAND(Item_GetItemInfoByPtr($a_p_Item, "Value"), 0xFFFF) & @CRLF
EndFunc   ;==>Inv_ItemLine

Func Inv_BagLines($a_i_Bag, ByRef $a_i_Budget)
	Local $l_s_Lines = "", $l_b_Equipped = ($a_i_Bag = $GC_I_INVENTORY_EQUIPPED_ITEMS)
	Local $l_ap_Items = Item_GetBagItemArray($a_i_Bag)
	For $i = 1 To $l_ap_Items[0]
		Local $l_p_Item = $l_ap_Items[$i]
		If $l_b_Equipped And StoreNotify_TypeName(Item_GetItemInfoByPtr($l_p_Item, "ItemType")) = "" Then ContinueLoop ; worn armor
		$l_s_Lines &= Inv_ItemLine($l_p_Item, $a_i_Bag, Item_GetItemInfoByPtr($l_p_Item, "Slot") + 1, $l_b_Equipped, $a_i_Budget)
	Next
	Return $l_s_Lines
EndFunc   ;==>Inv_BagLines

; Slots of a run of bags; a bag that is not there has none.
Func Inv_BagSlots($a_i_First, $a_i_Last)
	Local $l_i_Slots = 0
	For $l_i_Bag = $a_i_First To $a_i_Last
		If Item_GetBagPtr($l_i_Bag) <> 0 Then $l_i_Slots += Item_GetBagInfo($l_i_Bag, "Slots")
	Next
	Return $l_i_Slots
EndFunc   ;==>Inv_BagSlots

Func Inv_WriteSnapshot($a_s_Who, $a_i_Gold, $a_s_Lines, $a_b_Force, $a_i_Slots, $a_i_Pack = 0)
	Local $l_s_Content = $a_i_Gold & "|" & $a_i_Slots & "|" & $a_i_Pack & "|" & $a_s_Lines
	If Not $a_b_Force And MapExists($g_m_InvWritten, $a_s_Who) And $g_m_InvWritten[$a_s_Who] == $l_s_Content _
		And TimerDiff($g_m_InvWrittenAt[$a_s_Who]) < $GC_I_INV_REWRITE_MS Then Return True
	If Not Inv_WriteFile(Inv_SnapshotPath($a_s_Who), "#inv" & @TAB & "1" & @TAB & $a_s_Who & @TAB & Inv_Now() & @TAB & $a_i_Gold & @TAB & $a_i_Slots & @TAB & $a_i_Pack & @CRLF & $a_s_Lines) Then Return False
	$g_m_InvWritten[$a_s_Who] = $l_s_Content
	$g_m_InvWrittenAt[$a_s_Who] = TimerInit()
	Return True
EndFunc   ;==>Inv_WriteSnapshot

; Logs what the current character carries and what is in the chest. False when the data is not loaded.
Func Inv_Snapshot($a_i_NameBudget = -1, $a_b_Force = True)
	If Not $g_b_InvNamesLoaded Then Inv_LoadNames()
	Local $l_s_Name = Inv_CurrentName()
	If $l_s_Name = "" Or Not Inv_Loaded() Then Return False
	Local $l_s_Bags = "", $l_s_Chest = ""
	For $l_i_Bag = $GC_I_INVENTORY_BACKPACK To $GC_I_INVENTORY_EQUIPMENT_PACK
		$l_s_Bags &= Inv_BagLines($l_i_Bag, $a_i_NameBudget)
	Next
	$l_s_Bags &= Inv_BagLines($GC_I_INVENTORY_EQUIPPED_ITEMS, $a_i_NameBudget)
	For $l_i_Bag = $GC_I_INVENTORY_STORAGE1 To $GC_I_INVENTORY_STORAGE14
		$l_s_Chest &= Inv_BagLines($l_i_Bag, $a_i_NameBudget)
	Next
	$l_s_Chest &= Inv_BagLines($GC_I_INVENTORY_MATERIAL_STORAGE, $a_i_NameBudget)
	; The equipment pack takes weapons and armor only, so it is counted apart.
	Local $l_i_BagSlots = Inv_BagSlots($GC_I_INVENTORY_BACKPACK, $GC_I_INVENTORY_EQUIPMENT_PACK - 1)
	Local $l_i_PackSlots = Inv_BagSlots($GC_I_INVENTORY_EQUIPMENT_PACK, $GC_I_INVENTORY_EQUIPMENT_PACK)
	Local $l_i_ChestSlots = Inv_BagSlots($GC_I_INVENTORY_STORAGE1, $GC_I_INVENTORY_STORAGE14)
	; A map change or a crash in between would have read garbage: keep the previous snapshot then.
	If Not Inv_Loaded() Or Not (Inv_CurrentName() = $l_s_Name) Or Not AddOns_GWRunning() Then Return False
	Local $l_b_Bags = Inv_WriteSnapshot($l_s_Name, Item_GetInventoryInfo("GoldCharacter"), $l_s_Bags, $a_b_Force, $l_i_BagSlots, $l_i_PackSlots)
	Local $l_b_Chest = Inv_WriteSnapshot($GC_S_INV_STORAGE, Item_GetInventoryInfo("GoldStorage"), $l_s_Chest, $a_b_Force, $l_i_ChestSlots)
	Return $l_b_Bags And $l_b_Chest
EndFunc   ;==>Inv_Snapshot

; Main loop: cheap most of the time, reads the bags at most once a minute and only in an outpost.
Func Inv_PassiveUpdate()
	Static $s_h_Last = 0
	If $s_h_Last <> 0 And TimerDiff($s_h_Last) < $GC_I_INV_PASSIVE_MS Then Return
	If Not Map_GetInstanceInfo("IsOutpost") Or Not Inv_Loaded() Then Return
	$s_h_Last = TimerInit()
	Inv_Snapshot($GC_I_INV_PASSIVE_NAMES, False)
EndFunc   ;==>Inv_PassiveUpdate

; Character select only: reads every character name on the account.
Func Inv_CaptureRoster()
	Local $l_p_PreGame = PreGame_Ptr()
	If $l_p_PreGame = 0 Then Return False
	Local $l_i_Count = Memory_Read($l_p_PreGame + 0xE8, "dword")
	If $l_i_Count < 1 Or $l_i_Count > 100 Then Return False
	Local $l_as_Names[$l_i_Count], $l_s_Lines = ""
	For $i = 0 To $l_i_Count - 1
		$l_as_Names[$i] = StringStripWS(PreGame_CharName($i), 3)
		If Not StringRegExp($l_as_Names[$i], "^[A-Za-z][A-Za-z' -]{1,18}$") Then Return False
		$l_s_Lines &= $l_as_Names[$i] & @CRLF
	Next
	$g_as_InvRoster = $l_as_Names
	Return Inv_WriteFile(Inv_SnapshotPath("@roster"), "#roster" & @TAB & "1" & @TAB & Inv_Now() & @CRLF & $l_s_Lines)
EndFunc   ;==>Inv_CaptureRoster
#EndRegion InventorySnapshot

#Region InventoryJob
; Reads and removes the job file: a job runs once, even if the bot dies in the middle of it.
Func Inv_TakeJob()
	Local $l_s_Path = Inv_JobPath()
	If Not FileExists($l_s_Path) Then Return False
	Local $l_as_Lines = FileReadToArray($l_s_Path)
	Local $l_b_Read = (@error = 0)
	If Not FileDelete($l_s_Path) Or Not $l_b_Read Then
		AddOns_Out("[ERR] Inventory: the job file could not be read; job skipped")
		Return False
	EndIf
	$g_s_InvJobID = ""
	$g_s_InvJobKind = ""
	$g_s_InvJobAfter = "stop"
	$g_s_InvJobPartner = ""
	$g_b_InvJobOnce = False
	$g_b_InvJobHold = False
	$g_i_InvJobDistrict = 0
	$g_s_InvJobErrors = ""
	$g_s_InvJobScanned = ""
	$g_s_InvJobText = ""
	ReDim $g_av2_InvParked[0][6]
	ReDim $g_av2_InvJobItems[0][$GC_I_INVJOB_COLS]
	For $i = 0 To UBound($l_as_Lines) - 1
		Local $l_as_F = StringSplit($l_as_Lines[$i], @TAB, 2)
		If UBound($l_as_F) < 2 Then ContinueLoop
		Switch $l_as_F[0]
			Case "id"
				$g_s_InvJobID = $l_as_F[1]
			Case "kind"
				$g_s_InvJobKind = $l_as_F[1]
			Case "after"
				$g_s_InvJobAfter = $l_as_F[1]
			Case "partner"
				$g_s_InvJobPartner = $l_as_F[1]
			Case "once"
				$g_b_InvJobOnce = ($l_as_F[1] = "1")
			Case "district"
				If UBound($l_as_F) < 4 Then ContinueLoop
				$g_i_InvJobRegion = Int($l_as_F[1])
				$g_i_InvJobLanguage = Int($l_as_F[2])
				$g_i_InvJobDistrict = Int($l_as_F[3])
			Case "item" ; who, model, extra id, quantity, mod struct, name; delete jobs: customized, customized for; layout jobs: what to do
				If UBound($l_as_F) < 7 Then ContinueLoop
				Local $l_i_Row = UBound($g_av2_InvJobItems)
				ReDim $g_av2_InvJobItems[$l_i_Row + 1][$GC_I_INVJOB_COLS]
				$g_av2_InvJobItems[$l_i_Row][$GC_I_INVJOB_WHO] = $l_as_F[1]
				$g_av2_InvJobItems[$l_i_Row][$GC_I_INVJOB_MODEL] = Int($l_as_F[2])
				$g_av2_InvJobItems[$l_i_Row][$GC_I_INVJOB_EXTRA] = Int($l_as_F[3])
				$g_av2_InvJobItems[$l_i_Row][$GC_I_INVJOB_QTY] = Int($l_as_F[4])
				$g_av2_InvJobItems[$l_i_Row][$GC_I_INVJOB_MOD] = $l_as_F[5]
				$g_av2_InvJobItems[$l_i_Row][$GC_I_INVJOB_NAME] = $l_as_F[6]
				$g_av2_InvJobItems[$l_i_Row][$GC_I_INVJOB_DONE] = 0
				$g_av2_InvJobItems[$l_i_Row][$GC_I_INVJOB_CUSTOM] = (UBound($l_as_F) > 8 And $l_as_F[7] = "1")
				$g_av2_InvJobItems[$l_i_Row][$GC_I_INVJOB_OWNER] = (UBound($l_as_F) > 8 ? $l_as_F[8] : "")
				$g_av2_InvJobItems[$l_i_Row][$GC_I_INVJOB_OP] = (UBound($l_as_F) > 9 ? $l_as_F[9] : "")
		EndSwitch
	Next
	If $g_s_InvJobID = "" Then Return False
	If $g_s_InvJobKind = "hold" Then Return True
	If $g_s_InvJobKind = "delete" Or $g_s_InvJobKind = "move" Then Return UBound($g_av2_InvJobItems) > 0
	If $g_s_InvJobKind = "collect" Then Return $g_s_InvJobPartner <> ""
	If $g_s_InvJobKind = "receive" Then Return $g_s_InvJobPartner <> "" And UBound($g_av2_InvJobItems) > 0
	If $g_s_InvJobKind <> "scan" And ($g_s_InvJobKind <> "trade" Or $g_s_InvJobPartner = "" Or UBound($g_av2_InvJobItems) = 0) Then Return False
	Return True
EndFunc   ;==>Inv_TakeJob

; Log\invjob_<base>.status is what the hub shows; the same text goes to the log when it changes.
Func Inv_Status($a_s_Text, $a_s_State = "running")
	Static $s_h_Written = 0
	If $a_s_Text <> $g_s_InvJobText Then
		AddOns_Out("[INFO] Inventory: " & $a_s_Text)
	ElseIf $a_s_State = "running" And $s_h_Written <> 0 And TimerDiff($s_h_Written) < 10000 Then
		Return
	EndIf
	$s_h_Written = TimerInit()
	$g_s_InvJobText = $a_s_Text
	Local $l_s_Out = "id" & @TAB & $g_s_InvJobID & @CRLF & "state" & @TAB & $a_s_State & @CRLF & "text" & @TAB & $a_s_Text & @CRLF & _
		"updated" & @TAB & Inv_Now() & @CRLF & $g_s_InvJobScanned & $g_s_InvJobErrors
	For $i = 0 To UBound($g_av2_InvJobItems) - 1
		$l_s_Out &= "item" & @TAB & $i & @TAB & $g_av2_InvJobItems[$i][$GC_I_INVJOB_DONE] & @CRLF
	Next
	Inv_WriteFile(@ScriptDir & "\Log\invjob_" & Supply_CharacterFileKey() & ".status", $l_s_Out)
EndFunc   ;==>Inv_Status

Func Inv_Error($a_s_Text)
	AddOns_Out("[WARN] Inventory: " & $a_s_Text)
	$g_s_InvJobErrors &= "error" & @TAB & $a_s_Text & @CRLF
EndFunc   ;==>Inv_Error

Func Inv_Cancelled()
	Local $l_s_Path = Inv_JobPath(".cancel")
	If Not FileExists($l_s_Path) Then Return False
	Return StringStripWS(FileRead($l_s_Path), 3) = $g_s_InvJobID
EndFunc   ;==>Inv_Cancelled

; Main() calls this once after login and before the farm sets up. Returns True when the bot must not start farming.
; "after": farm = back to the farming character and on with it, pause = the same but paused, stop = the hub closes the bot.
Func Inv_RunJobAtStart()
	If Not Inv_TakeJob() Then Return False
	Local $l_s_Base = Supply_CharacterName(), $l_s_State
	Inv_Status($g_s_InvJobKind = "scan" ? "Starting the scan" : $g_s_InvJobKind = "delete" ? "Starting to delete" : $g_s_InvJobKind = "move" ? "Starting to move items" : $g_s_InvJobKind = "hold" ? "Waiting for the other accounts" : "Starting the trade")
	; Out of the middle of a run: first to an outpost, for a trade to the one where it takes place.
	If Map_GetInstanceInfo("IsExplorable") Then
		If $g_s_InvJobPartner <> "" Then
			Inv_GoTemple()
		Else
			AddOns_RndTravel($GC_I_MAP_ID_OUTPOST)
		EndIf
	EndIf
	If $g_s_InvJobKind = "hold" Then ; the hub wants to know what is left after selling
		If Map_GetInstanceInfo("IsOutpost") And Inv_Loaded() Then Inv_Snapshot()
		$l_s_State = "done"
	ElseIf $g_s_InvJobKind = "scan" Then
		$l_s_State = Inv_RunScan($l_s_Base)
	ElseIf $g_s_InvJobKind = "move" Then
		$l_s_State = Inv_RunMove()
	ElseIf $g_s_InvJobKind = "receive" Or $g_s_InvJobKind = "collect" Then
		$l_s_State = Inv_RunReceive($l_s_Base)
	ElseIf $g_s_InvJobKind = "delete" Then
		$l_s_State = Inv_RunDelete($l_s_Base)
	Else
		$l_s_State = Inv_RunTrade($l_s_Base)
	EndIf
	FileDelete(Inv_JobPath(".cancel"))
	Local $l_b_Farm = ($g_s_InvJobAfter = "farm" Or $g_s_InvJobAfter = "pause")
	If $l_b_Farm And AddOns_GWRunning() And Not (Inv_CurrentName() = $l_s_Base) Then
		Local $l_s_Text = $g_s_InvJobText
		Inv_Status("Going back to " & $l_s_Base)
		If Not Inv_SwitchCharacter($l_s_Base) Then
			; The main loop restarts the client on the farming character when it is gone.
			Inv_Error("Could not get back to " & $l_s_Base & "; restarting the game")
			GUI_CloseOwnedGameClients()
		EndIf
		$g_s_InvJobText = $l_s_Text
	EndIf
	Inv_Status($g_s_InvJobText, $l_s_State)
	$g_s_InvJobPartner = ""
	If $g_s_InvJobAfter = "pause" Then $g_b_PauseRequested = True ; Main() goes idle after the party setup
	If $g_b_InvJobHold Then $g_b_PauseRequested = True
	If $l_b_Farm And Not $g_b_InvJobHold Then Return False
	$g_b_InvHeld = ($g_s_InvJobAfter = "hold")
	$g_i_BotState = $GC_I_BOTSTATE_IDLE
	GUI_BotStateRender()
	Return True
EndFunc   ;==>Inv_RunJobAtStart

; ----- The hub has a job: the run is dropped on the spot, bot and game stay open -----
Global $g_b_InvRunAborted = False ; every loop of a run ends as soon as this is set
Global $g_b_InvAbortForced = False ; the force pause is ours, not the user's

; A job that does not wait for the end of the run. (One without the mark is for the bot that starts next.)
Func Inv_JobNow()
	If Not FileExists(Inv_JobPath()) Then Return False
	Return StringInStr(FileRead(Inv_JobPath()), @LF & "now" & @TAB & "1") > 0
EndFunc   ;==>Inv_JobNow

; Runs twice a second next to whatever the bot is doing (AdlibRegister). It only raises the flags: travelling waits until the
; run has let go, because skills used on agents of a map that is gone can crash the game.
Func Inv_AbortTick()
	Static $s_h_Seen = 0
	If Not Inv_JobNow() Then Return
	If $s_h_Seen = 0 Or TimerDiff($s_h_Seen) > 5000 Then ; tells the hub that this bot is alive and will come
		$s_h_Seen = TimerInit()
		FileSetTime(Inv_JobPath(), "")
	EndIf
	If $g_b_InvRunAborted Or Not $g_b_BotInitialized Or $g_b_SupplyBusy Then Return
	AddOns_Out("[INFO] The hub needs this bot: leaving the run")
	$g_b_InvRunAborted = True
	If Not $g_b_ForcePauseRequested Then
		$g_b_ForcePauseRequested = True
		$g_b_InvAbortForced = True
	EndIf
EndFunc   ;==>Inv_AbortTick

; For the main loop: does the job the run was dropped for, then goes back to what the bot did. False = there is none.
Func Inv_RunWaitingJob()
	If Not $g_b_InvRunAborted And Not Inv_JobNow() Then Return False
	AdlibUnRegister("Inv_AbortTick")
	If $g_b_InvAbortForced Then $g_b_ForcePauseRequested = False
	$g_b_InvAbortForced = False
	$g_b_InvRunAborted = False
	$g_b_CanContinue = False ; ends what the run left ticking (PlaceSpirits); the next run sets it again
	$g_b_Heartbeat = AddOns_GWRunning()
	If $g_b_Heartbeat And Inv_JobNow() Then ; else it was cancelled, or the game has to start first
		$g_b_InvHeld = False
		$g_b_AutoTradeReady = False
		Local $l_b_Idle = Inv_RunJobAtStart()
		$g_b_Heartbeat = AddOns_GWRunning()
		If Not $l_b_Idle Then
			If $g_s_InvJobAfter = "farm" And $g_i_BotState <> $GC_I_BOTSTATE_RUN Then
				$g_i_BotState = $GC_I_BOTSTATE_RUN
				GUI_BotStateRender()
			EndIf
			If $g_b_Heartbeat Then
				AddOns_Out("[INFO] Preparing party setup")
				HeartbeatStep(Farm_SetupFunc(), Farm_SetupFunc())
			EndIf
			If $g_b_PauseRequested And $g_b_Heartbeat Then
				$g_b_PauseRequested = False
				GUI_SetBotState($GC_I_BOTSTATE_IDLE)
			EndIf
		EndIf
	EndIf
	AdlibRegister("Inv_AbortTick", 500)
	Return True
EndFunc   ;==>Inv_RunWaitingJob

; Sleep for the middle of a run. True = the run was dropped.
Func Inv_RunSleep($a_i_Ms)
	Local $l_h_Timer = TimerInit()
	While Not $g_b_InvRunAborted And TimerDiff($l_h_Timer) < $a_i_Ms
		Sleep($a_i_Ms - TimerDiff($l_h_Timer) < 100 ? 10 : 100)
	WEnd
	Return $g_b_InvRunAborted
EndFunc   ;==>Inv_RunSleep

; Main loop. While the hub organizes, the bot stays idle in the game: the next step's job file is taken without a relaunch.
; Somebody who resumes it, or asks for anything else, gets the farming character back first.
Func Inv_HoldTick()
	If Not $g_b_InvHeld Then
		; Paused by the hub (or the user) before organizing: from the first step on it belongs to that.
		If $g_i_BotState <> $GC_I_BOTSTATE_IDLE Or $g_b_ResumeRequested Or Not FileExists(Inv_JobPath()) Then Return
		If Not StringInStr(FileRead(Inv_JobPath()), "after" & @TAB & "hold") Then Return
		$g_b_InvHeld = True
	EndIf
	If $g_i_BotState = $GC_I_BOTSTATE_IDLE And Not $g_b_ResumeRequested Then
		If FileExists(Inv_JobPath()) And AddOns_GWRunning() Then Inv_RunJobAtStart()
		If Not AddOns_GWRunning() Then $g_b_Heartbeat = False ; the main loop starts the game again
		If $g_b_InvHeld Or Not $g_b_Heartbeat Then Return
	EndIf
	$g_b_InvHeld = False
	If Not (Inv_CurrentName() = Supply_CharacterName()) And Not Inv_SwitchCharacter(Supply_CharacterName()) Then
		AddOns_Out("[WARN] Could not get back to " & Supply_CharacterName() & "; restarting the game")
		GUI_CloseOwnedGameClients()
		$g_b_Heartbeat = False
		Return
	EndIf
	AddOns_Out("[INFO] Preparing party setup")
	HeartbeatStep(Farm_SetupFunc(), Farm_SetupFunc())
EndFunc   ;==>Inv_HoldTick

; Waits until bags and chest are there and stopped changing.
Func Inv_WaitLoaded($a_i_Timeout = 30000)
	Local $l_h_Timer = TimerInit(), $l_i_Last = -1, $l_h_Same = 0
	Do
		Sleep(100)
		If Not AddOns_GWRunning() Then Return False
		If Not Inv_Loaded() Then
			$l_i_Last = -1
			ContinueLoop
		EndIf
		Local $l_i_Count = UBound(Item_GetStorageArray(True)) * 1000 + UBound(Item_GetInventoryArray(True, True, True, True, True))
		If $l_i_Count <> $l_i_Last Then
			$l_i_Last = $l_i_Count
			$l_h_Same = TimerInit()
		ElseIf TimerDiff($l_h_Same) >= 500 Then
			Return True
		EndIf
	Until TimerDiff($l_h_Timer) > $a_i_Timeout
	Return False
EndFunc   ;==>Inv_WaitLoaded

; Logs out to character select in the running client and enters $a_s_Name.
Func Inv_Relog($a_s_Name)
	Local $l_h_Wnd = Scanner_GetWindowHandle()
	Local $l_p_Before = PreGame_Ptr()
	DllStructSetData($g_d_EquipItem, 2, $GC_I_INV_UIMSG_LOGOUT)
	DllStructSetData($g_d_EquipItem, 3, 0)
	DllStructSetData($g_d_EquipItem, 4, 0)
	Core_Enqueue($g_p_EquipItem, 16)

	; Character select is up as soon as it answers the arrow key twice: the data alone may be left over from the login, and
	; the first change can be the screen itself coming up. One that never answers counts after a while, once its data is good.
	Local $l_h_Timer = TimerInit(), $l_h_Key = 0, $l_h_Good = 0, $l_i_Chosen = -1, $l_i_Answers = 0
	While True
		Sleep(50)
		If Not AddOns_GWRunning() Or TimerDiff($l_h_Timer) > 45000 Then Return Inv_RelogFailed("character select", $l_h_Timer)
		Local $l_p_PreGame = PreGame_Ptr(), $l_i_Now = $l_p_PreGame = 0 ? -1 : Utils_MakeInt32(PreGame_ChosenCharacter())
		If $l_i_Now < 0 Then
			$l_i_Chosen = -1
			$l_i_Answers = 0
			$l_h_Good = 0
			ContinueLoop
		EndIf
		If $l_i_Chosen >= 0 And $l_i_Now <> $l_i_Chosen Then
			$l_i_Answers += 1
			$l_h_Key = 0
		EndIf
		$l_i_Chosen = $l_i_Now
		If $l_i_Answers >= 2 And Inv_CaptureRoster() Then ExitLoop
		If $l_h_Good = 0 And ($l_p_PreGame <> $l_p_Before Or TimerDiff($l_h_Timer) > 10000) Then $l_h_Good = TimerInit()
		If $l_h_Good <> 0 And TimerDiff($l_h_Good) > 3500 And Inv_CaptureRoster() Then ExitLoop
		If $l_h_Key = 0 Or TimerDiff($l_h_Key) > 500 Then
			ControlSend($l_h_Wnd, "", "", "{RIGHT}")
			$l_h_Key = TimerInit()
		EndIf
	WEnd
	Local $l_f_Screen = TimerDiff($l_h_Timer)
	If Not GUI_EnterCharacter($l_h_Wnd, $a_s_Name, True) Then Return Inv_RelogFailed("entering, error " & @error, $l_h_Timer)
	Local $l_h_In = TimerInit()
	While Not (Inv_CurrentName() = $a_s_Name) And TimerDiff($l_h_In) < 2000
		Sleep(50)
	WEnd
	If Not (Inv_CurrentName() = $a_s_Name) Then Return Inv_RelogFailed("in as '" & Inv_CurrentName() & "'", $l_h_Timer)
	AddOns_Out("[INFO] Inventory: logged in after " & Round(TimerDiff($l_h_Timer) / 1000, 1) & " s (character select after " & Round($l_f_Screen / 1000, 1) & " s)")
	Return True
EndFunc   ;==>Inv_Relog

Func Inv_RelogFailed($a_s_Step, $a_h_Timer)
	AddOns_Out("[WARN] Switching failed at: " & $a_s_Step & ", after " & Round(TimerDiff($a_h_Timer) / 1000, 1) & " s; status code " & Core_GetStatusCode() & _
		", game " & (ProcessExists($g_i_GWProcessId) ? "open" : "closed") & ", map " & Map_GetMapID())
	Return False
EndFunc   ;==>Inv_RelogFailed

Func Inv_SwitchCharacter($a_s_Name)
	If AddOns_GWRunning() And Inv_CurrentName() = $a_s_Name Then Return Inv_WaitLoaded()
	Inv_Status("Switching to " & $a_s_Name)
	Local $l_b_In = False
	If AddOns_GWRunning() Then
		If Ui_GetRenderDisabled() Then Ui_ToggleRendering() ; character select does not take keys without rendering
		$l_b_In = Inv_Relog($a_s_Name)
	EndIf
	; Fallback: a fresh client on the same login, picking the character at character select.
	For $l_i_Attempt = 1 To 2
		If $l_b_In Or Inv_Cancelled() Then ExitLoop
		Inv_Status("Restarting the game for " & $a_s_Name)
		GUI_CloseOwnedGameClients()
		Sleep(20000) ; the server keeps the old session for a moment
		ResetVariables()
		If GUI_StartBot(Supply_CharacterName(), True, $a_s_Name) Then
			EnableWinEventHook()
			$l_b_In = (Inv_CurrentName() = $a_s_Name)
		EndIf
	Next
	If Not $l_b_In Then Return False
	GUI_RenderingCheck()
	Return Inv_WaitLoaded()
EndFunc   ;==>Inv_SwitchCharacter

Func Inv_RunScan($a_s_Base)
	Local $l_as_Names = $g_as_InvRoster
	If UBound($l_as_Names) = 0 Then
		Inv_Error("The character list could not be read; only " & $a_s_Base & " was scanned")
		Dim $l_as_Names[1] = [$a_s_Base]
	EndIf
	; The character that is logged in goes first.
	Local $l_i_Done = 0, $l_i_Total = UBound($l_as_Names)
	For $l_i_Pass = 0 To 1
		For $i = 0 To $l_i_Total - 1
			If ($l_as_Names[$i] = $a_s_Base) <> ($l_i_Pass = 0) Then ContinueLoop
			If Inv_Cancelled() Then
				Inv_Status("Scan cancelled after " & $l_i_Done & " of " & $l_i_Total & " characters")
				Return "cancelled"
			EndIf
			If Not Inv_SwitchCharacter($l_as_Names[$i]) Then
				If Not Inv_Cancelled() Then Inv_Error("Could not log in " & $l_as_Names[$i])
				ContinueLoop
			EndIf
			Inv_Status("Reading " & $l_as_Names[$i] & " (" & ($l_i_Done + 1) & " of " & $l_i_Total & ")")
			If Inv_Snapshot() Then
				$l_i_Done += 1
				$g_s_InvJobScanned &= "scanned" & @TAB & $l_as_Names[$i] & @CRLF
			Else
				Inv_Error("Could not read the bags of " & $l_as_Names[$i])
			EndIf
		Next
	Next
	Inv_Status("Scanned " & $l_i_Done & " of " & $l_i_Total & " characters")
	Return $l_i_Done > 0 ? "done" : "failed"
EndFunc   ;==>Inv_RunScan
#EndRegion InventoryJob

#Region InventoryTrade
Func Inv_DistrictLabel()
	Local $l_s_Name = "region " & $g_i_InvJobRegion
	Switch $g_i_InvJobRegion
		Case 0
			$l_s_Name = "American English"
		Case -2
			$l_s_Name = "International"
		Case 1
			$l_s_Name = "Korean"
		Case 3
			$l_s_Name = "Chinese"
		Case 4
			$l_s_Name = "Japanese"
		Case 2
			Switch $g_i_InvJobLanguage
				Case 0
					$l_s_Name = "European English"
				Case 2
					$l_s_Name = "European French"
				Case 3
					$l_s_Name = "European German"
				Case 4
					$l_s_Name = "European Italian"
				Case 5
					$l_s_Name = "European Spanish"
				Case 9
					$l_s_Name = "European Polish"
				Case 10
					$l_s_Name = "European Russian"
			EndSwitch
	EndSwitch
	Return $l_s_Name & " " & Map_GetCharacterInfo("DistrictNumber")
EndFunc   ;==>Inv_DistrictLabel

Func Inv_InTemple()
	Return Map_GetMapID() = $GC_I_MAP_ID_GREAT_TEMPLE_OF_BALTHAZAR And Map_GetCharacterInfo("Region") = $g_i_InvJobRegion _
		And Map_GetCharacterInfo("Language") = $g_i_InvJobLanguage _
		And ($g_i_InvJobDistrict = 0 Or Map_GetCharacterInfo("DistrictNumber") = $g_i_InvJobDistrict)
EndFunc   ;==>Inv_InTemple

Func Inv_GoTemple()
	For $l_i_Attempt = 1 To 3
		If Inv_InTemple() Then Return True
		If Inv_Cancelled() Or Not AddOns_GWRunning() Then Return False
		Map_InitMapIsLoaded()
		Ui_MoveMap($GC_I_MAP_ID_GREAT_TEMPLE_OF_BALTHAZAR, $g_i_InvJobRegion, $g_i_InvJobLanguage, $g_i_InvJobDistrict)
		Map_WaitMapIsLoaded(30000)
		Local $l_h_There = TimerInit()
		While Not Inv_InTemple() And TimerDiff($l_h_There) < 1500
			Sleep(50)
		WEnd
	Next
	; A district number that does not exist puts us in another one: the status names the real one.
	Return Map_GetMapID() = $GC_I_MAP_ID_GREAT_TEMPLE_OF_BALTHAZAR And Map_GetCharacterInfo("Region") = $g_i_InvJobRegion
EndFunc   ;==>Inv_GoTemple

; AgentID of the player with exactly this name in the district; 0 = not here (or out of sight).
Func Inv_FindPlayer($a_s_Name)
	Local $l_p_Players = World_GetWorldInfo("PlayerArray"), $l_i_Size = World_GetWorldInfo("PlayerArraySize")
	If $l_p_Players = 0 Or $l_i_Size > 1000 Then Return 0
	For $i = 1 To $l_i_Size - 1
		Local $l_p_Player = $l_p_Players + $i * $GC_I_STRIDE_WORLD_PLAYER_ARRAY
		Local $l_i_Agent = Memory_Read($l_p_Player, "dword")
		If $l_i_Agent = 0 Then ContinueLoop
		Local $l_p_Name = Memory_Read($l_p_Player + $GC_I_OFFSET_PLAYER_NAME, "ptr")
		If $l_p_Name = 0 Then ContinueLoop
		If StringStripWS(Memory_Read($l_p_Name, "wchar[20]"), 3) = $a_s_Name And Agent_GetAgentPtr($l_i_Agent) <> 0 Then Return $l_i_Agent
	Next
	Return 0
EndFunc   ;==>Inv_FindPlayer

; #TRADER FRIENDS#
; The hub writes the Registered Traders to Config\traders.txt, one name per line. Every bot keeps them on its account's friend
; list, because a friend entry shows which character that account is playing now: that is how any character of a registered
; trader's account is recognized. Log\trader_accounts.ini remembers each trader's account id, for friends saved under another name.
Func Inv_Traders()
	Local $l_as_Names = StringSplit(StringStripCR(FileRead(@ScriptDir & "\Config\traders.txt")), @LF, 2)
	Local $l_as_Out[0]
	For $i = -1 To UBound($l_as_Names) - 1
		Local $l_s_Name = StringStripWS($i = -1 ? $g_s_InvJobPartner : $l_as_Names[$i], 3)
		If $i = -1 And $g_b_InvJobOnce Then ContinueLoop
		If $i = -1 And UBound($g_av2_InvJobItems) > 0 Then
			If $g_av2_InvJobItems[0][$GC_I_INVJOB_OP] <> "" Then ContinueLoop ; trades between our own bots need no friend entry
		EndIf
		If Not StringRegExp($l_s_Name, "^[A-Za-z][A-Za-z' -]{1,18}$") Then ContinueLoop
		If $i > -1 And $l_s_Name == $g_s_InvJobPartner Then ContinueLoop
		ReDim $l_as_Out[UBound($l_as_Out) + 1]
		$l_as_Out[UBound($l_as_Out) - 1] = $l_s_Name
	Next
	Return $l_as_Out
EndFunc   ;==>Inv_Traders

; Friend entry of the account a trader's name belongs to (0 = not on the friend list).
Func Inv_TraderFriend($a_s_Trader)
	If $g_p_FriendList = 0 Then Return 0
	Local $l_p_Array = Memory_Read($g_p_FriendList, "ptr"), $l_i_Size = Memory_Read($g_p_FriendList + 0x8, "dword")
	If $l_p_Array = 0 Or $l_i_Size > 1000 Then Return 0
	Local $l_s_Known = IniRead($GC_S_INV_TRADER_ACCOUNTS, "Accounts", $a_s_Trader, "")
	For $i = 0 To $l_i_Size - 1
		Local $l_p_Friend = Memory_Read($l_p_Array + 0x4 * $i, "ptr")
		If $l_p_Friend = 0 Then ContinueLoop
		If Memory_Read($l_p_Friend, "dword") <> $GC_I_FRIEND_TYPE_FRIEND Then ContinueLoop
		Local $l_s_Account = Inv_FriendAccount($l_p_Friend)
		If ($l_s_Known <> "" And $l_s_Account = $l_s_Known) Or Memory_Read($l_p_Friend + 0x18, "wchar[20]") == $a_s_Trader _
			Or Memory_Read($l_p_Friend + $GC_I_INV_FRIEND_PLAYING, "wchar[20]") == $a_s_Trader Then
			If $l_s_Known = "" And $l_s_Account <> "" Then IniWrite($GC_S_INV_TRADER_ACCOUNTS, "Accounts", $a_s_Trader, $l_s_Account)
			Return $l_p_Friend
		EndIf
	Next
	Return 0
EndFunc   ;==>Inv_TraderFriend

; Account id of a friend entry as hex, "" when it is empty.
Func Inv_FriendAccount($a_p_Friend)
	Local $l_s_Account = ""
	For $i = 0 To 3
		$l_s_Account &= Hex(Memory_Read($a_p_Friend + 0x8 + 4 * $i, "dword"), 8)
	Next
	Return StringRegExp($l_s_Account, "^0*$") ? "" : $l_s_Account
EndFunc   ;==>Inv_FriendAccount

; Keeps the friend list like the Registered Traders: adds who is missing and removes who was taken off the list. Cheap when
; nothing changed; $a_b_Now skips the wait between two checks and tries names again that could not be added earlier.
Func Inv_SyncTraders($a_b_Now = False)
	Static $s_h_Last = 0
	If $g_b_InvFriendsBusy Then Return
	If Not $a_b_Now And $s_h_Last <> 0 And TimerDiff($s_h_Last) < $GC_I_INV_FRIENDS_MS Then Return
	If Not AddOns_GWRunning() Or Not Inv_Loaded() Then Return
	$s_h_Last = TimerInit()
	$g_b_InvFriendsBusy = True
	Inv_DropFriends()
	Inv_AddFriends($a_b_Now, True)
	$g_b_InvFriendsBusy = False
EndFunc   ;==>Inv_SyncTraders

; Runs every second next to whatever the bot is doing (AdlibRegister): a changed list is carried out at once, also in the
; middle of a farm run. Never waits for the server; it looks again a second later instead.
Func Inv_TraderTick()
	Static $s_s_List = Default, $s_h_Changed = 0
	If Not $g_b_InvDeskReady Or $g_b_InvFriendsBusy Or Not AddOns_GWRunning() Then Return
	If Map_GetMapID() = 0 Or $g_p_FriendList = 0 Then Return ; loading
	Local $l_s_List = Inv_TraderList()
	If @error Then Return
	If Not ($l_s_List == $s_s_List) Then
		If Not IsKeyword($s_s_List) Then $s_h_Changed = TimerInit() ; the main loop takes care of the list found at the start
		$s_s_List = $l_s_List
	EndIf
	If $s_h_Changed = 0 Then Return
	If TimerDiff($s_h_Changed) > 20000 Then $s_h_Changed = 0
	$g_b_InvFriendsBusy = True
	Inv_DropFriends()
	Inv_AddFriends(False, False)
	$g_b_InvFriendsBusy = False
EndFunc   ;==>Inv_TraderTick

; Config\traders.txt as text; @error when it cannot be read, which must not look like an empty list.
Func Inv_TraderList()
	Local $l_h_File = FileOpen(@ScriptDir & "\Config\traders.txt", 0)
	If $l_h_File = -1 Then Return SetError(1, 0, "")
	Local $l_s_Text = FileRead($l_h_File)
	FileClose($l_h_File)
	Return SetError(0, 0, $l_s_Text)
EndFunc   ;==>Inv_TraderList

; The traders this account had as friends: Log\friends_<character>.ini, name = account id. Whoever is in there but no longer
; registered is to be removed, also when that happened while this bot was closed.
Func Inv_FriendsPath()
	Return @ScriptDir & "\Log\friends_" & Supply_CharacterFileKey() & ".ini"
EndFunc   ;==>Inv_FriendsPath

Func Inv_FriendByAccount($a_s_Account)
	Local $l_p_Array = Memory_Read($g_p_FriendList, "ptr"), $l_i_Size = Memory_Read($g_p_FriendList + 0x8, "dword")
	If $l_p_Array = 0 Or $l_i_Size = 0 Or $l_i_Size > 1000 Then Return SetError(1, 0, 0) ; not loaded, or nobody left
	For $i = 0 To $l_i_Size - 1
		Local $l_p_Friend = Memory_Read($l_p_Array + 0x4 * $i, "ptr")
		If $l_p_Friend = 0 Then ContinueLoop
		If Memory_Read($l_p_Friend, "dword") = $GC_I_FRIEND_TYPE_FRIEND And Inv_FriendAccount($l_p_Friend) = $a_s_Account Then Return $l_p_Friend
	Next
	Return 0
EndFunc   ;==>Inv_FriendByAccount

; The same call the game makes for its own Remove button: account id, saved name, 0. (GwAu3's Friend_RemoveFriend leaves the
; last one unset.) The name is read from the friend entry itself.
Func Inv_RemoveFriend($a_p_Friend)
	If Memory_GetValue("RemoveFriend") = 0 Then Return False
	Local $l_d_Id = DllStructCreate("byte[16]", DllStructGetPtr($g_d_RemoveFriend, 2)), $l_d_Words = DllStructCreate("dword[4]", DllStructGetPtr($l_d_Id))
	For $i = 0 To 3
		DllStructSetData($l_d_Words, 1, Memory_Read($a_p_Friend + 0x8 + 4 * $i, "dword"), $i + 1)
	Next
	DllStructSetData($g_d_RemoveFriend, 3, $a_p_Friend + 0x18)
	DllStructSetData($g_d_RemoveFriend, 4, 0)
	Core_Enqueue($g_p_RemoveFriend, DllStructGetSize($g_d_RemoveFriend))
	Return True
EndFunc   ;==>Inv_RemoveFriend

Func Inv_DropFriends()
	Static $s_m_Gone[], $s_m_Tries[], $s_m_TriedAt[]
	Local $l_s_Path = Inv_FriendsPath(), $l_as2_Had = IniReadSection($l_s_Path, "Friends")
	If @error Then Return
	Inv_TraderList()
	If @error Then Return
	Local $l_as_Traders = Inv_Traders()
	For $i = 1 To $l_as2_Had[0][0]
		Local $l_s_Name = $l_as2_Had[$i][0], $l_s_Account = $l_as2_Had[$i][1], $l_s_Keeper = ""
		For $k = 0 To UBound($l_as_Traders) - 1
			If $l_as_Traders[$k] = $l_s_Name Or IniRead($GC_S_INV_TRADER_ACCOUNTS, "Accounts", $l_as_Traders[$k], "") = $l_s_Account Then $l_s_Keeper = $l_as_Traders[$k]
			If $l_s_Keeper = $l_s_Name Then ExitLoop
		Next
		If $l_s_Keeper = $l_s_Name Then
			If MapExists($s_m_Gone, $l_s_Name) Then MapRemove($s_m_Gone, $l_s_Name)
			ContinueLoop
		EndIf
		; Missing twice in a row, a moment apart, before anybody is removed.
		If Not MapExists($s_m_Gone, $l_s_Name) Then
			$s_m_Gone[$l_s_Name] = TimerInit()
			$s_m_Tries[$l_s_Name] = 0
			$s_m_TriedAt[$l_s_Name] = 0
			ContinueLoop
		EndIf
		If TimerDiff($s_m_Gone[$l_s_Name]) < 900 Then ContinueLoop
		If $l_s_Keeper = "" Then
			Local $l_p_Friend = Inv_FriendByAccount($l_s_Account)
			If @error And $s_m_Tries[$l_s_Name] = 0 Then ContinueLoop
			If $l_p_Friend <> 0 Then
				If $s_m_Tries[$l_s_Name] >= 3 Or ($s_m_Tries[$l_s_Name] > 0 And TimerDiff($s_m_TriedAt[$l_s_Name]) < 5000) Then ContinueLoop
				If $s_m_Tries[$l_s_Name] = 2 Then AddOns_Out("[WARN] " & $l_s_Name & " is still on the friend list; last try to remove that friend")
				$s_m_Tries[$l_s_Name] += 1
				$s_m_TriedAt[$l_s_Name] = TimerInit()
				Inv_RemoveFriend($l_p_Friend)
				ContinueLoop
			EndIf
			AddOns_Out("[INFO] Removed " & $l_s_Name & " from the friend list: no longer a registered trader")
		Else
			AddOns_Out("[INFO] " & $l_s_Name & " is no longer a registered trader; the friend stays because of " & $l_s_Keeper & ", the same account")
		EndIf
		IniDelete($l_s_Path, "Friends", $l_s_Name)
		MapRemove($s_m_Gone, $l_s_Name)
		; Registered again later: start afresh.
		If MapExists($g_m_InvFriendTries, $l_s_Name) Then MapRemove($g_m_InvFriendTries, $l_s_Name)
		If MapExists($g_m_InvFriendSeen, $l_s_Name) Then MapRemove($g_m_InvFriendSeen, $l_s_Name)
	Next
EndFunc   ;==>Inv_DropFriends

; $a_b_Wait: give the server up to 4 seconds to answer; otherwise the next call sees the result.
Func Inv_AddFriends($a_b_Now, $a_b_Wait)
	Local $l_as_Traders = Inv_Traders(), $l_s_List = @CRLF & Inv_TraderList() & @CRLF
	For $i = 0 To UBound($l_as_Traders) - 1
		Local $l_s_Name = $l_as_Traders[$i], $l_b_Own = (Inv_CurrentName() = $l_s_Name)
		For $k = 0 To UBound($g_as_InvRoster) - 1
			If $g_as_InvRoster[$k] = $l_s_Name Then $l_b_Own = True
		Next
		If $l_b_Own Then ContinueLoop
		If Inv_FriendKnown($l_s_Name, $l_s_List) Then ContinueLoop
		If MapExists($g_m_InvFriendTries, $l_s_Name) Then
			Local $l_f_Since = TimerDiff($g_m_InvFriendTriedAt[$l_s_Name])
			If $g_m_InvFriendTries[$l_s_Name] = 1 And $l_f_Since > 4000 And Not MapExists($g_m_InvFriendWarned, $l_s_Name) Then
				$g_m_InvFriendWarned[$l_s_Name] = True
				AddOns_Out("[WARN] Could not add " & $l_s_Name & " to the friend list. If that account is already a friend under another character, play " & $l_s_Name & " once while this bot runs; otherwise check the name")
			EndIf
			; The server says no without a reason we can read: ask again only at the next trade, at most once a minute.
			If $l_f_Since < 60000 Or ($g_m_InvFriendTries[$l_s_Name] >= 3 And Not $a_b_Now) Then ContinueLoop
		Else
			$g_m_InvFriendTries[$l_s_Name] = 0
		EndIf
		If Memory_GetValue("AddFriend") = 0 Then Return
		$g_m_InvFriendTries[$l_s_Name] += 1
		$g_m_InvFriendTriedAt[$l_s_Name] = TimerInit()
		Friend_AddFriend($l_s_Name, $l_s_Name)
		If Not $a_b_Wait Then Return ; one per second, so that a fight goes on in between
		Local $l_h_Timer = TimerInit()
		Do
			Sleep(100)
		Until Inv_FriendKnown($l_s_Name, $l_s_List) Or TimerDiff($l_h_Timer) > 4000 Or Not AddOns_GWRunning()
	Next
EndFunc   ;==>Inv_AddFriends

; Is this trader on the friend list? Says so once and remembers it for the day the trader is taken off the list.
Func Inv_FriendKnown($a_s_Name, $a_s_List)
	Local $l_p_Friend = Inv_TraderFriend($a_s_Name)
	If $l_p_Friend = 0 Then Return False
	If MapExists($g_m_InvFriendSeen, $a_s_Name) Then Return True
	Local $l_s_Account = Inv_FriendAccount($l_p_Friend)
	If $l_s_Account = "" Then Return True ; not complete yet
	$g_m_InvFriendSeen[$a_s_Name] = True
	If MapExists($g_m_InvFriendTries, $a_s_Name) Then
		AddOns_Out("[INFO] Added registered trader " & $a_s_Name & " to the friend list")
	Else
		AddOns_Out("[INFO] Registered trader " & $a_s_Name & " is on the friend list as " & Memory_Read($l_p_Friend + 0x18, "wchar[20]"))
	EndIf
	; Only names of the list: a trade's partner alone is never removed.
	If StringInStr(StringReplace($a_s_List, @CR, @LF), @LF & $a_s_Name & @LF) Then IniWrite(Inv_FriendsPath(), "Friends", $a_s_Name, $l_s_Account)
	Return True
EndFunc   ;==>Inv_FriendKnown

; Character the trader's account is playing now; "" when it is offline or not a friend.
Func Inv_TraderPlaying($a_s_Trader)
	Local $l_p_Friend = Inv_TraderFriend($a_s_Trader)
	If $l_p_Friend = 0 Then Return ""
	If Memory_Read($l_p_Friend + 0x4, "dword") = $GC_I_FRIEND_STATUS_OFFLINE Then Return ""
	Return StringStripWS(Memory_Read($l_p_Friend + $GC_I_INV_FRIEND_PLAYING, "wchar[20]"), 3)
EndFunc   ;==>Inv_TraderPlaying

; The trader next to us: the registered character itself or whichever character its account is playing.
Func Inv_FindPartner()
	Local $l_i_Agent = Inv_FindPlayer($g_s_InvJobPartner)
	If $l_i_Agent <> 0 Then Return $l_i_Agent
	If $g_b_InvJobOnce Then Return 0
	Local $l_s_Playing = Inv_TraderPlaying($g_s_InvJobPartner)
	Return $l_s_Playing = "" ? 0 : Inv_FindPlayer($l_s_Playing)
EndFunc   ;==>Inv_FindPartner

Func Inv_TradeOpen()
	Return BitAND(Trade_GetTradeInfo("Flags"), $GC_I_TRADE_FLAG_ACTIVE) <> 0
EndFunc   ;==>Inv_TradeOpen

Func Inv_TradeWithPartner()
	If Not Inv_TradeOpen() Then Return False
	Local $l_s_Name = StringStripWS(Trade_GetTradeInfo("PartnerName"), 3)
	If $l_s_Name = "" Then Return False
	If $l_s_Name = $g_s_InvJobPartner Or $l_s_Name == $g_s_InvPartnerNow Then Return True
	If $g_b_InvJobOnce Then Return False
	If Not (Inv_TraderPlaying($g_s_InvJobPartner) == $l_s_Name) Then Return False
	$g_s_InvPartnerNow = $l_s_Name ; checked once per trade window: the friend list may flicker in between
	Return True
EndFunc   ;==>Inv_TradeWithPartner

Func Inv_BatchHas(ByRef $a_av2_Batch, $a_i_ItemID)
	For $i = 0 To UBound($a_av2_Batch) - 1
		If $a_av2_Batch[$i][$GC_I_INVROW_ITEMID] = $a_i_ItemID Then Return True
	Next
	Return False
EndFunc   ;==>Inv_BatchHas

Func Inv_BatchAdd(ByRef $a_av2_Batch, $a_i_ItemID, $a_i_Quantity, $a_i_Job, $a_i_Bag, $a_i_Slot, $a_b_Chest)
	Local $l_i_Row = UBound($a_av2_Batch)
	ReDim $a_av2_Batch[$l_i_Row + 1][$GC_I_INVROW_COLS]
	$a_av2_Batch[$l_i_Row][$GC_I_INVROW_ITEMID] = $a_i_ItemID
	$a_av2_Batch[$l_i_Row][$GC_I_INVROW_QTY] = $a_i_Quantity
	$a_av2_Batch[$l_i_Row][$GC_I_INVROW_JOB] = $a_i_Job
	$a_av2_Batch[$l_i_Row][$GC_I_INVROW_BAG] = $a_i_Bag
	$a_av2_Batch[$l_i_Row][$GC_I_INVROW_SLOT] = $a_i_Slot
	$a_av2_Batch[$l_i_Row][$GC_I_INVROW_CHEST] = $a_b_Chest
EndFunc   ;==>Inv_BatchAdd

; Same item as the job line asks for: model, dye, mods and customization (trade jobs never ask for customized items).
Func Inv_Matches($a_p_Item, $a_i_Job)
	If Item_GetItemInfoByPtr($a_p_Item, "ModelID") <> $g_av2_InvJobItems[$a_i_Job][$GC_I_INVJOB_MODEL] Then Return False
	If Item_GetItemInfoByPtr($a_p_Item, "ExtraID") <> $g_av2_InvJobItems[$a_i_Job][$GC_I_INVJOB_EXTRA] Then Return False
	Local $l_b_Custom = (Item_GetItemInfoByPtr($a_p_Item, "Customized") <> 0)
	If $l_b_Custom <> $g_av2_InvJobItems[$a_i_Job][$GC_I_INVJOB_CUSTOM] Then Return False
	If $l_b_Custom And Not (Inv_CustomizedFor($a_p_Item) == $g_av2_InvJobItems[$a_i_Job][$GC_I_INVJOB_OWNER]) Then Return False
	Return StringTrimLeft(String(Item_GetModStruct($a_p_Item)), 2) = $g_av2_InvJobItems[$a_i_Job][$GC_I_INVJOB_MOD]
EndFunc   ;==>Inv_Matches

; Moves up to $a_i_Quantity out of the chest into a free bag slot. Returns the item id, 0 when it did not arrive.
Func Inv_Withdraw($a_p_Item, $a_i_Quantity, ByRef $a_i_Bag, ByRef $a_i_Slot)
	Local $l_ai_Free = AddOns_GetEmptyInventorySlot()
	If $l_ai_Free[0] = 0 Then Return SetError(1, 0, 0)
	Local $l_i_Model = Item_GetItemInfoByPtr($a_p_Item, "ModelID")
	Item_MoveItem_($a_p_Item, $l_ai_Free[0], $l_ai_Free[1], $a_i_Quantity)
	Local $l_h_Timer = TimerInit(), $l_p_Bag = 0
	Do
		Sleep(50)
		$l_p_Bag = Item_GetItemBySlot($l_ai_Free[0], $l_ai_Free[1])
	Until $l_p_Bag <> 0 Or TimerDiff($l_h_Timer) > 5000 + Other_GetPing()
	If $l_p_Bag = 0 Then Return SetError(2, 0, 0)
	Sleep(100)
	If Item_GetItemInfoByPtr($l_p_Bag, "ModelID") <> $l_i_Model Or Item_GetItemInfoByPtr($l_p_Bag, "Quantity") <> $a_i_Quantity Then Return SetError(2, 0, 0)
	$a_i_Bag = $l_ai_Free[0]
	$a_i_Slot = $l_ai_Free[1]
	Return Item_GetItemInfoByPtr($l_p_Bag, "ItemID")
EndFunc   ;==>Inv_Withdraw

; ----- Full bags: other items wait in the chest until the trade is over -----
Global $g_av2_InvParked[0][6] ; what it is, chest pane and slot, bag and slot it came from, exchanged with a chest item

; Tells two items apart without their id. "" = the slot is empty.
Func Inv_SlotKey($a_i_Bag, $a_i_Slot)
	Local $l_p_Item = Item_GetItemBySlot($a_i_Bag, $a_i_Slot)
	If $l_p_Item = 0 Then Return ""
	Return Item_GetItemInfoByPtr($l_p_Item, "ModelID") & "|" & Item_GetItemInfoByPtr($l_p_Item, "ExtraID") & "|" & _
		Item_GetItemInfoByPtr($l_p_Item, "Quantity") & "|" & Item_GetModStruct($l_p_Item)
EndFunc   ;==>Inv_SlotKey

; Moves a whole slot. Something in the target slot changes places with it.
Func Inv_MoveWhole($a_i_Bag, $a_i_Slot, $a_i_ToBag, $a_i_ToSlot)
	Local $l_s_Item = Inv_SlotKey($a_i_Bag, $a_i_Slot), $l_s_Other = Inv_SlotKey($a_i_ToBag, $a_i_ToSlot)
	If $l_s_Item = "" Or $l_s_Item = $l_s_Other Then Return False
	Item_MoveItem_(Item_GetItemBySlot($a_i_Bag, $a_i_Slot), $a_i_ToBag, $a_i_ToSlot)
	Local $l_h_Timer = TimerInit()
	Do
		Sleep(50)
		If Inv_SlotKey($a_i_ToBag, $a_i_ToSlot) = $l_s_Item And Inv_SlotKey($a_i_Bag, $a_i_Slot) = $l_s_Other Then Return True
	Until TimerDiff($l_h_Timer) > 3000 + Other_GetPing() Or Not AddOns_GWRunning()
	Return False
EndFunc   ;==>Inv_MoveWhole

; Puts one item that has nothing to do with the job into the chest. With the chest full as well it can change places with the
; chest item in $a_i_Pane, $a_i_PaneSlot, which is then in $a_i_Bag, $a_i_Slot. False = nothing could make room.
Func Inv_Park(ByRef $a_av2_Batch, ByRef $a_i_Bag, ByRef $a_i_Slot, $a_i_Pane = 0, $a_i_PaneSlot = 0)
	Local $l_av2_Items = Item_GetInventoryArray(True, True, True, True), $l_i_Failed = 0
	For $i = UBound($l_av2_Items) - 1 To 0 Step -1
		If $l_i_Failed >= 3 Or Not AddOns_GWRunning() Then ExitLoop
		If Inv_BatchHas($a_av2_Batch, $l_av2_Items[$i][$GC_I_INVENTORY_ITEMID]) Then ContinueLoop
		Local $l_b_Wanted = False
		For $j = 0 To UBound($g_av2_InvJobItems) - 1
			If Inv_Matches($l_av2_Items[$i][$GC_I_INVENTORY_PTR], $j) Then $l_b_Wanted = True
		Next
		If $l_b_Wanted Then ContinueLoop
		$a_i_Bag = $l_av2_Items[$i][$GC_I_INVENTORY_BAG]
		$a_i_Slot = $l_av2_Items[$i][$GC_I_INVENTORY_SLOT]
		Local $l_i_Pane = $a_i_Pane, $l_i_PaneSlot = $a_i_PaneSlot, $l_s_Key = Inv_SlotKey($a_i_Bag, $a_i_Slot), $l_b_Moved
		If $a_i_Pane = 0 Then
			Local $l_ai_Free = AddOns_GetEmptyStorageSlot()
			If $l_ai_Free[0] = 0 Then Return False
			$l_i_Pane = $l_ai_Free[0]
			$l_i_PaneSlot = $l_ai_Free[1]
			$l_b_Moved = Inv_MoveWhole($a_i_Bag, $a_i_Slot, $l_i_Pane, $l_i_PaneSlot)
		Else
			$l_b_Moved = Inv_MoveWhole($l_i_Pane, $l_i_PaneSlot, $a_i_Bag, $a_i_Slot)
		EndIf
		If Not $l_b_Moved Then
			$l_i_Failed += 1
			ContinueLoop
		EndIf
		Local $l_i_Row = UBound($g_av2_InvParked)
		ReDim $g_av2_InvParked[$l_i_Row + 1][6]
		$g_av2_InvParked[$l_i_Row][0] = $l_s_Key
		$g_av2_InvParked[$l_i_Row][1] = $l_i_Pane
		$g_av2_InvParked[$l_i_Row][2] = $l_i_PaneSlot
		$g_av2_InvParked[$l_i_Row][3] = $a_i_Bag
		$g_av2_InvParked[$l_i_Row][4] = $a_i_Slot
		$g_av2_InvParked[$l_i_Row][5] = ($a_i_Pane <> 0)
		If $l_i_Row = 0 Then AddOns_Out("[INFO] Inventory: the bags are full; other items wait in the chest meanwhile")
		Return True
	Next
	Return False
EndFunc   ;==>Inv_Park

; Free bag slots for what a player hands over. The chest must still have room for those items afterwards.
Func Inv_ParkFor($a_i_Slots)
	Local $l_av2_None[0][$GC_I_INVROW_COLS], $l_i_Bag, $l_i_Slot
	Local $l_i_Missing = $a_i_Slots - AddOns_GetEmptyInventorySlotCount()
	If $l_i_Missing > 0 And AddOns_GetEmptyStorageSlotCount() < $l_i_Missing + $a_i_Slots Then Return False
	For $i = 1 To $l_i_Missing
		If Not Inv_Park($l_av2_None, $l_i_Bag, $l_i_Slot) Then Return False
	Next
	Return True
EndFunc   ;==>Inv_ParkFor

; Everything goes back to the bags. $a_b_Swaps: only what changed places with a chest item that was not traded after all.
Func Inv_Unpark($a_b_Swaps = False)
	Local $l_i_Left = 0, $l_av2_Keep[0][6]
	For $i = UBound($g_av2_InvParked) - 1 To 0 Step -1
		Local $l_b_Taken = Inv_SlotKey($g_av2_InvParked[$i][3], $g_av2_InvParked[$i][4]) <> "", $l_b_Back = False
		If $a_b_Swaps And Not ($g_av2_InvParked[$i][5] And $l_b_Taken) Then
			ReDim $l_av2_Keep[UBound($l_av2_Keep) + 1][6]
			For $c = 0 To 5
				$l_av2_Keep[UBound($l_av2_Keep) - 1][$c] = $g_av2_InvParked[$i][$c]
			Next
			ContinueLoop
		EndIf
		Local $l_ai_To[2] = [$g_av2_InvParked[$i][3], $g_av2_InvParked[$i][4]]
		If $l_b_Taken And Not $a_b_Swaps Then $l_ai_To = AddOns_GetEmptyInventorySlot()
		If AddOns_GWRunning() And $l_ai_To[0] <> 0 And Inv_SlotKey($g_av2_InvParked[$i][1], $g_av2_InvParked[$i][2]) = $g_av2_InvParked[$i][0] Then _
			$l_b_Back = Inv_MoveWhole($g_av2_InvParked[$i][1], $g_av2_InvParked[$i][2], $l_ai_To[0], $l_ai_To[1])
		If Not $l_b_Back Then $l_i_Left += 1
	Next
	$g_av2_InvParked = $l_av2_Keep
	If $l_i_Left > 0 Then Inv_Error($l_i_Left & " bag item(s) of " & Inv_CurrentName() & " stayed in the chest")
EndFunc   ;==>Inv_Unpark

; Collects up to 7 trade slots of what $a_s_Who still has to hand over; the chest's items join in when $a_b_Chest is set.
Func Inv_BuildBatch($a_s_Who, $a_b_Chest)
	Local $l_av2_Batch[0][$GC_I_INVROW_COLS], $l_av2_Bags = 0, $l_av2_Chest = 0 ; read once, and again after something moved
	For $j = 0 To UBound($g_av2_InvJobItems) - 1
		Local $l_b_FromChest = ($g_av2_InvJobItems[$j][$GC_I_INVJOB_WHO] = $GC_S_INV_STORAGE)
		If $l_b_FromChest And Not $a_b_Chest Then ContinueLoop
		If Not $l_b_FromChest And Not ($g_av2_InvJobItems[$j][$GC_I_INVJOB_WHO] = $a_s_Who) Then ContinueLoop
		Local $l_i_Left = $g_av2_InvJobItems[$j][$GC_I_INVJOB_QTY] - $g_av2_InvJobItems[$j][$GC_I_INVJOB_DONE]
		If $l_i_Left <= 0 Then ContinueLoop
		Local $l_b_Layout = ($g_av2_InvJobItems[$j][$GC_I_INVJOB_OP] <> "") ; these leave material storage and untradable copies alone
		; Whole stacks are wanted: take the full ones first, so that they do not get split over more slots.
		For $l_i_Pass = (Mod($l_i_Left, 250) = 0 ? 0 : 1) To 1
		If $l_b_FromChest And Not IsArray($l_av2_Chest) Then $l_av2_Chest = Item_GetStorageArray(True)
		If Not $l_b_FromChest And Not IsArray($l_av2_Bags) Then $l_av2_Bags = Item_GetInventoryArray(True, True, True, True, True)
		Local $l_av2_Items = $l_b_FromChest ? $l_av2_Chest : $l_av2_Bags
		For $i = 0 To UBound($l_av2_Items) - 1
			If $l_b_FromChest And $l_b_Layout And $l_av2_Items[$i][$GC_I_INVENTORY_BAG] = $GC_I_INVENTORY_MATERIAL_STORAGE Then ContinueLoop
			If $l_i_Left <= 0 Or UBound($l_av2_Batch) >= $GC_I_INV_TRADE_SLOTS Then ExitLoop
			If $l_i_Pass = 0 And $l_av2_Items[$i][$GC_I_INVENTORY_QUANTITY] < 250 Then ContinueLoop
			If $l_av2_Items[$i][$GC_I_INVENTORY_MODELID] <> $g_av2_InvJobItems[$j][$GC_I_INVJOB_MODEL] Then ContinueLoop
			Local $l_p_Item = $l_av2_Items[$i][$GC_I_INVENTORY_PTR]
			If Inv_BatchHas($l_av2_Batch, $l_av2_Items[$i][$GC_I_INVENTORY_ITEMID]) Or Not Inv_Matches($l_p_Item, $j) Then ContinueLoop
			If $l_b_Layout And BitAND(Item_GetItemInfoByPtr($l_p_Item, "Interaction"), 0x100) <> 0 Then ContinueLoop
			Local $l_i_Stack = $l_av2_Items[$i][$GC_I_INVENTORY_QUANTITY]
			If Not $l_b_FromChest Then
				Local $l_i_Take = $l_i_Left < $l_i_Stack ? $l_i_Left : $l_i_Stack
				Inv_BatchAdd($l_av2_Batch, $l_av2_Items[$i][$GC_I_INVENTORY_ITEMID], $l_i_Take, $j, $l_av2_Items[$i][$GC_I_INVENTORY_BAG], $l_av2_Items[$i][$GC_I_INVENTORY_SLOT], False)
				$l_i_Left -= $l_i_Take
				ContinueLoop
			EndIf
			; Material storage holds more than one stack per slot.
			While $l_i_Stack > 0 And $l_i_Left > 0 And UBound($l_av2_Batch) < $GC_I_INV_TRADE_SLOTS
				$l_i_Take = $l_i_Left < $l_i_Stack ? $l_i_Left : $l_i_Stack
				If $l_i_Take > 250 Then $l_i_Take = 250
				Local $l_i_Bag = 0, $l_i_Slot = 0
				$l_av2_Bags = 0
				$l_av2_Chest = 0
				Local $l_i_ItemID = Inv_Withdraw($l_p_Item, $l_i_Take, $l_i_Bag, $l_i_Slot)
				Local $l_i_Full = @error
				If $l_i_Full = 1 And Inv_Park($l_av2_Batch, $l_i_Bag, $l_i_Slot) Then
					$l_i_ItemID = Inv_Withdraw($l_p_Item, $l_i_Take, $l_i_Bag, $l_i_Slot)
					$l_i_Full = @error
				ElseIf $l_i_Full = 1 And $l_i_Take = $l_av2_Items[$i][$GC_I_INVENTORY_QUANTITY] And $l_av2_Items[$i][$GC_I_INVENTORY_BAG] >= $GC_I_INVENTORY_STORAGE1 Then
					; No free slot anywhere: the two items change places. (Material storage takes no other items.)
					If Inv_Park($l_av2_Batch, $l_i_Bag, $l_i_Slot, $l_av2_Items[$i][$GC_I_INVENTORY_BAG], $l_av2_Items[$i][$GC_I_INVENTORY_SLOT]) Then
						$l_i_ItemID = Item_GetItemInfoByPtr(Item_GetItemBySlot($l_i_Bag, $l_i_Slot), "ItemID")
						$l_i_Full = 0
					EndIf
				EndIf
				If $l_i_Full = 1 Then
					If UBound($l_av2_Batch) = 0 Then Inv_Error("Neither the bags of " & $a_s_Who & " nor the chest have room to take out the chest's items")
					Return $l_av2_Batch
				EndIf
				If $l_i_ItemID = 0 Then
					Inv_Error("Taking " & $g_av2_InvJobItems[$j][$GC_I_INVJOB_NAME] & " out of the chest failed")
					Return $l_av2_Batch
				EndIf
				Inv_BatchAdd($l_av2_Batch, $l_i_ItemID, $l_i_Take, $j, $l_i_Bag, $l_i_Slot, True)
				$l_i_Left -= $l_i_Take
				$l_i_Stack -= $l_i_Take
			WEnd
		Next
		Next
	Next
	Return $l_av2_Batch
EndFunc   ;==>Inv_BuildBatch

; The trade window must hold exactly the batch, nothing more: checked before submitting and again before accepting.
Func Inv_OfferMatches(ByRef $a_av2_Batch)
	If Trade_GetTradeInfo("PlayerItemCount") <> UBound($a_av2_Batch) Or Trade_GetTradeInfo("PlayerGold") <> 0 Then Return False
	For $i = 0 To UBound($a_av2_Batch) - 1
		Local $l_b_Found = False
		For $k = 0 To UBound($a_av2_Batch) - 1
			If Trade_GetPlayerTradeItemsInfo($k, "ItemID") = $a_av2_Batch[$i][$GC_I_INVROW_ITEMID] And _
				Trade_GetPlayerTradeItemsInfo($k, "Quantity") = $a_av2_Batch[$i][$GC_I_INVROW_QTY] Then $l_b_Found = True
		Next
		If Not $l_b_Found Then Return False
	Next
	Return True
EndFunc   ;==>Inv_OfferMatches

; Stack size in our bags of every batch item before the trade; after it, each must have shrunk by what was offered.
Func Inv_BatchQuantities(ByRef $a_av2_Batch)
	Local $l_ai_Quantity[UBound($a_av2_Batch)]
	Local $l_av2_Items = Item_GetInventoryArray(True, True, True, True, True)
	For $i = 0 To UBound($a_av2_Batch) - 1
		$l_ai_Quantity[$i] = 0
		For $k = 0 To UBound($l_av2_Items) - 1
			If $l_av2_Items[$k][$GC_I_INVENTORY_ITEMID] = $a_av2_Batch[$i][$GC_I_INVROW_ITEMID] Then $l_ai_Quantity[$i] = $l_av2_Items[$k][$GC_I_INVENTORY_QUANTITY]
		Next
	Next
	Return $l_ai_Quantity
EndFunc   ;==>Inv_BatchQuantities

Func Inv_BatchGone(ByRef $a_av2_Batch, ByRef $a_ai_Before)
	If Not Inv_Loaded() Then Return False
	Local $l_ai_Now = Inv_BatchQuantities($a_av2_Batch)
	For $i = 0 To UBound($a_av2_Batch) - 1
		If $a_ai_Before[$i] - $l_ai_Now[$i] < $a_av2_Batch[$i][$GC_I_INVROW_QTY] Then Return False
	Next
	Return True
EndFunc   ;==>Inv_BatchGone

; One trade window with the trader. True = the items are gone.
Func Inv_TradeSession($a_i_Agent, ByRef $a_av2_Batch)
	Local $l_ai_Before = Inv_BatchQuantities($a_av2_Batch)
	$g_s_InvPartnerNow = ""
	If Inv_TradeOpen() And Not Inv_TradeWithPartner() Then
		Trade_CancelTrade()
		Sleep(1000)
	EndIf
	Trade_InitiateTrade($a_i_Agent)
	Local $l_h_Timer = TimerInit(), $l_h_Asked = TimerInit(), $l_i_Offered = 0
	While $l_i_Offered < UBound($a_av2_Batch)
		If TimerDiff($l_h_Timer) > 45000 Or Inv_Cancelled() Or Not AddOns_GWRunning() Then
			If Inv_TradeOpen() Then Trade_CancelTrade()
			Return False
		EndIf
		Sleep(50)
		If Not Inv_TradeOpen() Then
			; Another bot of ours answers at once: no answer means that the request got lost. A player may take a moment.
			If $l_i_Offered = 0 And TimerDiff($l_h_Asked) > ($g_av2_InvJobItems[0][$GC_I_INVJOB_OP] <> "" ? 4000 : 15000) Then
				Trade_InitiateTrade($a_i_Agent)
				$l_h_Asked = TimerInit()
			EndIf
			ContinueLoop
		EndIf
		If Not Inv_TradeWithPartner() Then
			If Trade_GetTradeInfo("PartnerName") <> "" Then Trade_CancelTrade()
			ContinueLoop
		EndIf
		If Trade_GetTradeInfo("PlayerItemCount") > $l_i_Offered Then
			$l_i_Offered += 1
			ContinueLoop
		EndIf
		Trade_OfferItem($a_av2_Batch[$l_i_Offered][$GC_I_INVROW_ITEMID], $a_av2_Batch[$l_i_Offered][$GC_I_INVROW_QTY])
		Local $l_h_Offer = TimerInit()
		Do
			Sleep(20)
		Until Trade_GetTradeInfo("PlayerItemCount") > $l_i_Offered Or TimerDiff($l_h_Offer) > 2000
	WEnd

	; The trader gets everything as soon as they submit their side, even an empty one.
	Local $l_i_Result = 0, $l_h_Submit = 0, $l_h_Accept = 0
	$l_h_Timer = TimerInit()
	While True
		Sleep(50)
		StoC_UpdateTrade()
		$l_i_Result = StoC_GetTradeInfo("Result")
		If $l_i_Result <> 0 Or Not Inv_TradeOpen() Or Not AddOns_GWRunning() Then ExitLoop
		If Not Inv_TradeWithPartner() Or Not Inv_OfferMatches($a_av2_Batch) Or TimerDiff($l_h_Timer) > 240000 Or Inv_Cancelled() Then
			Trade_CancelTrade()
			ExitLoop
		EndIf
		; Each of the two steps is repeated only after a while, but the second need not wait for the first one's pause.
		If Not Trade_GetTradeInfo("IsSubmitted") And Not Trade_GetTradeInfo("IsConfirmed") Then
			If $l_h_Submit <> 0 And TimerDiff($l_h_Submit) < 1500 Then ContinueLoop
			Trade_SubmitOffer(0)
			$l_h_Submit = TimerInit()
		ElseIf StoC_GetTradeInfo("PartnerSubmitted") And Not Trade_GetTradeInfo("IsConfirmed") Then
			If $l_h_Accept <> 0 And TimerDiff($l_h_Accept) < 1500 Then ContinueLoop
			Trade_AcceptTrade()
			$l_h_Accept = TimerInit()
		EndIf
	WEnd
	$l_h_Timer = TimerInit()
	Do
		Sleep(50)
		If Inv_BatchGone($a_av2_Batch, $l_ai_Before) Then Return True
	Until TimerDiff($l_h_Timer) > ($l_i_Result = $GC_I_STOC_TRADE_ACK_EXECUTED ? 8000 : 2500) Or Not AddOns_GWRunning()
	; The server said it went through: never offer the same items a second time.
	Return $l_i_Result = $GC_I_STOC_TRADE_ACK_EXECUTED
EndFunc   ;==>Inv_TradeSession

; Waits for the trader and hands the batch over. 1 = traded, 0 = gave up, -1 = cancelled or the game is gone.
Func Inv_TradeBatch(ByRef $a_av2_Batch, $a_s_Who)
	Local $l_h_Timer = TimerInit(), $l_i_Failed = 0
	Local $l_i_Wait = $g_av2_InvJobItems[0][$GC_I_INVJOB_OP] <> "" ? $GC_I_INV_TRADE_WAIT_MS : $GC_I_INV_PLAYER_WAIT_MS
	Inv_SyncTraders(True)
	While TimerDiff($l_h_Timer) < $l_i_Wait
		Inv_SyncTraders()
		If Inv_Cancelled() Or Not AddOns_GWRunning() Then Return -1
		Local $l_i_Agent = Inv_FindPartner()
		If $l_i_Agent = 0 Then
			Inv_Status($a_s_Who & " is waiting for " & $g_s_InvJobPartner & " in Great Temple of Balthazar, " & Inv_DistrictLabel())
			If Inv_TradeOpen() Then Trade_CancelTrade() ; a stranger's request
			Sleep(200)
			ContinueLoop
		EndIf
		Local $l_h_Walk = TimerInit(), $l_h_Step = 0
		While True
			Local $l_f_Distance = AddOns_GetDistance($l_i_Agent, -2)
			If @error Or $l_f_Distance < 300 Or TimerDiff($l_h_Walk) > 20000 Then ExitLoop
			If $l_h_Step = 0 Or TimerDiff($l_h_Step) > 1500 Then
				Agent_GoPlayer($l_i_Agent)
				$l_h_Step = TimerInit()
			EndIf
			Sleep(50)
		WEnd
		Inv_Status($a_s_Who & " is trading with " & $g_s_InvJobPartner & " (" & UBound($a_av2_Batch) & " of 7 slots)")
		If Not StoC_WatchTrade() Then
			Inv_Error("Trades cannot be watched on this game build; nothing was traded")
			Return 0
		EndIf
		Local $l_b_Traded = Inv_TradeSession($l_i_Agent, $a_av2_Batch)
		StoC_UnwatchTrade()
		If $l_b_Traded Then Return 1
		$l_i_Failed += 1
		If $l_i_Failed >= 8 Then ExitLoop
		Sleep($l_i_Failed = 1 ? 1000 : 3000)
	WEnd
	Return 0
EndFunc   ;==>Inv_TradeBatch

; Puts what was taken out of the chest but not traded back into it.
Func Inv_ReturnBatch(ByRef $a_av2_Batch)
	Local $l_i_Stuck = 0
	For $i = 0 To UBound($a_av2_Batch) - 1
		If Not $a_av2_Batch[$i][$GC_I_INVROW_CHEST] Then ContinueLoop
		Local $l_p_Item = Item_GetItemBySlot($a_av2_Batch[$i][$GC_I_INVROW_BAG], $a_av2_Batch[$i][$GC_I_INVROW_SLOT])
		If $l_p_Item = 0 Or Item_GetItemInfoByPtr($l_p_Item, "ItemID") <> $a_av2_Batch[$i][$GC_I_INVROW_ITEMID] Then ContinueLoop
		Local $l_ai_Free = AddOns_GetEmptyStorageSlot()
		If $l_ai_Free[0] = 0 Then
			$l_i_Stuck += 1
			ContinueLoop
		EndIf
		Item_MoveItem_($l_p_Item, $l_ai_Free[0], $l_ai_Free[1])
		Local $l_h_Timer = TimerInit()
		Do
			Sleep(50)
		Until Item_GetItemBySlot($l_ai_Free[0], $l_ai_Free[1]) <> 0 Or TimerDiff($l_h_Timer) > 5000 + Other_GetPing()
		If Item_GetItemBySlot($l_ai_Free[0], $l_ai_Free[1]) = 0 Then $l_i_Stuck += 1
	Next
	If $l_i_Stuck > 0 And $g_av2_InvJobItems[0][$GC_I_INVJOB_OP] <> "" Then $g_b_InvJobHold = True
	If $l_i_Stuck > 0 Then Inv_Error($l_i_Stuck & " item(s) could not go back into the chest; " & Inv_CurrentName() & " carries them")
EndFunc   ;==>Inv_ReturnBatch

; Several accounts may have items for the same player. All of them wait in the temple; a named mutex says whose turn it is.
; Whoever is ready first gets it and gives it back while switching characters. Windows frees it when a bot closes.
Global $g_h_InvTurn = 0

; Waits next to the player until no other bot trades with them. False = cancelled or the game is gone.
Func Inv_TakeTurn($a_s_Who)
	If $g_h_InvTurn <> 0 Or $g_av2_InvJobItems[0][$GC_I_INVJOB_OP] <> "" Then Return True ; two of our own bots trading need no turn
	Local $l_av_Call = DllCall("kernel32.dll", "handle", "CreateMutexW", "ptr", 0, "bool", False, "wstr", "EncounterTrade_" & StringLower($g_s_InvJobPartner))
	If @error Or Not $l_av_Call[0] Then Return True
	Local $l_h_Mutex = $l_av_Call[0]
	While True
		$l_av_Call = DllCall("kernel32.dll", "dword", "WaitForSingleObject", "handle", $l_h_Mutex, "dword", 0)
		If @error Or $l_av_Call[0] = 0 Or $l_av_Call[0] = 0x80 Then ; free, or its bot was closed
			$g_h_InvTurn = $l_h_Mutex
			Return True
		EndIf
		If Inv_Cancelled() Or Not AddOns_GWRunning() Then ExitLoop
		Inv_Status($a_s_Who & " is ready in Great Temple of Balthazar, " & Inv_DistrictLabel() & ", and waits for its turn")
		Inv_SyncTraders()
		If Inv_TradeOpen() Then Trade_CancelTrade()
		Local $l_i_Agent = Inv_FindPartner()
		If $l_i_Agent <> 0 And AddOns_GetDistance($l_i_Agent, -2) > 300 Then
			Agent_GoPlayer($l_i_Agent)
			Sleep(750)
		EndIf
		Sleep(250)
	WEnd
	DllCall("kernel32.dll", "bool", "CloseHandle", "handle", $l_h_Mutex)
	Return False
EndFunc   ;==>Inv_TakeTurn

Func Inv_EndTurn()
	If $g_h_InvTurn = 0 Then Return
	DllCall("kernel32.dll", "bool", "ReleaseMutex", "handle", $g_h_InvTurn)
	DllCall("kernel32.dll", "bool", "CloseHandle", "handle", $g_h_InvTurn)
	$g_h_InvTurn = 0
EndFunc   ;==>Inv_EndTurn

; Everything one character hands over, 7 slots at a time. False = stop the whole job.
Func Inv_TradeCharacter($a_s_Who, $a_b_Chest)
	If Not Inv_SwitchCharacter($a_s_Who) Then
		If Inv_Cancelled() Then Return False
		Inv_Error("Could not log in " & $a_s_Who & "; its items were not traded")
		Return True
	EndIf
	Inv_Status($a_s_Who & " is going to Great Temple of Balthazar")
	If Not Inv_GoTemple() Or Not Inv_WaitLoaded() Then
		If Inv_Cancelled() Then Return False
		Inv_Error($a_s_Who & " could not travel to Great Temple of Balthazar; its items were not traded")
		Return True
	EndIf
	Local $l_b_Continue = True
	While True
		Local $l_av2_Batch = Inv_BuildBatch($a_s_Who, $a_b_Chest)
		If UBound($l_av2_Batch) = 0 Then ExitLoop
		Local $l_i_Result = -1
		If Inv_TakeTurn($a_s_Who) Then $l_i_Result = Inv_TradeBatch($l_av2_Batch, $a_s_Who)
		If $l_i_Result <> 1 Then
			If $l_i_Result = 0 Then
				Inv_Error($g_s_InvJobPartner & " did not complete the trade with " & $a_s_Who)
				Inv_Status($a_s_Who & " gave up on the trade") ; the hub calls the waiting accounts off
				Sleep(3000)
			EndIf
			Inv_EndTurn()
			If AddOns_GWRunning() Then Inv_Unpark(True)
			If AddOns_GWRunning() Then Inv_ReturnBatch($l_av2_Batch)
			$l_b_Continue = False ; the trader is not there (or the user cancelled): no point in switching on
			ExitLoop
		EndIf
		For $i = 0 To UBound($l_av2_Batch) - 1
			$g_av2_InvJobItems[$l_av2_Batch[$i][$GC_I_INVROW_JOB]][$GC_I_INVJOB_DONE] += $l_av2_Batch[$i][$GC_I_INVROW_QTY]
		Next
		Inv_Status($a_s_Who & " traded " & UBound($l_av2_Batch) & " slot(s) to " & $g_s_InvJobPartner)
	WEnd
	Inv_EndTurn()
	Inv_Unpark()
	Inv_Snapshot()
	Return $l_b_Continue
EndFunc   ;==>Inv_TradeCharacter

#Region InventoryDesk
; Trade requests by whisper: a registered trader whispers the account the hub chose for it "Trade me 7 pie"
; or "take this stuff".
;   Config\tradedesk.txt               characters of that account, one per line (written by the hub)
;   Log\tradereq_<base>__<n>.tsv       one request for the hub: sender, trader, text
;   Config\tradereply_<base>.tsv       whispers the hub wants sent: character, text; deleted here once they are sent
; The chat hook only runs on that account. It shows as Away instead of Offline, or nobody could whisper to it.
Global $g_b_InvDeskReady = False ; the game is loaded and its addresses are known
Global $g_b_InvDesk = False
Global $g_as2_InvWhispers[0][2]
Global $g_as2_InvReplies[0][2]

Func Inv_IsDesk()
	Static $s_h_Read = 0
	If $s_h_Read <> 0 And TimerDiff($s_h_Read) < 5000 Then Return $g_b_InvDesk
	$s_h_Read = TimerInit()
	$g_b_InvDesk = False
	Local $l_as_Names = StringSplit(StringStripCR(FileRead(@ScriptDir & "\Config\tradedesk.txt")), @LF, 2)
	For $i = 0 To UBound($l_as_Names) - 1
		If $l_as_Names[$i] <> "" And $l_as_Names[$i] = Supply_CharacterName() Then $g_b_InvDesk = True
	Next
	Return $g_b_InvDesk
EndFunc   ;==>Inv_IsDesk

; Every farm hides its account; the one that takes requests has to be reachable.
Func Inv_SetFarmStatus()
	Return Friend_SetPlayerStatus(Inv_IsDesk() ? $GC_I_FRIEND_STATUS_AWAY : $GC_I_FRIEND_STATUS_OFFLINE)
EndFunc   ;==>Inv_SetFarmStatus

; Hooks the chat log once per game client. False when this game build looks different.
Func Inv_DeskListen()
	Static $s_i_Client = 0
	If $s_i_Client = $g_i_GWProcessId Then Return
	$s_i_Client = $g_i_GWProcessId
	Local $l_p_Start = Memory_GetValue("ChatLogStart")
	Local $l_s_Found = $l_p_Start > 0 ? Hex(Memory_Read($l_p_Start, "byte[5]")) : ""
	If $l_s_Found <> "8B450885C0" Then
		AddOns_Out("[WARN] Whispers cannot be read on this game build (" & $l_s_Found & "); trade requests are off")
		Return
	EndIf
	ChatLog_SetEventCallback("Inv_OnChat")
	AddOns_Out("[INFO] Listening for trade requests by whisper")
EndFunc   ;==>Inv_DeskListen

; Called in the middle of anything the bot does: only remember the whisper.
Func Inv_OnChat($a_s_Channel, $a_s_Sender, $a_s_Message, $a_s_Tag)
	#forceref $a_s_Tag
	If $a_s_Channel <> "Received Whisper" Or UBound($g_as2_InvWhispers) >= 20 Then Return
	Local $l_i_Row = UBound($g_as2_InvWhispers)
	ReDim $g_as2_InvWhispers[$l_i_Row + 1][2]
	$g_as2_InvWhispers[$l_i_Row][0] = StringStripWS(StringRegExpReplace($a_s_Sender, "[^\x20-\x7E]", ""), 3)
	$g_as2_InvWhispers[$l_i_Row][1] = StringStripWS(StringRegExpReplace($a_s_Message, "[^\x20-\x7E]", ""), 3)
EndFunc   ;==>Inv_OnChat

; The registered trader whose account plays $a_s_Character now, or "".
Func Inv_TraderOf($a_s_Character)
	Local $l_as_Traders = Inv_Traders()
	For $i = 0 To UBound($l_as_Traders) - 1
		If $l_as_Traders[$i] = $a_s_Character Or Inv_TraderPlaying($l_as_Traders[$i]) = $a_s_Character Then Return $l_as_Traders[$i]
	Next
	Return ""
EndFunc   ;==>Inv_TraderOf

; Runs every second next to whatever the bot is doing (AdlibRegister), also in the middle of a farm run.
Func Inv_DeskTick()
	Static $s_b_Sending = False, $s_i_Request = 0, $s_h_Status = 0
	If Not $g_b_InvDeskReady Or Not Inv_IsDesk() Or Not AddOns_GWRunning() Then Return
	If Map_GetMapID() = 0 Or $g_p_FriendList = 0 Then Return ; loading
	Inv_DeskListen()
	If $s_h_Status = 0 Or TimerDiff($s_h_Status) > 10000 Then
		$s_h_Status = TimerInit()
		Friend_SetPlayerStatus($GC_I_FRIEND_STATUS_AWAY)
	EndIf

	While UBound($g_as2_InvWhispers) > 0
		Local $l_s_Sender = $g_as2_InvWhispers[0][0], $l_s_Text = $g_as2_InvWhispers[0][1]
		For $i = 1 To UBound($g_as2_InvWhispers) - 1
			$g_as2_InvWhispers[$i - 1][0] = $g_as2_InvWhispers[$i][0]
			$g_as2_InvWhispers[$i - 1][1] = $g_as2_InvWhispers[$i][1]
		Next
		ReDim $g_as2_InvWhispers[UBound($g_as2_InvWhispers) - 1][2]
		If Not StringRegExp($l_s_Text, "(?i)^(trade|take (this|these|that|my|all|everything))\b") Then ContinueLoop
		Local $l_s_Trader = Inv_TraderOf($l_s_Sender)
		If $l_s_Trader = "" Then
			AddOns_Out("[INFO] Ignored a trade request from " & $l_s_Sender & ": not a registered trader")
			ContinueLoop
		EndIf
		AddOns_Out("[INFO] Trade request from " & $l_s_Sender & ": " & $l_s_Text)
		$s_i_Request += 1
		Inv_WriteFile(@ScriptDir & "\Log\tradereq_" & Supply_CharacterFileKey() & "__" & $s_i_Request & ".tsv", $l_s_Sender & @TAB & $l_s_Trader & @TAB & $l_s_Text)
	WEnd

	Local $l_s_Path = @ScriptDir & "\Config\tradereply_" & Supply_CharacterFileKey() & ".tsv"
	If UBound($g_as2_InvReplies) = 0 Then
		If Not FileExists($l_s_Path) Then Return
		If $s_b_Sending Then ; a second after the last whisper: the hub may stop this bot now
			If FileDelete($l_s_Path) Then $s_b_Sending = False
			Return
		EndIf
		Local $l_as_Lines = FileReadToArray($l_s_Path)
		If @error Then Return
		For $i = 0 To UBound($l_as_Lines) - 1
			Local $l_as_F = StringSplit($l_as_Lines[$i], @TAB, 2)
			If UBound($l_as_F) < 2 Then ContinueLoop
			Local $l_i_Row = UBound($g_as2_InvReplies)
			ReDim $g_as2_InvReplies[$l_i_Row + 1][2]
			$g_as2_InvReplies[$l_i_Row][0] = $l_as_F[0]
			$g_as2_InvReplies[$l_i_Row][1] = $l_as_F[1]
		Next
		$s_b_Sending = True
		If UBound($g_as2_InvReplies) = 0 Then Return
	EndIf
	Chat_SendChat($g_as2_InvReplies[0][0] & "," & $g_as2_InvReplies[0][1], '"')
	AddOns_Out("[INFO] Whispered to " & $g_as2_InvReplies[0][0] & ": " & $g_as2_InvReplies[0][1])
	For $i = 1 To UBound($g_as2_InvReplies) - 1
		$g_as2_InvReplies[$i - 1][0] = $g_as2_InvReplies[$i][0]
		$g_as2_InvReplies[$i - 1][1] = $g_as2_InvReplies[$i][1]
	Next
	ReDim $g_as2_InvReplies[UBound($g_as2_InvReplies) - 1][2]
EndFunc   ;==>Inv_DeskTick
#EndRegion InventoryDesk

Func Inv_JobOrder($a_s_Base, ByRef $a_b_Chest)
	; Every character that carries something; the logged-in one first. The chest's items go with the first of them.
	Local $l_as_Order[0]
	$a_b_Chest = False
	For $l_i_Pass = 0 To 1
		For $i = 0 To UBound($g_av2_InvJobItems) - 1
			Local $l_s_Who = $g_av2_InvJobItems[$i][$GC_I_INVJOB_WHO]
			If $l_s_Who = $GC_S_INV_STORAGE Then
				$a_b_Chest = True
				ContinueLoop
			EndIf
			If ($l_s_Who = $a_s_Base) <> ($l_i_Pass = 0) Then ContinueLoop
			Local $l_b_Known = False
			For $k = 0 To UBound($l_as_Order) - 1
				If $l_as_Order[$k] = $l_s_Who Then $l_b_Known = True
			Next
			If $l_b_Known Then ContinueLoop
			ReDim $l_as_Order[UBound($l_as_Order) + 1]
			$l_as_Order[UBound($l_as_Order) - 1] = $l_s_Who
		Next
	Next
	If UBound($l_as_Order) = 0 Then
		ReDim $l_as_Order[1]
		$l_as_Order[0] = $a_s_Base
	EndIf
	Return $l_as_Order
EndFunc   ;==>Inv_JobOrder

Func Inv_RunTrade($a_s_Base)
	Local $l_b_Chest = False
	Local $l_as_Order = Inv_JobOrder($a_s_Base, $l_b_Chest)
	For $k = 0 To UBound($l_as_Order) - 1
		If Inv_Cancelled() Then ExitLoop
		; The chest's items are offered by whoever comes next until they are all gone.
		If Not Inv_TradeCharacter($l_as_Order[$k], $l_b_Chest) Then ExitLoop
	Next

	Local $l_i_Done = 0, $l_i_Part = 0, $l_i_Total = UBound($g_av2_InvJobItems)
	For $i = 0 To $l_i_Total - 1
		If $g_av2_InvJobItems[$i][$GC_I_INVJOB_DONE] >= $g_av2_InvJobItems[$i][$GC_I_INVJOB_QTY] Then
			$l_i_Done += 1
		Else
			If $g_av2_InvJobItems[$i][$GC_I_INVJOB_DONE] > 0 Then $l_i_Part += 1
			If Not Inv_Cancelled() And AddOns_GWRunning() And $g_s_InvJobErrors = "" Then _
				Inv_Error($g_av2_InvJobItems[$i][$GC_I_INVJOB_NAME] & " was not found where the last scan saw it")
		EndIf
	Next
	Inv_Status(($l_i_Done = $l_i_Total ? "Traded everything to " : "Traded " & $l_i_Done & " of " & $l_i_Total & " items to ") & $g_s_InvJobPartner)
	If $l_i_Done = $l_i_Total Then Return "done"
	If Inv_Cancelled() Then Return "cancelled"
	Return $l_i_Done + $l_i_Part > 0 ? "partial" : "failed"
EndFunc   ;==>Inv_RunTrade
#EndRegion InventoryTrade

#Region InventoryLayout
; The hub's Organize window. "move" jobs: one line per step, done in file order, each on the character it names.
;   put = bags to chest, take = chest to bags, pack = weapons from the bags into the equipment pack,
;   merge = put partial stacks of one place together.
; "receive" jobs: this account's bot stands in Great Temple of Balthazar, takes what the partner offers and stores it.

; Rows of a place that are what job line $a_i_Job asks for. Material storage and untradable copies never count.
; $a_av2_Read: the place's items when they have just been read; reading them takes a moment.
Func Inv_LayoutRows($a_i_Job, $a_b_Chest, $a_b_Pack = True, $a_av2_Read = 0)
	Local $l_av2_Items = $a_av2_Read
	If Not IsArray($l_av2_Items) Then $l_av2_Items = $a_b_Chest ? Item_GetStorageArray(False) : Item_GetInventoryArray(True, True, True, True, $a_b_Pack)
	Local $l_ai2_Rows[0][4]
	For $i = 0 To UBound($l_av2_Items) - 1
		If $l_av2_Items[$i][$GC_I_INVENTORY_MODELID] <> $g_av2_InvJobItems[$a_i_Job][$GC_I_INVJOB_MODEL] Then ContinueLoop
		Local $l_p_Item = $l_av2_Items[$i][$GC_I_INVENTORY_PTR]
		If Not Inv_Matches($l_p_Item, $a_i_Job) Or BitAND(Item_GetItemInfoByPtr($l_p_Item, "Interaction"), 0x100) <> 0 Then ContinueLoop
		Local $l_i_Row = UBound($l_ai2_Rows)
		ReDim $l_ai2_Rows[$l_i_Row + 1][4]
		$l_ai2_Rows[$l_i_Row][0] = $l_av2_Items[$i][$GC_I_INVENTORY_BAG]
		$l_ai2_Rows[$l_i_Row][1] = $l_av2_Items[$i][$GC_I_INVENTORY_SLOT]
		$l_ai2_Rows[$l_i_Row][2] = $l_av2_Items[$i][$GC_I_INVENTORY_QUANTITY]
		$l_ai2_Rows[$l_i_Row][3] = $l_av2_Items[$i][$GC_I_INVENTORY_ISSTACKABLE]
	Next
	Return $l_ai2_Rows
EndFunc   ;==>Inv_LayoutRows

; Moves $a_i_Quantity from one slot to another, empty or holding a partial stack of the same item. True = it arrived.
Func Inv_MoveSlot($a_i_Bag, $a_i_Slot, $a_i_ToBag, $a_i_ToSlot, $a_i_Quantity, $a_i_Job)
	Local $l_p_Item = Item_GetItemBySlot($a_i_Bag, $a_i_Slot)
	If $l_p_Item = 0 Or Not Inv_Matches($l_p_Item, $a_i_Job) Then Return False
	Local $l_p_Target = Item_GetItemBySlot($a_i_ToBag, $a_i_ToSlot), $l_i_Before = 0
	If $l_p_Target <> 0 Then
		If Not Inv_Matches($l_p_Target, $a_i_Job) Then Return False
		$l_i_Before = Item_GetItemInfoByPtr($l_p_Target, "Quantity")
	EndIf
	Item_MoveItem_($l_p_Item, $a_i_ToBag, $a_i_ToSlot, $a_i_Quantity)
	Local $l_h_Timer = TimerInit()
	Do
		Sleep(50)
		$l_p_Target = Item_GetItemBySlot($a_i_ToBag, $a_i_ToSlot)
		If $l_p_Target <> 0 And Item_GetItemInfoByPtr($l_p_Target, "Quantity") = $l_i_Before + $a_i_Quantity And Inv_Matches($l_p_Target, $a_i_Job) Then Return True
	Until TimerDiff($l_h_Timer) > 5000 + Other_GetPing() Or Not AddOns_GWRunning()
	Return False
EndFunc   ;==>Inv_MoveSlot

; Moves up to $a_i_Quantity of job line $a_i_Job between bags and chest: small stacks first, onto partial stacks where there
; are any, weapons into the equipment pack first. Returns how many arrived; @error 1 = none left, 2 = no room, 3 = no answer.
Func Inv_Transfer($a_i_Job, $a_b_ToChest, $a_i_Quantity)
	Local $l_i_Moved = 0
	While $l_i_Moved < $a_i_Quantity
		If Inv_Cancelled() Or Not AddOns_GWRunning() Then Return $l_i_Moved
		Local $l_ai2_Rows = Inv_LayoutRows($a_i_Job, Not $a_b_ToChest), $l_i_Best = -1
		For $i = 0 To UBound($l_ai2_Rows) - 1
			If $l_i_Best >= 0 Then
				If $l_ai2_Rows[$i][2] > $l_ai2_Rows[$l_i_Best][2] Then ContinueLoop
				; Equal stacks: the bags get empty before the equipment pack.
				If $l_ai2_Rows[$i][2] = $l_ai2_Rows[$l_i_Best][2] And $l_ai2_Rows[$l_i_Best][0] <> $GC_I_INVENTORY_EQUIPMENT_PACK Then ContinueLoop
			EndIf
			$l_i_Best = $i
		Next
		If $l_i_Best < 0 Then Return SetError(1, 0, $l_i_Moved)
		Local $l_i_Take = $a_i_Quantity - $l_i_Moved
		If $l_i_Take > $l_ai2_Rows[$l_i_Best][2] Then $l_i_Take = $l_ai2_Rows[$l_i_Best][2]
		Local $l_i_ToBag = 0, $l_i_ToSlot = 0
		If $l_ai2_Rows[$l_i_Best][3] Then
			Local $l_ai2_Targets = Inv_LayoutRows($a_i_Job, $a_b_ToChest)
			For $i = 0 To UBound($l_ai2_Targets) - 1
				If $l_ai2_Targets[$i][2] >= 250 Then ContinueLoop
				$l_i_ToBag = $l_ai2_Targets[$i][0]
				$l_i_ToSlot = $l_ai2_Targets[$i][1]
				If $l_i_Take > 250 - $l_ai2_Targets[$i][2] Then $l_i_Take = 250 - $l_ai2_Targets[$i][2]
				ExitLoop
			Next
		EndIf
		If $l_i_ToBag = 0 And Not $a_b_ToChest And Inv_IsWeapon($l_ai2_Rows[$l_i_Best][0], $l_ai2_Rows[$l_i_Best][1]) Then $l_i_ToSlot = Inv_PackSlot($l_i_ToBag)
		If $l_i_ToBag = 0 Then
			Local $l_ai_Free = $a_b_ToChest ? AddOns_GetEmptyStorageSlot() : AddOns_GetEmptyInventorySlot()
			If $l_ai_Free[0] = 0 Then Return SetError(2, 0, $l_i_Moved)
			$l_i_ToBag = $l_ai_Free[0]
			$l_i_ToSlot = $l_ai_Free[1]
		EndIf
		If Not Inv_MoveSlot($l_ai2_Rows[$l_i_Best][0], $l_ai2_Rows[$l_i_Best][1], $l_i_ToBag, $l_i_ToSlot, $l_i_Take, $a_i_Job) Then Return SetError(3, 0, $l_i_Moved)
		$l_i_Moved += $l_i_Take
	WEnd
	Return $l_i_Moved
EndFunc   ;==>Inv_Transfer

; The hub's WEAPON_TYPES: what an equipment pack takes besides armor.
Func Inv_IsWeapon($a_i_Bag, $a_i_Slot)
	Local $l_i_Type = Item_GetItemInfoByPtr(Item_GetItemBySlot($a_i_Bag, $a_i_Slot), "ItemType")
	Return StringInStr("|2|5|12|15|22|24|26|27|32|35|36|", "|" & $l_i_Type & "|") > 0
EndFunc   ;==>Inv_IsWeapon

; First free slot of the equipment pack; 0 (and the bag left alone) when there is none.
Func Inv_PackSlot(ByRef $a_i_Bag)
	Local $l_p_Pack = Item_GetBagPtr($GC_I_INVENTORY_EQUIPMENT_PACK)
	If $l_p_Pack = 0 Then Return 0
	Local $l_i_Slot = AddOns_GetEmptySlot($l_p_Pack)
	If $l_i_Slot <> 0 Then $a_i_Bag = $GC_I_INVENTORY_EQUIPMENT_PACK
	Return $l_i_Slot
EndFunc   ;==>Inv_PackSlot

; Weapons from the bags into the equipment pack.
Func Inv_FillPack($a_i_Job, $a_i_Quantity)
	Local $l_i_Moved = 0
	While $l_i_Moved < $a_i_Quantity
		Local $l_ai2_Rows = Inv_LayoutRows($a_i_Job, False, False), $l_i_Bag = 0
		If UBound($l_ai2_Rows) = 0 Then Return SetError(1, 0, $l_i_Moved)
		Local $l_i_Slot = Inv_PackSlot($l_i_Bag)
		If $l_i_Slot = 0 Then Return SetError(2, 0, $l_i_Moved)
		If Not Inv_MoveSlot($l_ai2_Rows[0][0], $l_ai2_Rows[0][1], $l_i_Bag, $l_i_Slot, 1, $a_i_Job) Then Return SetError(3, 0, $l_i_Moved)
		$l_i_Moved += 1
	WEnd
	Return $l_i_Moved
EndFunc   ;==>Inv_FillPack

; Puts partial stacks of one place together until at most one is left.
Func Inv_MergeStacks($a_i_Job, $a_b_Chest)
	For $l_i_Pass = 1 To 60
		Local $l_ai2_Rows = Inv_LayoutRows($a_i_Job, $a_b_Chest), $l_i_Small = -1, $l_i_Large = -1
		For $i = 0 To UBound($l_ai2_Rows) - 1
			If $l_ai2_Rows[$i][2] >= 250 Or Not $l_ai2_Rows[$i][3] Then ContinueLoop
			If $l_i_Small < 0 Or $l_ai2_Rows[$i][2] < $l_ai2_Rows[$l_i_Small][2] Then $l_i_Small = $i
		Next
		For $i = 0 To UBound($l_ai2_Rows) - 1
			If $i = $l_i_Small Or $l_ai2_Rows[$i][2] >= 250 Or Not $l_ai2_Rows[$i][3] Then ContinueLoop
			If $l_i_Large < 0 Or $l_ai2_Rows[$i][2] > $l_ai2_Rows[$l_i_Large][2] Then $l_i_Large = $i
		Next
		If $l_i_Small < 0 Or $l_i_Large < 0 Then Return True
		Local $l_i_Take = 250 - $l_ai2_Rows[$l_i_Large][2]
		If $l_i_Take > $l_ai2_Rows[$l_i_Small][2] Then $l_i_Take = $l_ai2_Rows[$l_i_Small][2]
		If Not Inv_MoveSlot($l_ai2_Rows[$l_i_Small][0], $l_ai2_Rows[$l_i_Small][1], $l_ai2_Rows[$l_i_Large][0], $l_ai2_Rows[$l_i_Large][1], $l_i_Take, $a_i_Job) Then Return SetError(3, 0, False)
	Next
	Return True
EndFunc   ;==>Inv_MergeStacks

Func Inv_RunMove()
	Local $l_i_Total = UBound($g_av2_InvJobItems), $l_i_Done = 0, $l_i_Problems = 0, $l_s_Skip = "", $l_b_Changed = False
	For $j = 0 To $l_i_Total - 1
		Local $l_s_Who = $g_av2_InvJobItems[$j][$GC_I_INVJOB_WHO], $l_s_Name = $g_av2_InvJobItems[$j][$GC_I_INVJOB_NAME]
		Local $l_i_Quantity = $g_av2_InvJobItems[$j][$GC_I_INVJOB_QTY], $l_s_Op = $g_av2_InvJobItems[$j][$GC_I_INVJOB_OP]
		If Inv_Cancelled() Or Not AddOns_GWRunning() Then ExitLoop
		If $l_s_Who = $l_s_Skip Then ContinueLoop
		; The chest's own lines are done by whoever is logged in.
		If $l_s_Who <> $GC_S_INV_STORAGE And Not (Inv_CurrentName() = $l_s_Who) Then
			If $l_b_Changed Then Inv_Snapshot()
			$l_b_Changed = False
			If Not Inv_SwitchCharacter($l_s_Who) Then
				If Inv_Cancelled() Then ExitLoop
				Inv_Error("Could not log in " & $l_s_Who & "; its items were not moved")
				$l_s_Skip = $l_s_Who
				ContinueLoop
			EndIf
		EndIf
		Inv_Status(Inv_CurrentName() & " is sorting items (step " & ($j + 1) & " of " & $l_i_Total & ")")
		Local $l_i_Moved = 0, $l_i_Problem = 0
		Switch $l_s_Op
			Case "put", "take"
				$l_i_Moved = Inv_Transfer($j, $l_s_Op = "put", $l_i_Quantity)
				$l_i_Problem = @error
			Case "pack"
				$l_i_Moved = Inv_FillPack($j, $l_i_Quantity)
				$l_i_Problem = @error
			Case "merge"
				Inv_MergeStacks($j, $l_s_Who = $GC_S_INV_STORAGE)
				$l_i_Problem = @error
			Case Else
				$l_i_Problem = 4
		EndSwitch
		$l_b_Changed = True
		$g_av2_InvJobItems[$j][$GC_I_INVJOB_DONE] = $l_i_Moved
		If $l_i_Problem = 0 And $l_i_Moved >= $l_i_Quantity Then
			$l_i_Done += 1
		ElseIf $l_i_Problem <> 0 Then
			$l_i_Problems += 1
			If $l_i_Problems <= 5 Then Inv_Error($l_s_Name & " on " & Inv_CurrentName() & ": " & ($l_i_Problem = 1 ? "not all of it was there" : $l_i_Problem = 2 ? "no free slot" : "the game did not confirm the move"))
		EndIf
	Next
	If $l_b_Changed And AddOns_GWRunning() Then Inv_Snapshot()
	Inv_Status("Moved items: " & $l_i_Done & " of " & $l_i_Total & " steps")
	If $l_i_Done = $l_i_Total Then Return "done"
	If Inv_Cancelled() Then Return "cancelled"
	Return $l_i_Done > 0 ? "partial" : "failed"
EndFunc   ;==>Inv_RunMove

; How many of each job line the bags hold.
Func Inv_LayoutCounts()
	Local $l_ai_Count[UBound($g_av2_InvJobItems)], $l_av2_Items = Item_GetInventoryArray(True, True, True, True, True)
	For $j = 0 To UBound($l_ai_Count) - 1
		$l_ai_Count[$j] = 0
		Local $l_ai2_Rows = Inv_LayoutRows($j, False, True, $l_av2_Items)
		For $i = 0 To UBound($l_ai2_Rows) - 1
			$l_ai_Count[$j] += $l_ai2_Rows[$i][2]
		Next
	Next
	Return $l_ai_Count
EndFunc   ;==>Inv_LayoutCounts

; One trade window opened by the partner bot. Only that exact character is accepted and nothing is ever offered.
; Returns how many items arrived.
Func Inv_ReceiveSession()
	; The partner's name can be read only once the window is open; until then the request itself says who sent it.
	Local $l_h_Timer = TimerInit(), $l_s_Name = "", $l_i_Sender = 0
	Do
		Sleep(100)
		$l_s_Name = StringStripWS(Trade_GetTradeInfo("PartnerName"), 3)
		Local $l_i_Number = Trade_GetTradePartner()
		If $l_i_Number <> 0 Then $l_i_Sender = AddOns_ConvertPlayerNumber($l_i_Number, "AgentID")
	Until $l_s_Name <> "" Or $l_i_Sender <> 0 Or Not Inv_TradeOpen() Or TimerDiff($l_h_Timer) > 3000
	If Not Inv_TradeOpen() Then Return 0
	; "collect" takes from any character of the registered trader's account, "receive" only from the other bot.
	Local $l_b_Collect = ($g_s_InvJobKind = "collect"), $l_i_Agent = $l_b_Collect ? Inv_FindPartner() : Inv_FindPlayer($g_s_InvJobPartner)
	$g_s_InvPartnerNow = ""
	If $l_i_Agent = 0 Or Not (($l_b_Collect ? Inv_TradeWithPartner() : $l_s_Name == $g_s_InvJobPartner) Or ($l_s_Name = "" And $l_i_Sender = $l_i_Agent)) Then
		AddOns_Out("[INFO] Inventory: refused a trade request (name '" & $l_s_Name & "', sender " & $l_i_Sender & ", expected " & $l_i_Agent & ")")
		Trade_CancelTrade() ; a stranger's request
		Sleep(1000)
		Return 0
	EndIf
	Local $l_av2_Bags = Inv_BagStacks()
	Local $l_ai_Before = $l_b_Collect ? Inv_BagTotal() : Inv_LayoutCounts()
	Trade_InitiateTrade($l_i_Agent) ; opens the window on this side
	Local $l_i_Offered = 0, $l_h_Submit = 0, $l_h_Accept = 0, $l_i_Result = 0
	$l_h_Timer = TimerInit()
	While True
		Sleep(50)
		StoC_UpdateTrade()
		$l_i_Result = StoC_GetTradeInfo("Result")
		If $l_i_Result <> 0 Or Not Inv_TradeOpen() Or Not AddOns_GWRunning() Then ExitLoop
		$l_s_Name = StringStripWS(Trade_GetTradeInfo("PartnerName"), 3)
		If ($l_s_Name <> "" And Not ($l_b_Collect ? Inv_TradeWithPartner() : $l_s_Name == $g_s_InvJobPartner)) Or Trade_GetTradeInfo("PlayerItemCount") <> 0 _
			Or Trade_GetTradeInfo("PlayerGold") <> 0 Or TimerDiff($l_h_Timer) > ($l_b_Collect ? 300000 : 120000) Or Inv_Cancelled() Then
			Trade_CancelTrade()
			ExitLoop
		EndIf
		If Not StoC_GetTradeInfo("PartnerSubmitted") Then ContinueLoop
		Local $l_i_Sum = 0
		For $k = 0 To Trade_GetTradeInfo("PartnerItemCount") - 1
			$l_i_Sum += Trade_GetPartnerTradeItemsInfo($k, "Quantity")
		Next
		If $l_i_Sum > 0 Then $l_i_Offered = $l_i_Sum
		If Not Trade_GetTradeInfo("IsSubmitted") And Not Trade_GetTradeInfo("IsConfirmed") Then
			If $l_h_Submit <> 0 And TimerDiff($l_h_Submit) < 1500 Then ContinueLoop
			Trade_SubmitOffer(0)
			$l_h_Submit = TimerInit()
		ElseIf Not Trade_GetTradeInfo("IsConfirmed") Then
			If $l_h_Accept <> 0 And TimerDiff($l_h_Accept) < 1500 Then ContinueLoop
			Trade_AcceptTrade()
			$l_h_Accept = TimerInit()
		EndIf
	WEnd
	; Count what really arrived in the bags.
	Local $l_i_Arrived = 0
	$l_h_Timer = TimerInit()
	Do
		Sleep(100)
		Local $l_ai_Now = $l_b_Collect ? Inv_BagTotal() : Inv_LayoutCounts()
		$l_i_Arrived = 0
		For $j = 0 To UBound($l_ai_Now) - 1
			$l_i_Arrived += $l_ai_Now[$j] - $l_ai_Before[$j]
		Next
	Until ($l_i_Arrived > 0 And $l_i_Arrived >= $l_i_Offered) Or TimerDiff($l_h_Timer) > ($l_i_Result = $GC_I_STOC_TRADE_ACK_EXECUTED ? 10000 : 2500) Or Not AddOns_GWRunning()
	If $l_b_Collect Then
		If $l_i_Arrived > 0 Then Inv_StoreNew($l_av2_Bags)
		Return $l_i_Arrived > 0 ? $l_i_Arrived : $l_i_Result = $GC_I_STOC_TRADE_ACK_EXECUTED ? -1 : 0 ; -1: only gold
	EndIf
	If $l_i_Arrived <= 0 Then
		AddOns_Out("[INFO] Inventory: the trade ended without items (result " & $l_i_Result & ", name '" & $l_s_Name & "', offered " & $l_i_Offered & ")")
		Return 0
	EndIf
	For $j = 0 To UBound($l_ai_Now) - 1
		Local $l_i_New = $l_ai_Now[$j] - $l_ai_Before[$j]
		If $l_i_New <= 0 Then ContinueLoop
		$g_av2_InvJobItems[$j][$GC_I_INVJOB_DONE] += $l_i_New
		Inv_Transfer($j, True, $l_i_New)
		If @error = 0 Then ContinueLoop
		$g_b_InvJobHold = True
		Inv_Error($g_av2_InvJobItems[$j][$GC_I_INVJOB_NAME] & " did not fit into the chest; " & Inv_CurrentName() & " carries it")
	Next
	Return $l_i_Arrived
EndFunc   ;==>Inv_ReceiveSession

; What lies in the bags now: item id and quantity.
Func Inv_BagStacks()
	Local $l_av2_Items = Item_GetInventoryArray(True, True, True, True, True)
	Local $l_av2_Out[UBound($l_av2_Items)][2]
	For $i = 0 To UBound($l_av2_Items) - 1
		$l_av2_Out[$i][0] = $l_av2_Items[$i][$GC_I_INVENTORY_ITEMID]
		$l_av2_Out[$i][1] = $l_av2_Items[$i][$GC_I_INVENTORY_QUANTITY]
	Next
	Return $l_av2_Out
EndFunc   ;==>Inv_BagStacks

Func Inv_BagTotal()
	Local $l_av2_Stacks = Inv_BagStacks(), $l_ai_Total[1] = [0]
	For $i = 0 To UBound($l_av2_Stacks) - 1
		$l_ai_Total[0] += $l_av2_Stacks[$i][1] > 0 ? $l_av2_Stacks[$i][1] : 1
	Next
	Return $l_ai_Total
EndFunc   ;==>Inv_BagTotal

; Everything that was not in the bags before goes into the shared chest: the farm would sell or use it.
Func Inv_StoreNew(ByRef $a_av2_Before)
	Local $l_av2_Items = Item_GetInventoryArray(True, True, True, True, True), $l_i_First = UBound($g_av2_InvJobItems), $l_i_Budget = -1
	For $i = 0 To UBound($l_av2_Items) - 1
		Local $l_i_New = $l_av2_Items[$i][$GC_I_INVENTORY_QUANTITY] > 0 ? $l_av2_Items[$i][$GC_I_INVENTORY_QUANTITY] : 1
		For $k = 0 To UBound($a_av2_Before) - 1
			If $a_av2_Before[$k][0] = $l_av2_Items[$i][$GC_I_INVENTORY_ITEMID] Then $l_i_New -= ($a_av2_Before[$k][1] > 0 ? $a_av2_Before[$k][1] : 1)
		Next
		If $l_i_New <= 0 Then ContinueLoop
		Local $l_p_Item = $l_av2_Items[$i][$GC_I_INVENTORY_PTR], $l_i_Row = -1
		For $j = $l_i_First To UBound($g_av2_InvJobItems) - 1
			If Inv_Matches($l_p_Item, $j) Then $l_i_Row = $j
		Next
		If $l_i_Row < 0 Then
			$l_i_Row = UBound($g_av2_InvJobItems)
			ReDim $g_av2_InvJobItems[$l_i_Row + 1][$GC_I_INVJOB_COLS]
			Local $l_as_Cells = StringSplit(Inv_ItemLine($l_p_Item, $l_av2_Items[$i][$GC_I_INVENTORY_BAG], $l_av2_Items[$i][$GC_I_INVENTORY_SLOT], False, $l_i_Budget), @TAB, 2)
			$g_av2_InvJobItems[$l_i_Row][$GC_I_INVJOB_WHO] = Inv_CurrentName()
			$g_av2_InvJobItems[$l_i_Row][$GC_I_INVJOB_MODEL] = Item_GetItemInfoByPtr($l_p_Item, "ModelID")
			$g_av2_InvJobItems[$l_i_Row][$GC_I_INVJOB_EXTRA] = Item_GetItemInfoByPtr($l_p_Item, "ExtraID")
			$g_av2_InvJobItems[$l_i_Row][$GC_I_INVJOB_MOD] = StringTrimLeft(String(Item_GetModStruct($l_p_Item)), 2)
			$g_av2_InvJobItems[$l_i_Row][$GC_I_INVJOB_NAME] = UBound($l_as_Cells) > 11 ? StringStripWS($l_as_Cells[11], 3) : "An item"
			$g_av2_InvJobItems[$l_i_Row][$GC_I_INVJOB_QTY] = 0
			$g_av2_InvJobItems[$l_i_Row][$GC_I_INVJOB_DONE] = 0
			$g_av2_InvJobItems[$l_i_Row][$GC_I_INVJOB_CUSTOM] = False
			$g_av2_InvJobItems[$l_i_Row][$GC_I_INVJOB_OWNER] = ""
			$g_av2_InvJobItems[$l_i_Row][$GC_I_INVJOB_OP] = ""
		EndIf
		$g_av2_InvJobItems[$l_i_Row][$GC_I_INVJOB_QTY] += $l_i_New
	Next
	For $j = $l_i_First To UBound($g_av2_InvJobItems) - 1
		$g_av2_InvJobItems[$j][$GC_I_INVJOB_DONE] = Inv_Transfer($j, True, $g_av2_InvJobItems[$j][$GC_I_INVJOB_QTY])
		If @error = 0 And $g_av2_InvJobItems[$j][$GC_I_INVJOB_DONE] >= $g_av2_InvJobItems[$j][$GC_I_INVJOB_QTY] Then ContinueLoop
		$g_b_InvJobHold = True ; the bot stays idle: the farm would sell it
		Inv_Error($g_av2_InvJobItems[$j][$GC_I_INVJOB_NAME] & " did not go into the chest; " & Inv_CurrentName() & " carries it and the bot stays paused")
	Next
EndFunc   ;==>Inv_StoreNew

Func Inv_LayoutOpen()
	Local $l_i_Open = 0
	For $i = 0 To UBound($g_av2_InvJobItems) - 1
		If $g_av2_InvJobItems[$i][$GC_I_INVJOB_DONE] < $g_av2_InvJobItems[$i][$GC_I_INVJOB_QTY] Then $l_i_Open += 1
	Next
	Return $l_i_Open
EndFunc   ;==>Inv_LayoutOpen

Func Inv_RunReceive($a_s_Base)
	If Not Inv_SwitchCharacter($a_s_Base) Then
		Inv_Error("Could not log in " & $a_s_Base)
		Return "failed"
	EndIf
	Inv_Status($a_s_Base & " is going to Great Temple of Balthazar")
	If Not Inv_GoTemple() Or Not Inv_WaitLoaded() Then
		If Inv_Cancelled() Then Return "cancelled"
		Inv_Error($a_s_Base & " could not travel to Great Temple of Balthazar")
		Return "failed"
	EndIf
	Local $l_h_Idle = TimerInit(), $l_i_Items = 0
	Local $l_b_Collect = ($g_s_InvJobKind = "collect"), $l_b_Traded = False, $l_b_Met = False
	If $l_b_Collect Then Inv_SyncTraders(True)
	If Not Inv_TradeOpen() Then Trade_InitTradePartner() ; forget earlier requests, but not one that is waiting for an answer right now
	; Collecting ends by itself a while after the last trade.
	While ($l_b_Collect Or Inv_LayoutOpen() > 0) And Not ($l_b_Collect And $g_b_InvJobHold) _
		And TimerDiff($l_h_Idle) < (($l_b_Traded And $l_b_Collect) ? $GC_I_INV_COLLECT_IDLE_MS : $l_b_Collect ? $GC_I_INV_PLAYER_WAIT_MS : $GC_I_INV_TRADE_WAIT_MS)
		If Inv_Cancelled() Or Not AddOns_GWRunning() Then ExitLoop
		If AddOns_GetEmptyInventorySlotCount() < $GC_I_INV_TRADE_SLOTS And Not Inv_ParkFor($GC_I_INV_TRADE_SLOTS) Then
			Inv_Error($a_s_Base & " needs 7 free bag slots to receive items")
			ExitLoop
		EndIf
		If Not StoC_WatchTrade() Then
			Inv_Error("Trades cannot be watched on this game build; nothing was traded")
			ExitLoop
		EndIf
		Inv_Status($a_s_Base & " is waiting for " & $g_s_InvJobPartner & " in Great Temple of Balthazar, " & Inv_DistrictLabel())
		If $l_b_Collect And Not $l_b_Met And Inv_FindPartner() <> 0 Then
			$l_b_Met = True
			Agent_GoPlayer(Inv_FindPartner()) ; walk over, so that the trader does not have to look for this character
		EndIf
		Local $l_h_Watch = TimerInit()
		While Not Inv_TradeOpen() And ($l_b_Met Or Not $l_b_Collect Or TimerDiff($l_h_Watch) < 1500) And TimerDiff($l_h_Watch) < 10000 And Not Inv_Cancelled() And AddOns_GWRunning()
			Sleep(50)
		WEnd
		If Inv_TradeOpen() Then
			Local $l_i_Arrived = Inv_ReceiveSession()
			If $l_i_Arrived <> 0 Then
				If $l_i_Arrived < 0 Then $l_i_Arrived = 0
				$l_b_Traded = True
				$l_i_Items += $l_i_Arrived
				$l_h_Idle = TimerInit()
				Inv_Status($a_s_Base & " received " & $l_i_Arrived & " item(s) from " & $g_s_InvJobPartner)
			EndIf
		EndIf
		StoC_UnwatchTrade()
	WEnd
	If AddOns_GWRunning() Then
		If Inv_TradeOpen() Then Trade_CancelTrade()
		Inv_Unpark()
		Inv_Snapshot()
	EndIf
	Inv_Status("Received " & $l_i_Items & " item(s) from " & $g_s_InvJobPartner)
	If $l_b_Collect And $l_b_Traded And Not $g_b_InvJobHold Then Return "done"
	If Not $l_b_Collect And Inv_LayoutOpen() = 0 Then Return "done"
	If $l_i_Items > 0 Then Return "partial"
	Return Inv_Cancelled() ? "cancelled" : "failed"
EndFunc   ;==>Inv_RunReceive
#EndRegion InventoryLayout

#Region InventoryDelete
; Destroys one whole stack that lies in the bags. The slot is read again right before: only the item the user confirmed may go.
Func Inv_DestroySlot($a_i_Bag, $a_i_Slot, $a_i_ItemID, $a_i_Quantity, $a_i_Job)
	Local $l_p_Item = Item_GetItemBySlot($a_i_Bag, $a_i_Slot)
	If $l_p_Item = 0 Or Item_GetItemInfoByPtr($l_p_Item, "ItemID") <> $a_i_ItemID Then Return False
	If Item_GetItemInfoByPtr($l_p_Item, "Quantity") <> $a_i_Quantity Or Not Inv_Matches($l_p_Item, $a_i_Job) Then Return False
	Item_DestroyItem($a_i_ItemID)
	Local $l_h_Timer = TimerInit()
	Do
		Sleep(50)
		$l_p_Item = Item_GetItemBySlot($a_i_Bag, $a_i_Slot)
		If Inv_Loaded() And ($l_p_Item = 0 Or Item_GetItemInfoByPtr($l_p_Item, "ItemID") <> $a_i_ItemID) Then Return True
	Until TimerDiff($l_h_Timer) > 5000 + Other_GetPing() Or Not AddOns_GWRunning()
	Return False
EndFunc   ;==>Inv_DestroySlot

; Job line $a_i_Job on the logged-in character. The chest's items and parts of a stack move to a free bag slot first.
Func Inv_DeleteLine($a_i_Job)
	Local $l_b_FromChest = ($g_av2_InvJobItems[$a_i_Job][$GC_I_INVJOB_WHO] = $GC_S_INV_STORAGE), $l_s_Name = $g_av2_InvJobItems[$a_i_Job][$GC_I_INVJOB_NAME]
	While True
		Local $l_i_Left = $g_av2_InvJobItems[$a_i_Job][$GC_I_INVJOB_QTY] - $g_av2_InvJobItems[$a_i_Job][$GC_I_INVJOB_DONE]
		If $l_i_Left <= 0 Or Inv_Cancelled() Or Not AddOns_GWRunning() Then Return
		Local $l_av2_Items = $l_b_FromChest ? Item_GetStorageArray(True) : Item_GetInventoryArray(True, True, True, True, True)
		Local $l_i_Row = -1
		For $i = 0 To UBound($l_av2_Items) - 1
			If $l_av2_Items[$i][$GC_I_INVENTORY_MODELID] <> $g_av2_InvJobItems[$a_i_Job][$GC_I_INVJOB_MODEL] Then ContinueLoop
			If Not Inv_Matches($l_av2_Items[$i][$GC_I_INVENTORY_PTR], $a_i_Job) Then ContinueLoop
			$l_i_Row = $i
			ExitLoop
		Next
		If $l_i_Row < 0 Then Return Inv_Error($l_s_Name & " was not found where the last scan saw it")
		Local $l_i_Stack = $l_av2_Items[$l_i_Row][$GC_I_INVENTORY_QUANTITY]
		Local $l_i_Take = $l_i_Left < $l_i_Stack ? $l_i_Left : $l_i_Stack
		If $l_i_Take > 250 Then $l_i_Take = 250
		Local $l_i_Bag = $l_av2_Items[$l_i_Row][$GC_I_INVENTORY_BAG], $l_i_Slot = $l_av2_Items[$l_i_Row][$GC_I_INVENTORY_SLOT]
		Local $l_i_ItemID = $l_av2_Items[$l_i_Row][$GC_I_INVENTORY_ITEMID]
		If $l_b_FromChest Or $l_i_Take < $l_i_Stack Then
			$l_i_ItemID = Inv_Withdraw($l_av2_Items[$l_i_Row][$GC_I_INVENTORY_PTR], $l_i_Take, $l_i_Bag, $l_i_Slot)
			Local $l_i_Full = @error, $l_av2_None[0][$GC_I_INVROW_COLS]
			If $l_i_Full = 1 And Inv_Park($l_av2_None, $l_i_Bag, $l_i_Slot) Then ContinueLoop ; there is a free slot now
			If $l_i_Full = 1 Then Return Inv_Error(Inv_CurrentName() & " has no free bag slot for " & $l_s_Name)
			If $l_i_ItemID = 0 Then Return Inv_Error("Moving " & $l_s_Name & " to the bags failed; it was not deleted")
		EndIf
		If Not Inv_DestroySlot($l_i_Bag, $l_i_Slot, $l_i_ItemID, $l_i_Take, $a_i_Job) Then _
			Return Inv_Error($l_s_Name & " could not be deleted" & ($l_b_FromChest ? "; " & Inv_CurrentName() & " carries it now" : ""))
		$g_av2_InvJobItems[$a_i_Job][$GC_I_INVJOB_DONE] += $l_i_Take
		AddOns_Out("[INFO] Inventory: deleted " & $l_i_Take & " x " & $l_s_Name)
	WEnd
EndFunc   ;==>Inv_DeleteLine

Func Inv_RunDelete($a_s_Base)
	Local $l_b_Chest = False, $l_i_Total = UBound($g_av2_InvJobItems)
	Local $l_as_Order = Inv_JobOrder($a_s_Base, $l_b_Chest)
	For $k = 0 To UBound($l_as_Order) - 1
		If Inv_Cancelled() Then ExitLoop
		If Not Inv_SwitchCharacter($l_as_Order[$k]) Then
			If Not Inv_Cancelled() Then Inv_Error("Could not log in " & $l_as_Order[$k] & "; its items were not deleted")
			ContinueLoop
		EndIf
		Inv_Status($l_as_Order[$k] & " is deleting items")
		For $j = 0 To $l_i_Total - 1
			Local $l_s_Who = $g_av2_InvJobItems[$j][$GC_I_INVJOB_WHO]
			; The first character that gets in also takes care of the chest.
			If $l_s_Who = $l_as_Order[$k] Or ($l_b_Chest And $l_s_Who = $GC_S_INV_STORAGE) Then Inv_DeleteLine($j)
		Next
		$l_b_Chest = False
		Inv_Unpark()
		Inv_Snapshot()
	Next
	Local $l_i_Done = 0, $l_i_Part = 0
	For $i = 0 To $l_i_Total - 1
		If $g_av2_InvJobItems[$i][$GC_I_INVJOB_DONE] >= $g_av2_InvJobItems[$i][$GC_I_INVJOB_QTY] Then
			$l_i_Done += 1
		ElseIf $g_av2_InvJobItems[$i][$GC_I_INVJOB_DONE] > 0 Then
			$l_i_Part += 1
		EndIf
	Next
	Inv_Status("Deleted " & $l_i_Done & " of " & $l_i_Total & " item(s)")
	If $l_i_Done = $l_i_Total Then Return "done"
	If Inv_Cancelled() Then Return "cancelled"
	Return $l_i_Done + $l_i_Part > 0 ? "partial" : "failed"
EndFunc   ;==>Inv_RunDelete
#EndRegion InventoryDelete
#EndRegion Inventory
