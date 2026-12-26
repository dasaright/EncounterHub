#include-once
Global Const $GC_I_SUPPLY_TRADER_LOT = 10
Global Const $GC_I_SUPPLY_STACK = 250
Global $g_a_SupplyQuoteModel[12], $g_a_SupplyQuoteID[12] ; trader item IDs cached per material model
Global $g_i_SupplyEctoQuote = 0 ; last Argus offer for one ecto
Global $g_b_SupplyStop = False ; set by a routine (ConsCrafter farm) to end ecto selling early
; Minimum time between trader transactions: ~6 per second.
Global Const $GC_I_SUPPLY_TRADE_INTERVAL_MS = 165
Global $g_h_SupplyLastTrade = 0
Global Const $GC_I_SUPPLY_EMBARK = 857
Global Const $GC_I_SUPPLY_RES_SCROLL = 26501
; Materials, by index: 0-4 bones, plant fibres, dust, feathers, iron and 5-6 granite, scales (Shad, lots of 10);
; 7-8 Jadeite Shards, Monstrous Eyes (Argus, one at a time).
Global Const $GC_I_SUPPLY_MATS = 9
Global Const $GC_S_SUPPLY_JADEITE = "Jadeite Summoning Stone"
Global $g_i_SupplyDeepMap = 0 ; The Deep's map ID, learned on the first scroll trip
Global $g_b_SupplyBusy = False
Func Supply_ConfigPath()
    Return @ScriptDir & "\Config\supply.ini"
EndFunc
Func Supply_CharacterName()
    Return GUI_StripCharacterEnum(GUICtrlRead($g_i_CtrlID_Combo_CharInput))
EndFunc
Func Supply_CharacterFileKey()
    Return StringRegExpReplace(Supply_CharacterName(), "[^A-Za-z0-9 _-]", "_")
EndFunc
Func Supply_RequestPath()
    Return @ScriptDir & "\Config\supply.manual." & Supply_CharacterFileKey() & ".request"
EndFunc
Func Supply_RunningPath()
    Return @ScriptDir & "\Config\supply.manual." & Supply_CharacterFileKey() & ".running"
EndFunc
Func Supply_ManualRequestPending()
    Return FileExists(Supply_RequestPath())
EndFunc
; Known Embark Beach NPC positions (same coordinates used by gw-suite and BotsHub).
; Name decoding is asynchronous and can time out, so these positions are used to
; walk to the NPC first and as a fallback when the name lookup comes back empty.
Func Supply_NPCCoords($name, ByRef $x, ByRef $y)
    Switch $name
        Case "Shad" ; basic material trader
            $x=2997
            $y=-2271
        Case "Argus" ; rare material trader
            $x=2928
            $y=-2452
        Case "Kwat" ; Essence of Celerity
            $x=3666
            $y=90
        Case "Alcus Nailbiter" ; Armor of Salvation and Scrolls of Resurrection
            $x=3743
            $y=-106
        Case "Eyja" ; Grail of Might
            $x=3414
            $y=644
        Case Else
            Return False
    EndSwitch
    Return True
EndFunc
Func Supply_NPCByName($name)
    Local $agents = Agent_GetAgentArray()
    For $i = 1 To $agents[0]
        Local $p = $agents[$i]
        If Not Agent_GetAgentInfo($p,"IsLivingType") Then ContinueLoop
        If StringInStr(Agent_GetAgentInfo($p,"Name"),$name)>0 Then Return $p
    Next
    Return 0
EndFunc
Func Supply_NPCNearXY($x, $y, $maxRange=600)
    Local $agents = Agent_GetAgentArray()
    Local $best=0, $bestDist=$maxRange
    For $i = 1 To $agents[0]
        Local $p = $agents[$i]
        If Not Agent_GetAgentInfo($p,"IsLivingType") Then ContinueLoop
        If Agent_GetAgentInfo($p,"Allegiance")<>$GC_I_ALLEGIANCE_NPC Then ContinueLoop ; NPCs only, never players
        If Agent_GetAgentInfo($p,"IsDead") Then ContinueLoop
        Local $d=Agent_GetDistanceToXY($x,$y,$p)
        If $d<$bestDist Then
            $best=$p
            $bestDist=$d
        EndIf
    Next
    Return $best
EndFunc
Func Supply_NPC($name)
    Local $x=0,$y=0
    Local $hasCoords=Supply_NPCCoords($name,$x,$y)
    ; Retry the name lookup: a decode that times out returns an empty name.
    For $attempt=1 To 3
        Local $p=Supply_NPCByName($name)
        If $p<>0 Then Return $p
        If $hasCoords Then
            $p=Supply_NPCNearXY($x,$y)
            If $p<>0 Then
                AddOns_Out("[SUPPLY] Using NPC at the known position of "&$name&" (name lookup unavailable)")
                Return $p
            EndIf
        EndIf
        Sleep(500)
    Next
    Return 0
EndFunc
; Movement packets walk in a straight line, so Embark Beach obstacles must be
; avoided with waypoints (the same route gw-suite uses): central start point
; (2000,250), then the trader corner (2619,-1986) or the crafter area.
Func Supply_Approach($name, ByRef $ax, ByRef $ay)
    Switch $name
        Case "Shad", "Argus"
            $ax=2619
            $ay=-1986
        Case "Kwat"
            $ax=3550
            $ay=60
        Case "Alcus Nailbiter"
            $ax=3605
            $ay=-50
        Case "Eyja"
            $ax=3405
            $ay=450
        Case Else
            Return False
    EndSwitch
    Return True
EndFunc
; Walk from wherever the character spawned in Embark Beach to the central start point
; (2000,250), using the per-spawn routes from gw-suite's MoveToStartingPointEmbark.
; The nearest known spawn is used, since the character may have moved a little.
Func Supply_MoveToCentre()
    ; spawnX, spawnY, then up to two waypoints (0,0 = unused)
    Local $routes[11][6]=[ _
        [3385,444,0,0,0,0], _
        [325,-2533,-116,-1084,750,-215], _
        [1055,-3165,-116,-1084,750,-215], _
        [-1370,967,-960,301,0,0], _
        [-1739,144,-960,301,0,0], _
        [2469,2001,0,0,0,0], _
        [-3335,116,-2364,618,0,0], _
        [-2998,-1288,-1486,453,0,0], _
        [-2792,2626,-1486,453,0,0], _
        [726,3769,1171,1694,0,0], _
        [1166,2568,1171,1694,0,0]]
    If Agent_GetDistanceToXY(2000,250)<400 Then Return True
    Local $best=-1,$bestDist=1600
    For $r=0 To 10
        Local $d=Agent_GetDistanceToXY($routes[$r][0],$routes[$r][1])
        If $d<$bestDist Then
            $best=$r
            $bestDist=$d
        EndIf
    Next
    If $best>=0 Then
        For $w=2 To 4 Step 2
            If $routes[$best][$w]=0 And $routes[$best][$w+1]=0 Then ContinueLoop
            AddOns_MoveTo($routes[$best][$w],$routes[$best][$w+1],"",50)
        Next
    EndIf
    AddOns_MoveTo(2000,250,"",50)
    Return Agent_GetDistanceToXY(2000,250)<400
EndFunc
Func Supply_WalkTo($name)
    Local $x=0,$y=0,$ax=0,$ay=0
    ; Magi Ket (rare scroll trader) stands near the material traders: walk to their corner first.
    If $name="Magi Ket" Then
        If Map_GetMapID()=$GC_I_SUPPLY_EMBARK Then Supply_WalkTo("Shad")
        Return
    EndIf
    If Not Supply_NPCCoords($name,$x,$y) Then Return
    If Agent_GetDistanceToXY($x,$y)<=300 Then Return
    Supply_Approach($name,$ax,$ay)
    ; Leave the current area through its own waypoint first (standing at an NPC,
    ; the straight line to the next area is blocked), then go to the target area.
    ; If that leg fails, route through the central start point and try again.
    If Agent_GetDistanceToXY(2619,-1986)<700 Then
        AddOns_MoveTo(2619,-1986,"",30) ; trader corner exit
    ElseIf Agent_GetDistanceToXY(3550,60)<800 Then
        AddOns_MoveTo(3550,60,"",30) ; crafter area exit
    Else
        ; Fresh from the spawn point: follow that spawn's route through the central start point.
        Supply_MoveToCentre()
    EndIf
    If Agent_GetDistanceToXY($ax,$ay)>200 And Not AddOns_MoveTo($ax,$ay,"",30) Then
        AddOns_MoveTo(2000,250,"",50)
        AddOns_MoveTo($ax,$ay,"",30)
    EndIf
EndFunc
Func Supply_Talk($name)
    ; Walk near the NPC first so it is in range and loaded before searching.
    Supply_WalkTo($name)
    Local $p = Supply_NPC($name)
    If $p=0 Then
        AddOns_Out("[SUPPLY] NPC not found: "&$name)
        Return False
    EndIf
    ; Agent_GoNPC only starts the walk; keep re-sending it until the character arrives.
    Local $timer=TimerInit(),$resend=TimerInit()
    Agent_GoNPC($p)
    While Agent_GetDistance($p)>250 And TimerDiff($timer)<20000
        ; within talking range but blocked short of 250: stop waiting after 3 s.
        If Agent_GetDistance($p)<=400 And TimerDiff($timer)>3000 Then ExitLoop
        Sleep(250)
        If TimerDiff($resend)>2000 Then
            Agent_GoNPC($p)
            $resend=TimerInit()
        EndIf
    WEnd
    ; counters can stop the character just short of 250 (Argus from Shad stops at ~257);
    ; the trade window still opens, so only give up when clearly out of reach.
    If Agent_GetDistance($p)>400 Then
        AddOns_Out("[SUPPLY] Could not reach NPC: "&$name&" (player at "&Round(Agent_GetAgentInfo(-2,"X"))&","&Round(Agent_GetAgentInfo(-2,"Y"))&", "&Round(Agent_GetDistance($p))&" away)")
        Return False
    EndIf
    Agent_GoNPC($p)
    Sleep(1000)
    ; diagnostics, which agent was actually talked to.
    AddOns_Out("[SUPPLY] Talking to "&$name&": agent "&Agent_GetAgentInfo($p,"ID")&" '"&Agent_GetAgentInfo($p,"Name")&"' at "& _
        Round(Agent_GetAgentInfo($p,"X"))&","&Round(Agent_GetAgentInfo($p,"Y"))&", "&Round(Agent_GetDistance($p))&" away")
    Return True
EndFunc
Func Supply_Count($model)
    Return AddOns_GetInventoryItemCountbyModelID($model,True)
EndFunc
Func Supply_Stock($item)
    Local $model=0,$npc="",$need[5],$batch=1
    If Not Supply_Recipe($item,$model,$npc,$need,$batch) Then Return 0
    Return Supply_Count($model)
EndFunc
Func Supply_QuoteSell($itemID, $timeoutMs=3000)
    ; Wait for a NEW quote: the last quote may already be for this same item (e.g. the
    ; Full Conset price estimate), so matching the item ID alone can return a stale price.
    Local $old=Memory_Read($g_i_TraderQuoteID)
    DllStructSetData($g_d_RequestQuoteSell,2,$itemID)
    Core_Enqueue($g_p_RequestQuoteSell,8)
    Local $timer=TimerInit()
    Do
        Sleep(10)
    Until Memory_Read($g_i_TraderQuoteID)<>$old Or TimerDiff($timer)>$timeoutMs
    If Memory_Read($g_i_TraderQuoteID)=$old Then Return 0
    If Memory_Read($g_i_TraderCostID,"dword")<>$itemID Then Return 0
    Return Memory_Read($g_f_TraderCostValue,"dword")
EndFunc
; Sell ectos to the rare material trader while the live quote stays at or above
; $minimum: ~3 sales per second, carried gold kept around 20k by depositing as it
; goes, and sales verified in bulk (every 10) instead of one by one.
Func Supply_SellEctos($minimum, $goldTarget=0)
    Local $model=$GC_I_MODELID_GLOB_OF_ECTOPLASM
    If Supply_Count($model)=0 Then Return True
    If Not Supply_Talk("Argus") Then Return False
    Local $items=Item_GetInventoryArray()
    Local $start=Supply_Count($model),$sold=0,$earned=0,$stopReason=""
    For $i=0 To UBound($items,$UBOUND_ROWS)-1
        If $items[$i][$GC_I_INVENTORY_MODELID]<>$model Then ContinueLoop
        Local $id=$items[$i][$GC_I_INVENTORY_ITEMID],$qty=$items[$i][$GC_I_INVENTORY_QUANTITY]
        For $j=1 To $qty
            Local $price=Supply_QuoteSell($id)
            If $price<=0 Then
                If Not Supply_Talk("Argus") Then Return False
                $price=Supply_QuoteSell($id)
            EndIf
            If $price<=0 Then
                $stopReason="no live quote"
                ExitLoop 2
            EndIf
            If $sold=0 Then Supply_PublishPrices(0,0,0,0,0,$price)
            $g_i_SupplyEctoQuote=$price
            If $goldTarget>0 And Item_GetInventoryInfo("GoldCharacter")+Item_GetInventoryInfo("GoldStorage")>=$goldTarget Then ExitLoop 2
            If $g_b_SupplyStop Then
                $stopReason="stop requested"
                ExitLoop 2
            EndIf
            If $price<$minimum Then
                $stopReason="quote "&$price&"g is below the "&$minimum&"g minimum"
                ExitLoop 2
            EndIf
            ; Never let a sale push carried gold over the 100k cap.
            If Item_GetInventoryInfo("GoldCharacter")+$price>100000 Then Supply_KeepGold()
            If Item_GetInventoryInfo("GoldCharacter")+$price>100000 Then
                $stopReason="carried gold "&Item_GetInventoryInfo("GoldCharacter")&"g cannot be deposited (bank "&Item_GetInventoryInfo("GoldStorage")&"g of 1,000,000g)"
                ExitLoop 2
            EndIf
            Supply_PaceTrade()
            Core_Enqueue($g_p_TraderSell,4)
            $sold+=1
            $earned+=$price
            If Mod($sold,10)=0 Then
                Supply_KeepGold()
                If Not Supply_WaitGone($model,$start-($sold-6),2000) Then
                    $stopReason="sales are not going through (sent "&$sold&", sold "&($start-Supply_Count($model))&")"
                    ExitLoop 2
                EndIf
            EndIf
        Next
    Next
    Supply_WaitGone($model,$start-$sold,3000)
    Supply_KeepGold()
    Local $confirmed=$start-Supply_Count($model)
    If $sold>0 Then AddOns_Out("[SUPPLY] Sold "&$confirmed&" ecto(s) for about "&$earned&"g"&($stopReason<>"" ? "; stopped: "&$stopReason : ""))
    If $sold=0 And $stopReason<>"" Then AddOns_Out("[SUPPLY] No ectos sold: "&$stopReason)
    If $confirmed<$sold-6 Then
        AddOns_Out("[SUPPLY] Ecto sales not confirmed (sent "&$sold&", sold "&$confirmed&"); stopping")
        Return False
    EndIf
    Return True
EndFunc
; Wait until at most $expected of $model are carried (items leaving the bags).
Func Supply_WaitGone($model, $expected, $timeoutMs)
    Local $t=TimerInit()
    While Supply_Count($model)>$expected And TimerDiff($t)<$timeoutMs
        Sleep(50)
    WEnd
    Return Supply_Count($model)<=$expected
EndFunc
; Trader stock is not in the regular merchant item list, and the trader's item
; changes after each purchase. Like GwAu3's Merchant_BuyItem, find the trader's
; item in the global item array (matching model, not in a bag, not on the ground).
; Newest IDs are tried first because older entries can be stale.
Func Supply_TraderItemIDs($model)
    Local $ids[1]=[0]
    ; the open trade window's own list comes first; it names exactly what is for sale.
    Local $base=Merchant_GetMerchantItemsBase(), $size=Merchant_GetMerchantItemsSize()
    If $base<>0 And $size>0 And $size<200 Then
        For $i=0 To $size-1
            Local $id=Memory_Read($base+0x4*$i)
            If $id=0 Then ContinueLoop
            Local $ip=Item_GetItemPtr($id)
            If $ip=0 Or Memory_Read($ip+0x2C,"dword")<>$model Then ContinueLoop
            $ids[0]+=1
            ReDim $ids[$ids[0]+1]
            $ids[$ids[0]]=$id
        Next
    EndIf
    Local $listed=$ids[0]
    ; Then every loose item of the model, newest first (used-up stacks linger here too).
    Local $items=Item_GetItemArray()
    For $i=$items[0] To 1 Step -1
        Local $p=$items[$i]
        If Memory_Read($p+0x2C,"dword")<>$model Then ContinueLoop
        If Memory_Read($p+0xC,"ptr")<>0 Then ContinueLoop ; in a player bag
        If Memory_Read($p+0x4,"dword")<>0 Then ContinueLoop ; on the ground
        Local $itemID=Item_ItemID($p), $dup=False
        For $k=1 To $listed
            If $ids[$k]=$itemID Then $dup=True
        Next
        If $dup Then ContinueLoop
        $ids[0]+=1
        ReDim $ids[$ids[0]+1]
        $ids[$ids[0]]=$itemID
    Next
    Return $ids
EndFunc
; Returns the live price of one trader transaction (one 10-unit lot for common
; materials) and leaves that quote active so Supply_TraderBuy() executes it.
Func Supply_QuoteBuy($model)
    ; The trader item ID is cached so each lot does not rescan the whole item array;
    ; the cache is refreshed whenever a quote for it fails.
    Local $diag=""
    Local $slot=-1
    For $c=0 To 11
        If $g_a_SupplyQuoteModel[$c]=$model Then $slot=$c
    Next
    If $slot>=0 And $g_a_SupplyQuoteID[$slot]<>0 Then
        Local $cached=Supply_QuoteItem($g_a_SupplyQuoteID[$slot],1000)
        If $cached>0 Then Return $cached
        $diag="cached item "&$g_a_SupplyQuoteID[$slot]&" no quote; "
    EndIf
    If $slot<0 Then
        For $c=0 To 11
            If $g_a_SupplyQuoteModel[$c]=0 Then
                $slot=$c
                ExitLoop
            EndIf
        Next
        If $slot<0 Then $slot=0
        $g_a_SupplyQuoteModel[$slot]=$model
    EndIf
    Local $ids=Supply_TraderItemIDs($model)
    $diag&=$ids[0]&" candidate(s)"
    ; bought-and-used stacks linger in the item array looking like trader items, and the
    ; real listing can be older than all of them, so try every candidate (400 ms each after the first 3).
    For $n=1 To $ids[0]
        Local $value=Supply_QuoteItem($ids[$n],($n<=3 ? 1000 : 400))
        If $n<=12 Then $diag&=($n=1 ? ": " : ", ")&$ids[$n]&"="&$value
        If $value>0 And $n>1 Then AddOns_Out("[SUPPLY] Quote for model "&$model&" came from candidate "&$n&" of "&$ids[0]&" (item "&$ids[$n]&")")
        If $value>0 Then
            $g_a_SupplyQuoteID[$slot]=$ids[$n]
            Return $value
        EndIf
    Next
    $g_a_SupplyQuoteID[$slot]=0
    ; diagnostics for "no quote".
    AddOns_Out("[SUPPLY] No quote for model "&$model&" ("&$diag&"); last quote id "&Memory_Read($g_i_TraderQuoteID)& _
        ", last cost item "&Memory_Read($g_i_TraderCostID,"dword")&", item array size "&Item_GetItemArray()[0])
    Return 0
EndFunc
Func Supply_QuoteItem($id, $timeoutMs=3000)
    Local $old=Memory_Read($g_i_TraderQuoteID)
    DllStructSetData($g_d_RequestQuote,2,$id)
    Core_Enqueue($g_p_RequestQuote,8)
    Local $timer=TimerInit()
    Do
        Sleep(10)
    Until Memory_Read($g_i_TraderQuoteID)<>$old Or TimerDiff($timer)>$timeoutMs
    If Memory_Read($g_i_TraderQuoteID)=$old Then Return 0
    If Memory_Read($g_i_TraderCostID,"dword")<>$id Then Return 0
    Return Memory_Read($g_f_TraderCostValue,"dword")
EndFunc
; Executes exactly one trader transaction for the quote currently held.
; Hold the next trader transaction until the pacing interval has passed.
Func Supply_PaceTrade()
    If $g_h_SupplyLastTrade<>0 Then
        While TimerDiff($g_h_SupplyLastTrade)<$GC_I_SUPPLY_TRADE_INTERVAL_MS
            Sleep(5)
        WEnd
    EndIf
    $g_h_SupplyLastTrade=TimerInit()
EndFunc
Func Supply_TraderBuy()
    ; Core_Enqueue has no return value; success is confirmed by the inventory count.
    Core_Enqueue($g_p_TraderBuy,4)
    Return True
EndFunc
Func Supply_ManualConsetOK()
    If Not Supply_Talk("Shad") Then Return False
    Local $dust=Supply_QuoteBuy($GC_I_MODELID_DUST),$feathers=Supply_QuoteBuy($GC_I_MODELID_FEATHERS)
    Local $bones=Supply_QuoteBuy($GC_I_MODELID_BONES),$iron=Supply_QuoteBuy($GC_I_MODELID_IRON)
    If $dust<=0 Or $feathers<=0 Or $bones<=0 Or $iron<=0 Then Return False
    Local $items=Item_GetInventoryArray(),$ectoID=0
    For $i=0 To UBound($items,$UBOUND_ROWS)-1
        If $items[$i][$GC_I_INVENTORY_MODELID]=$GC_I_MODELID_GLOB_OF_ECTOPLASM Then
            $ectoID=$items[$i][$GC_I_INVENTORY_ITEMID]
            ExitLoop
        EndIf
    Next
    If $ectoID=0 Then
        AddOns_Out("[SUPPLY] No ectos to sell; crafting Full Conset from carried and bank gold")
        Return True
    EndIf
    If Not Supply_Talk("Argus") Then Return False
    Local $ecto=Supply_QuoteSell($ectoID)
    Supply_PublishPrices($bones,0,$dust,$feathers,$iron,$ecto)
    Local $cost=10*$dust+5*$feathers+5*$bones+10*$iron+750
    ; Buy Cons exists to turn surplus gold into consumables and keep farming, so it crafts even at a "loss";
    ; the estimate is only logged. (The ConsCrafter farm has its own profit gate.)
    AddOns_Out("[SUPPLY] Full Conset estimate "&$cost&"g vs ecto "&$ecto&"g; crafting regardless of profit")
    Return True
EndFunc
; ---------------------------------------------------------------------------------------------
; Bulk supply production
;   1. Plan    - quote every needed material at Shad, work out how many units the total gold
;                (carried + bank) can afford at current prices, target 80% of that so rising
;                prices during the purchase are absorbed, then cap by inventory + storage space.
;   2. Buy     - buy every 10-unit lot for the whole plan in one visit to Shad, moving full
;                material stacks into storage whenever the bags fill up.
;   3. Craft   - walk to each crafter once and craft in batches, withdrawing materials from
;                storage between batches.
; ---------------------------------------------------------------------------------------------
Global Const $GC_I_SUPPLY_CRAFT_FEE = 250
Global Const $GC_F_SUPPLY_TARGET_SHARE = 0.8
Global Const $GC_I_SUPPLY_MAX_UNITS = 1000

Func Supply_MatModel($i)
    Switch $i
        Case 0
            Return $GC_I_MODELID_BONES
        Case 1
            Return $GC_I_MODELID_PLANT_FIBRES
        Case 2
            Return $GC_I_MODELID_DUST
        Case 3
            Return $GC_I_MODELID_FEATHERS
        Case 4
            Return $GC_I_MODELID_IRON
        Case 5
            Return $GC_I_MODELID_GRANITE
        Case 6
            Return $GC_I_MODELID_SCALES
        Case 7
            Return $GC_I_MODELID_JADEIT_SHARD
        Case 8
            Return $GC_I_MODELID_MONSTROUS_EYE
    EndSwitch
    Return 0
EndFunc
Func Supply_MatName($i)
    Local $names[9]=["bones","plant fibres","dust","feathers","iron","granite slabs","scales","Jadeite Shards","Monstrous Eyes"]
    Return $names[$i]
EndFunc
; Who sells material $i, and how many units one purchase gives.
Func Supply_MatTrader($i)
    Return $i>=7 ? "Argus" : "Shad"
EndFunc
Func Supply_MatLot($i)
    Return $i>=7 ? 1 : $GC_I_SUPPLY_TRADER_LOT
EndFunc
; Crafting fee per item: 1 platinum for Jadeite Summoning Stones, 250g for the others.
Func Supply_RecipeFee($item)
    Return $item=$GC_S_SUPPLY_JADEITE ? 1000 : $GC_I_SUPPLY_CRAFT_FEE
EndFunc
; Every consumable costs one skill point; without one the crafter silently makes nothing.
Func Supply_RecipeSkillPoints($item)
    Return 1
EndFunc
; Skill points the character may spend on crafting (all but the ConsCrafter "SkillPointReserve").
Func Supply_SpendableSkillPoints()
    Local $sp=World_GetWorldInfo("CurrentSkillPoints")-Int(IniRead(Supply_ConfigPath(),"ConsCrafter","SkillPointReserve","0"))
    Return $sp>0 ? $sp : 0
EndFunc
; Recipe for one crafted item: output model, crafter, per-item material needs (index 0-4)
; and the largest quantity to request in one craft.
Func Supply_Recipe($item, ByRef $model, ByRef $npc, ByRef $need, ByRef $batch)
    Local $n[$GC_I_SUPPLY_MATS]=[0,0,0,0,0,0,0,0,0]
    Switch $item
        Case "Essence of Celerity"
            $model=$GC_I_MODELID_ESSENCE_OF_CELERITY
            $npc="Kwat"
            $n[2]=50
            $n[3]=50
            $batch=33
        Case "Res Scrolls"
            $model=$GC_I_SUPPLY_RES_SCROLL
            $npc="Alcus Nailbiter" ; also crafts Scrolls of Resurrection
            $n[0]=25
            $n[1]=25
            $batch=33
        Case "Grail of Might"
            $model=$GC_I_MODELID_GRAIL_OF_MIGHT
            $npc="Eyja"
            $n[2]=50
            $n[4]=50
            $batch=33
        Case "Armor of Salvation"
            $model=$GC_I_MODELID_ARMOR_OF_SALVATION
            $npc="Alcus Nailbiter"
            $n[0]=50
            $n[4]=50
            $batch=33
        Case $GC_S_SUPPLY_JADEITE
            ; Alaris in The Deep: 10 Granite Slabs, 25 Scales, 5 Jadeite Shards, 2 Monstrous Eyes, 1 platinum, 1 skill point.
            $model=$GC_I_MODELID_JADEITE_SUMMONING_STONE
            $npc="Alaris"
            $n[5]=10
            $n[6]=25
            $n[7]=5
            $n[8]=2
            $batch=25
        Case Else
            Return False
    EndSwitch
    $need=$n
    Return True
EndFunc
; Items produced per planned unit (a Full Conset unit is one of each consumable).
Func Supply_ProfileItems($profile)
    If $profile="Full Conset" Then
        Local $set[3]=["Essence of Celerity","Grail of Might","Armor of Salvation"]
        Return $set
    EndIf
    Local $one[1]=[$profile]
    Return $one
EndFunc
; Materials the crafters can use (main bags only, as Merchant_CraftItem requires).
Func Supply_BagCount($model)
    Return AddOns_GetInventoryItemCountbyModelID($model,False)
EndFunc
; Materials available for this routine: main bags + regular storage panes.
; Material storage (Xunlai material tab, bag 6) keeps each common material in a fixed
; slot (same map as BotsHub): bones 1, iron 2, dust 10, plant fibres 11, feathers 12.
Func Supply_MatSlot($model)
    Switch $model
        Case $GC_I_MODELID_BONES
            Return 1
        Case $GC_I_MODELID_IRON
            Return 2
        Case $GC_I_MODELID_DUST
            Return 10
        Case $GC_I_MODELID_PLANT_FIBRES
            Return 11
        Case $GC_I_MODELID_FEATHERS
            Return 12
        Case $GC_I_MODELID_SCALES
            Return 4
        Case $GC_I_MODELID_GRANITE
            Return 9
        Case $GC_I_MODELID_MONSTROUS_EYE
            Return 21
        Case $GC_I_MODELID_JADEIT_SHARD
            Return 38
    EndSwitch
    ; other materials (e.g. ectos) use whichever material-storage slot already holds them.
    For $s=1 To 40
        Local $q=Item_GetItemBySlot($GC_I_INVENTORY_MATERIAL_STORAGE,$s)
        If $q<>0 And Memory_Read($q+0x2C,"dword")=$model Then Return $s
    Next
    Return 0
EndFunc
Func Supply_MatStoragePtr($model)
    Local $slot=Supply_MatSlot($model)
    If $slot=0 Then Return 0
    Local $p=Item_GetItemBySlot($GC_I_INVENTORY_MATERIAL_STORAGE,$slot)
    If $p=0 Then Return 0
    If Memory_Read($p+0x2C,"dword")<>$model Then Return 0
    Return $p
EndFunc
Func Supply_MatStorageCount($model)
    Local $p=Supply_MatStoragePtr($model)
    If $p=0 Then Return 0
    Return Memory_Read($p+0x4C,"short")
EndFunc
; Move every bag stack of a material into its material-storage slot. Returns the amount moved.
Func Supply_DepositMatStorage($model)
    Local $slot=Supply_MatSlot($model)
    If $slot=0 Then Return 0
    Local $start=Supply_Count($model)
    Local $items=Item_GetInventoryArray()
    For $r=0 To UBound($items,$UBOUND_ROWS)-1
        If $items[$r][$GC_I_INVENTORY_MODELID]<>$model Then ContinueLoop
        Local $before=Supply_Count($model)
        Item_MoveItem($items[$r][$GC_I_INVENTORY_ITEMID],$GC_I_INVENTORY_MATERIAL_STORAGE,$slot)
        Local $t=TimerInit()
        While Supply_Count($model)>=$before And TimerDiff($t)<1000
            Sleep(20)
        WEnd
        If Supply_Count($model)>=$before Then ExitLoop ; material storage slot is full
    Next
    Return $start-Supply_Count($model)
EndFunc
; Bring $amount of a material into the bags: regular storage tabs first, then material storage.
Func Supply_WithdrawMat($model, $amount)
    If $amount<=0 Then Return 0
    Local $start=Supply_BagCount($model)
    If AddOns_GetStorageItemCountbyModelID($model,False)>0 Then
        AddOns_WithdrawItemsFromStorage($model,-1,$amount)
        Local $t=TimerInit()
        While Supply_BagCount($model)<$start+1 And TimerDiff($t)<800
            Sleep(20)
        WEnd
    EndIf
    Local $remaining=$amount-(Supply_BagCount($model)-$start)
    While $remaining>0
        Local $p=Supply_MatStoragePtr($model)
        If $p=0 Then ExitLoop
        Local $qty=Memory_Read($p+0x4C,"short")
        If $qty<=0 Then ExitLoop
        Local $take=$remaining
        If $take>$qty Then $take=$qty
        If $take>$GC_I_SUPPLY_STACK Then $take=$GC_I_SUPPLY_STACK
        Local $slot=AddOns_GetEmptyInventorySlot()
        If $slot[0]=0 Then ExitLoop
        Local $before=Supply_BagCount($model)
        Item_MoveItem_($p,$slot[0],$slot[1],$take)
        Local $t2=TimerInit()
        While Supply_BagCount($model)<$before+$take And TimerDiff($t2)<1500
            Sleep(20)
        WEnd
        Local $got=Supply_BagCount($model)-$before
        If $got<=0 Then ExitLoop
        $remaining-=$got
    WEnd
    Return Supply_BagCount($model)-$start
EndFunc
Func Supply_MatOwned($i)
    ; Bags + regular storage tabs + material storage.
    Local $model=Supply_MatModel($i)
    Return Supply_BagCount($model)+AddOns_GetStorageItemCountbyModelID($model,True)
EndFunc
; Gold needed to buy the missing materials for $units plus the crafting fees.
Func Supply_PlanCost($units, ByRef $perUnit, ByRef $owned, ByRef $lotPrice, $itemsPerUnit)
    Local $cost=$GC_I_SUPPLY_CRAFT_FEE*$units*$itemsPerUnit
    For $i=0 To 4
        If $perUnit[$i]=0 Then ContinueLoop
        Local $missing=$perUnit[$i]*$units-$owned[$i]
        If $missing>0 Then $cost+=Ceiling($missing/$GC_I_SUPPLY_TRADER_LOT)*$lotPrice[$i]
    Next
    Return $cost
EndFunc
; New 250-stacks needed to hold the missing materials for $units.
Func Supply_PlanSlots($units, ByRef $perUnit, ByRef $owned)
    Local $slots=0
    For $i=0 To 4
        If $perUnit[$i]=0 Then ContinueLoop
        Local $missing=$perUnit[$i]*$units-$owned[$i]
        If $missing>0 Then $slots+=Ceiling(Ceiling($missing/$GC_I_SUPPLY_TRADER_LOT)*$GC_I_SUPPLY_TRADER_LOT/$GC_I_SUPPLY_STACK)
    Next
    Return $slots
EndFunc
; Move full stacks of the given materials into storage to free bag space.
Func Supply_StashMats(ByRef $perUnit)
    ; Free bag space: materials go to their material-storage slot first; full stacks that
    ; do not fit there go to the regular storage tabs.
    Local $before=AddOns_GetEmptyInventorySlotCount()
    For $i=0 To 4
        If $perUnit[$i]=0 Then ContinueLoop
        Supply_DepositMatStorage(Supply_MatModel($i))
        AddOns_DepositItemsToStorage(Supply_MatModel($i),-1,1,True,False)
    Next
    Sleep(200)
    Local $after=AddOns_GetEmptyInventorySlotCount()
    If $after>$before Then AddOns_Out("[SUPPLY] Moved materials to storage ("&($after-$before)&" bag slot(s) freed)")
    Return $after>$before
EndFunc
; Buy one 10-unit lot of material $i at Shad. Returns the price paid, 0 to stop buying.
; Keep carried gold around $target (like gw-suite's MinMaxGold): top up from the bank
; when it drops below $low or below $need, deposit the excess above $high. One
; storage transfer packet; the trader window stays open.
Func Supply_KeepGold($need=0, $target=20000, $low=10000, $high=30000)
    Local $gold=Item_GetInventoryInfo("GoldCharacter")
    If $gold<$low Or $gold<$need Then
        Local $want=$target
        If $want<$need Then $want=$need
        If $want>100000 Then $want=100000
        If $want>$gold And Item_GetInventoryInfo("GoldStorage")>0 Then
            Item_WithdrawGold($want-$gold)
            Local $t=TimerInit()
            Do
                Sleep(20)
            Until Item_GetInventoryInfo("GoldCharacter")<>$gold Or TimerDiff($t)>1500
        EndIf
    ElseIf $gold>$high And $need<=$target Then
        Item_DepositGold($gold-$target)
        ; Wait for the transfer to apply, otherwise the caller still sees the old amount.
        Local $td=TimerInit()
        Do
            Sleep(20)
        Until Item_GetInventoryInfo("GoldCharacter")<>$gold Or TimerDiff($td)>1500
    EndIf
    Return Item_GetInventoryInfo("GoldCharacter")>=$need
EndFunc
; Quote and buy one 10-unit lot of material $i without waiting for it to arrive
; (arrival is checked in bulk by the caller). Returns the price, 0 to stop buying.
Func Supply_BuyLot($i, $goldFloor)
    Local $model=Supply_MatModel($i)
    Local $quote=Supply_QuoteBuy($model)
    If $quote<=0 Then
        ; The trader window can close; reopen once and retry.
        If Not Supply_Talk("Shad") Then Return 0
        $quote=Supply_QuoteBuy($model)
    EndIf
    If $quote<=0 Then
        AddOns_Out("[SUPPLY] Shad has no quote for "&Supply_MatName($i)&" (out of stock?); stopping purchases and crafting what is complete")
        Return 0
    EndIf
    ; Keep enough total gold for the remaining crafting fees.
    If Item_GetInventoryInfo("GoldCharacter")+Item_GetInventoryInfo("GoldStorage")-$quote<$goldFloor Then
        AddOns_Out("[SUPPLY] Stopping purchases: "&Supply_MatName($i)&" now costs "&$quote&"g per 10; remaining gold is kept for the "&$goldFloor&"g of crafting fees")
        Return 0
    EndIf
    If Not Supply_KeepGold($quote) Then
        AddOns_Out("[SUPPLY] Stopping purchases: cannot carry "&$quote&"g for the next lot of "&Supply_MatName($i))
        Return 0
    EndIf
    Supply_PaceTrade()
    Supply_TraderBuy()
    Return $quote
EndFunc
; Craft up to $count of $item at its crafter, in batches. Returns the number crafted.
; Wait until at least $expected of $model are carried. Returns True when they are.
Func Supply_WaitArrival($model, $expected, $timeoutMs)
    Local $t=TimerInit()
    While Supply_Count($model)<$expected And TimerDiff($t)<$timeoutMs
        Sleep(50)
    WEnd
    Return Supply_Count($model)>=$expected
EndFunc
; Bag slots the materials for $units take that are not in the bags yet.
Func Supply_WithdrawSlots(ByRef $need, $units)
    Local $slots=0
    For $i=0 To $GC_I_SUPPLY_MATS-1
        If $need[$i]=0 Then ContinueLoop
        Local $short=$need[$i]*$units-Supply_BagCount(Supply_MatModel($i))
        If $short>0 Then $slots+=Ceiling($short/$GC_I_SUPPLY_STACK)
    Next
    Return $slots
EndFunc
Func Supply_CraftBulk($item, $count)
    Local $model=0,$npc="",$need[5],$batch=1
    If $count<=0 Or Not Supply_Recipe($item,$model,$npc,$need,$batch) Then Return 0
    Local $fee=Supply_RecipeFee($item),$sp=Supply_RecipeSkillPoints($item)
    Local $r=0
    For $i=0 To $GC_I_SUPPLY_MATS-1
        If $need[$i]>0 Then $r+=1
    Next
    Local $recipe[$r][2]
    $r=0
    For $i=0 To $GC_I_SUPPLY_MATS-1
        If $need[$i]=0 Then ContinueLoop
        $recipe[$r][0]=Supply_MatModel($i)
        $recipe[$r][1]=$need[$i]
        $r+=1
    Next
    If $sp>0 And Floor(Supply_SpendableSkillPoints()/$sp)<$count Then
        $count=Floor(Supply_SpendableSkillPoints()/$sp)
        AddOns_Out("[SUPPLY] Skill points allow "&$count&" "&$item)
        If $count<=0 Then Return 0
    EndIf
    If $npc="Alaris" And Not Supply_ToDeep() Then
        AddOns_Out("[SUPPLY] Could not get to The Deep to craft "&$item)
        Return 0
    EndIf
    If Not Supply_Talk($npc) Then
        AddOns_Out("[SUPPLY] Crafter unavailable for "&$item&": "&$npc)
        Return 0
    EndIf
    Local $made=0,$startStock=Supply_Stock($item),$fails=0
    While $made<$count
        Local $want=$count-$made
        If $want>$batch Then $want=$batch
        ; Materials from storage must leave a bag slot for what is crafted: a smaller batch when the bags are nearly full.
        While $want>1 And Supply_WithdrawSlots($need,$want)>AddOns_GetEmptyInventorySlotCount()-1
            $want=Floor($want*0.75)
        WEnd
        ; Bring this batch's materials from storage into the bags.
        Local $moved=False
        For $i=0 To $GC_I_SUPPLY_MATS-1
            If $need[$i]=0 Then ContinueLoop
            Local $short=$need[$i]*$want-Supply_BagCount(Supply_MatModel($i))
            If $short>0 And Supply_WithdrawMat(Supply_MatModel($i),$short)>0 Then $moved=True
        Next
        ; Craft only what the bags can cover.
        Local $k=$want
        If $sp>0 And Floor(Supply_SpendableSkillPoints()/$sp)<$k Then $k=Floor(Supply_SpendableSkillPoints()/$sp)
        For $i=0 To $GC_I_SUPPLY_MATS-1
            If $need[$i]=0 Then ContinueLoop
            Local $fit=Floor(Supply_BagCount(Supply_MatModel($i))/$need[$i])
            If $fit<$k Then $k=$fit
        Next
        If $k<=0 Then
            AddOns_Out("[SUPPLY] Out of "&(($sp>0 And Supply_SpendableSkillPoints()<$sp) ? "skill points" : "materials")&" for "&$item&" after "&$made&" craft(s)")
            ExitLoop
        EndIf
        If AddOns_GetEmptyInventorySlotCount()<1 Then
            AddOns_Out("[SUPPLY] No free bag slot for crafted "&$item&"; stopping after "&$made&" craft(s)")
            ExitLoop
        EndIf
        Local $goldBefore=Item_GetInventoryInfo("GoldCharacter")
        If Not Supply_KeepGold($fee*$k) Then
            AddOns_Out("[SUPPLY] Cannot carry the "&($fee*$k)&"g crafting fee for "&$k&" "&$item&"; stopping after "&$made&" craft(s)")
            ExitLoop
        EndIf
        ; Storage transfers can close the crafter window; reopen it before crafting.
        If $moved Or Item_GetInventoryInfo("GoldCharacter")<>$goldBefore Then
            If Not Supply_Talk($npc) Then ExitLoop
        EndIf
        Local $before=Supply_Stock($item)
        Supply_PaceTrade()
        If Not Merchant_CraftItem($model,$fee,$recipe,$k) Then
            AddOns_Out("[SUPPLY] Craft request for "&$k&" "&$item&" was refused; stopping after "&$made&" craft(s)")
            ExitLoop
        EndIf
        Local $wait=TimerInit()
        Do
            Sleep(10)
        Until Supply_Stock($item)>=$before+$k Or TimerDiff($wait)>3000
        Local $got=Supply_Stock($item)-$before
        If $got<=0 And $fails<2 Then
            ; Something was still moving in the bags, or the window had closed: once more with a smaller batch.
            $fails+=1
            AddOns_Out("[SUPPLY] "&$k&" "&$item&" did not come ("&AddOns_GetEmptyInventorySlotCount()&" bag slots free, "&Item_GetInventoryInfo("GoldCharacter")&"g carried); trying again")
            $batch=$k>1 ? Floor($k/2) : 1
            Sleep(2000)
            If Not Supply_Talk($npc) Then ExitLoop
            ContinueLoop
        EndIf
        If $got<=0 Then
            AddOns_Out("[SUPPLY] Craft of "&$item&" did not produce anything; stopping after "&$made&" craft(s)")
            ExitLoop
        EndIf
        $fails=0
        $made+=$got
    WEnd
    If $made>0 Then AddOns_Out("[SUPPLY] Crafted "&$made&" "&$item&" (stock "&$startStock&" -> "&Supply_Stock($item)&")")
    Return $made
EndFunc
; Get to The Deep for Alaris: buy a Passage Scroll to the Deep from Magi Ket in Embark Beach (unless one is carried)
; and use it. Already there when Alaris is in sight outside Embark Beach.
Func Supply_InDeep()
    If Map_GetMapID()=$GC_I_SUPPLY_EMBARK Then Return False
    If $g_i_SupplyDeepMap<>0 Then Return Map_GetMapID()=$g_i_SupplyDeepMap
    Return Supply_NPCByName("Alaris")<>0
EndFunc
Func Supply_ToDeep()
    If Supply_InDeep() Then Return True
    Local $scroll=$GC_I_MODELID_PASSAGE_SCROLL_TO_THE_DEEP
    If Map_GetMapID()<>$GC_I_SUPPLY_EMBARK Then
        AddOns_Out("[SUPPLY] Travelling to Embark Beach for a Passage Scroll to the Deep")
        If Not Map_TravelTo($GC_I_SUPPLY_EMBARK,$GC_I_DISTRICT_LANGUAGE_ENGLISH,$GC_I_DISTRICT_REGION_AMERICA,0,True) Then Return False
        Sleep(1000)
    EndIf
    If Supply_BagCount($scroll)=0 And AddOns_GetStorageItemCountbyModelID($scroll,False)>0 Then Supply_WithdrawMat($scroll,1)
    If Supply_BagCount($scroll)=0 Then
        If Not Supply_Talk("Magi Ket") Then Return False
        Local $quote=Supply_QuoteBuy($scroll)
        If $quote<=0 And Supply_Talk("Magi Ket") Then $quote=Supply_QuoteBuy($scroll)
        If $quote<=0 Then
            AddOns_Out("[SUPPLY] Magi Ket has no Passage Scroll to the Deep for sale")
            Return False
        EndIf
        If Not Supply_KeepGold($quote) Then
            AddOns_Out("[SUPPLY] Cannot carry "&$quote&"g for a Passage Scroll to the Deep")
            Return False
        EndIf
        Supply_PaceTrade()
        Supply_TraderBuy()
        If Not Supply_WaitArrival($scroll,1,3000) Then
            AddOns_Out("[SUPPLY] The Passage Scroll to the Deep did not arrive")
            Return False
        EndIf
        AddOns_Out("[SUPPLY] Bought a Passage Scroll to the Deep for "&$quote&"g")
    EndIf
    Local $items=Item_GetInventoryArray(),$id=0
    For $i=0 To UBound($items,$UBOUND_ROWS)-1
        If $items[$i][$GC_I_INVENTORY_MODELID]=$scroll Then
            $id=$items[$i][$GC_I_INVENTORY_ITEMID]
            ExitLoop
        EndIf
    Next
    If $id=0 Then Return False
    AddOns_Out("[SUPPLY] Using the Passage Scroll to the Deep")
    Local $from=Map_GetMapID()
    Map_InitMapIsLoaded()
    Item_UseItem($id)
    Map_WaitMapIsLoaded(30000)
    Map_WaitMapLoading(-1,-1,15000)
    Local $t=TimerInit()
    While Map_GetMapID()=$from And TimerDiff($t)<5000
        Sleep(250)
    WEnd
    If Map_GetMapID()=$from Then
        AddOns_Out("[SUPPLY] The scroll did not take the character to The Deep")
        Return False
    EndIf
    $g_i_SupplyDeepMap=Map_GetMapID()
    Sleep(1000)
    AddOns_Out("[SUPPLY] Arrived in The Deep (map "&$g_i_SupplyDeepMap&")")
    Return True
EndFunc
; Share live trader prices with Encounter Hub through Config\market.prices.ini. All bots
; write the same file, at most once a minute (judged by the file's last write time).
; Pass 0 for any price not observed; prices per 10 for materials, per ecto for Argus.
Func Supply_PublishPrices($bones, $fibres, $dust, $feathers, $iron, $ecto)
    Local $path=@ScriptDir&"\Config\market.prices.ini"
    If FileExists($path) Then
        Local $t=FileGetTime($path,0,1)
        If StringLen($t)=14 Then
            Local $stamp=StringLeft($t,4)&"/"&StringMid($t,5,2)&"/"&StringMid($t,7,2)&" "&StringMid($t,9,2)&":"&StringMid($t,11,2)&":"&StringMid($t,13,2)
            If _DateDiff("s",$stamp,_NowCalc())<60 Then Return False
        EndIf
    EndIf
    Local $keys[6]=["Bones","PlantFibres","Dust","Feathers","Iron","Ecto"]
    Local $vals[6]=[$bones,$fibres,$dust,$feathers,$iron,$ecto]
    Local $any=False
    For $i=0 To 5
        If $vals[$i]>0 And $vals[$i]<100000000 Then
            IniWrite($path,"Market",$keys[$i],$vals[$i])
            $any=True
        EndIf
    Next
    If Not $any Then Return False
    IniWrite($path,"Market","Updated",_NowCalc())
    IniWrite($path,"Market","Source",Supply_CharacterName())
    Return True
EndFunc
Func Supply_Produce($profile)
    Local $items=Supply_ProfileItems($profile)
    Local $itemsPerUnit=UBound($items)
    Local $perUnit[5]=[0,0,0,0,0]
    For $it=0 To $itemsPerUnit-1
        Local $model=0,$npc="",$need[5],$batch=1
        If Not Supply_Recipe($items[$it],$model,$npc,$need,$batch) Then
            AddOns_Out("[SUPPLY] Unknown supply profile item: "&$items[$it])
            Return False
        EndIf
        For $i=0 To 4
            $perUnit[$i]+=$need[$i]
        Next
    Next

    ; 1. Plan from live prices and total gold.
    If Not Supply_Talk("Shad") Then Return False
    Local $lotPrice[5]=[0,0,0,0,0],$owned[5]=[0,0,0,0,0],$outOfStock=False
    For $i=0 To 4
        If $perUnit[$i]=0 Then ContinueLoop
        $owned[$i]=Supply_MatOwned($i)
        $lotPrice[$i]=Supply_QuoteBuy(Supply_MatModel($i))
        If $lotPrice[$i]<=0 Then
            If Not Supply_Talk("Shad") Then Return False
            $lotPrice[$i]=Supply_QuoteBuy(Supply_MatModel($i))
        EndIf
        If $lotPrice[$i]<=0 Then
            ; Out of stock: plan only from materials already owned (price treated as unaffordable).
            AddOns_Out("[SUPPLY] Shad has no quote for "&Supply_MatName($i)&" (out of stock?); crafting only from materials already owned")
            $lotPrice[$i]=1000000000
            $outOfStock=True
        EndIf
    Next
    Supply_PublishPrices($lotPrice[0],$lotPrice[1],$lotPrice[2],$lotPrice[3],$lotPrice[4],0)
    Local $budget=Item_GetInventoryInfo("GoldCharacter")+Item_GetInventoryInfo("GoldStorage")
    Local $afford=0
    While $afford<$GC_I_SUPPLY_MAX_UNITS And Supply_PlanCost($afford+1,$perUnit,$owned,$lotPrice,$itemsPerUnit)<=$budget
        $afford+=1
    WEnd
    ; Target 80% of what is affordable, so prices rising during the purchase are absorbed.
    ; When a material is out of stock, just use everything the owned materials cover.
    Local $units=Floor($afford*$GC_F_SUPPLY_TARGET_SHARE)
    If $outOfStock Then $units=$afford
    ; Space: free bag slots (keeping one per crafted item type plus one spare) and free storage slots.
    Local $space=AddOns_GetEmptyInventorySlotCount()-($itemsPerUnit+1)+AddOns_GetEmptyStorageSlotCount()
    Local $byGold=$units
    While $units>0 And Supply_PlanSlots($units,$perUnit,$owned)>$space
        $units-=1
    WEnd
    Local $priceText=""
    For $i=0 To 4
        If $perUnit[$i]>0 Then $priceText&=Supply_MatName($i)&" "&$lotPrice[$i]&"g/10, "
    Next
    AddOns_Out("[SUPPLY] Prices: "&StringTrimRight($priceText,2)&"; gold "&$budget&"g affords "&$afford&" "&$profile&", targeting 80% = "&$byGold&($units<$byGold ? " (space limits it to "&$units&")" : ""))
    If $units<=0 Then
        AddOns_Out("[SUPPLY] Production skipped: nothing affordable within the 80% target and available space")
        Return False
    EndIf
    If AddOns_GetEmptyInventorySlotCount()<=$itemsPerUnit Then
        AddOns_Out("[SUPPLY] Production skipped: at least "&($itemsPerUnit+1)&" free bag slots are needed")
        Return False
    EndIf

    ; 2. Buy in rounds of one item at a time, rotating through the profile's items
    ;    (e.g. Celerity: dust+feathers, Grail: dust+iron, Armor: bones+iron), so the
    ;    finished sets stay even. Before every lot the remaining gold (carried + bank)
    ;    must still cover the 250g crafting fee for every item bought so far plus the
    ;    one in progress. If the trader runs out of a material, buying stops and only
    ;    the items whose materials are complete are crafted.
    Local $owned0[5],$alloc[5],$boughtLots[5],$start[5]
    For $i=0 To 4
        $owned0[$i]=Supply_MatOwned($i)
        $alloc[$i]=0
        $boughtLots[$i]=0
        $start[$i]=Supply_Count(Supply_MatModel($i))
    Next
    Local $done[$itemsPerUnit]
    For $it=0 To $itemsPerUnit-1
        $done[$it]=0
    Next
    Local $completed=0,$spent=0,$lots=0,$stopped=False
    AddOns_Out("[SUPPLY] Buying materials for "&$units&" "&$profile&", one item at a time")
    For $u=1 To $units
        For $it=0 To $itemsPerUnit-1
            Local $rModel=0,$rNpc="",$rNeed[5],$rBatch=1
            Supply_Recipe($items[$it],$rModel,$rNpc,$rNeed,$rBatch)
            For $i=0 To 4
                If $rNeed[$i]=0 Then ContinueLoop
                Local $required=$alloc[$i]+$rNeed[$i]-$owned0[$i]-$boughtLots[$i]*$GC_I_SUPPLY_TRADER_LOT
                Local $lotsNow=0
                If $required>0 Then $lotsNow=Ceiling($required/$GC_I_SUPPLY_TRADER_LOT)
                For $n=1 To $lotsNow
                    If AddOns_GetEmptyInventorySlotCount()<=$itemsPerUnit+1 Then
                        Local $beforeStash[5]
                        For $m=0 To 4
                            $beforeStash[$m]=Supply_Count(Supply_MatModel($m))
                        Next
                        If Not Supply_StashMats($perUnit) Or Not Supply_Talk("Shad") Then
                            AddOns_Out("[SUPPLY] Stopping purchases: bags and storage are full")
                            $stopped=True
                            ExitLoop
                        EndIf
                        ; Stashed materials leave the bags; re-base the arrival checks.
                        For $m=0 To 4
                            $start[$m]-=$beforeStash[$m]-Supply_Count(Supply_MatModel($m))
                        Next
                    EndIf
                    Local $paid=Supply_BuyLot($i,$GC_I_SUPPLY_CRAFT_FEE*($completed+1))
                    If $paid<=0 Then
                        $stopped=True
                        ExitLoop
                    EndIf
                    $boughtLots[$i]+=1
                    $spent+=$paid
                    $lots+=1
                    ; Every 10 lots, make sure purchases are actually arriving.
                    If Mod($lots,10)=0 Then
                        For $m=0 To 4
                            If $boughtLots[$m]=0 Then ContinueLoop
                            If Not Supply_WaitArrival(Supply_MatModel($m),$start[$m]+($boughtLots[$m]-6)*$GC_I_SUPPLY_TRADER_LOT,2000) Then
                                AddOns_Out("[SUPPLY] Stopping purchases: "&Supply_MatName($m)&" lots are not arriving")
                                $stopped=True
                                ExitLoop 2
                            EndIf
                        Next
                    EndIf
                Next
                If $stopped Then ExitLoop
            Next
            If $stopped Then ExitLoop
            ; This item's materials are complete.
            For $i=0 To 4
                $alloc[$i]+=$rNeed[$i]
            Next
            $done[$it]+=1
            $completed+=1
        Next
        If $stopped Then ExitLoop
        If Mod($u,25)=0 Then AddOns_Out("[SUPPLY] Materials bought for "&$u&"/"&$units&" "&$profile)
    Next
    For $m=0 To 4
        If $boughtLots[$m]>0 Then Supply_WaitArrival(Supply_MatModel($m),$start[$m]+$boughtLots[$m]*$GC_I_SUPPLY_TRADER_LOT,3000)
    Next
    Supply_KeepGold()
    AddOns_Out("[SUPPLY] Bought "&$lots&" lot(s) for "&$spent&"g; materials complete for "&$completed&" item(s)"&($stopped ? " (stopped early)" : ""))
    If $completed=0 Then
        AddOns_Out("[SUPPLY] No items were crafted; not enough materials for one item")
        Return False
    EndIf

    ; 3. One trip per crafter, crafting exactly the items whose materials were completed.
    Local $total=0
    For $it=0 To $itemsPerUnit-1
        $total+=Supply_CraftBulk($items[$it],$done[$it])
    Next
    If $total=0 Then
        AddOns_Out("[SUPPLY] No items were crafted; routine is reporting failure")
        Return False
    EndIf
    AddOns_Out("[SUPPLY] Production finished: "&$total&" item(s) crafted")
    Return True
EndFunc
; Put leftover crafting materials and crafted supplies into storage: materials into the
; material storage tab (regular tabs if that is full), crafted supplies into the regular tabs.
; The next supply run counts and withdraws materials from both.
Func Supply_CleanInventory()
    Local $models[9]=[$GC_I_MODELID_BONES,$GC_I_MODELID_PLANT_FIBRES,$GC_I_MODELID_DUST,$GC_I_MODELID_FEATHERS,$GC_I_MODELID_IRON, _
        $GC_I_SUPPLY_RES_SCROLL,$GC_I_MODELID_ESSENCE_OF_CELERITY,$GC_I_MODELID_GRAIL_OF_MIGHT,$GC_I_MODELID_ARMOR_OF_SALVATION]
    Local $names[9]=["bones","plant fibres","dust","feathers","iron","Res Scrolls","Essence of Celerity","Grail of Might","Armor of Salvation"]
    Local $stored="",$left=""
    For $i=0 To 8
        Local $before=Supply_Count($models[$i])
        If $before=0 Then ContinueLoop
        If $i<=4 Then Supply_DepositMatStorage($models[$i])
        If Supply_Count($models[$i])>0 Then AddOns_DepositItemsToStorage($models[$i],-1,-1,True,False)
        Local $t=TimerInit()
        While Supply_Count($models[$i])>0 And TimerDiff($t)<1500
            Sleep(50)
        WEnd
        Local $after=Supply_Count($models[$i])
        If $before>$after Then $stored&=($before-$after)&" "&$names[$i]&", "
        If $after>0 Then $left&=$after&" "&$names[$i]&", "
    Next
    If $stored<>"" Then AddOns_Out("[SUPPLY] Stored in storage: "&StringTrimRight($stored,2))
    If $left<>"" Then AddOns_Out("[SUPPLY] Could not store (storage full?): "&StringTrimRight($left,2))
EndFunc
Func Supply_Run($manual)
    If $g_b_SupplyBusy Then Return False
    $g_b_SupplyBusy=True
    Local $oldState=$g_i_BotState
    Local $l_b_SupplySuccess=True
    ; Skip normal pause cleanup; the next farm run (Quest18 or Fiber_Main) travels back to its outpost.
    $g_i_BotState=$GC_I_BOTSTATE_IDLE
    AddOns_Out("[SUPPLY] Travelling to Embark Beach (American district)")
    If Not Map_TravelTo($GC_I_SUPPLY_EMBARK,0,0,0,True) Then
        If $oldState=$GC_I_BOTSTATE_RUN Then $g_i_BotState=$GC_I_BOTSTATE_RUN
        $g_b_SupplyBusy=False
        Return False
    EndIf
    Sleep(1000)
    Local $profileSection="Character:"&Supply_CharacterName()
    Local $profile=IniRead(Supply_ConfigPath(),$profileSection,$manual ? "ManualProfile" : "AutomaticProfile","Res Scrolls")
    
    If $manual Then
        Local $min=Number(IniRead(Supply_ConfigPath(),"Supply","MinimumEctoSellPrice","0"))
        If $profile<>"Full Conset" Or Supply_ManualConsetOK() Then
            If Supply_SellEctos($min) Then
                If Not Supply_Produce($profile) Then $l_b_SupplySuccess=False
                ; Sales can be blocked when carried and bank gold are both full; buying
                ; materials frees room, so try the remaining ectos once more.
                If Supply_Count($GC_I_MODELID_GLOB_OF_ECTOPLASM)>0 Then Supply_SellEctos($min)
            Else
                $l_b_SupplySuccess=False
                AddOns_Out("[SUPPLY] Routine stopped: required merchant interaction failed")
            EndIf
        Else
            $l_b_SupplySuccess=False
            AddOns_Out("[SUPPLY] Routine stopped: Full Conset price check failed or required NPC was unavailable")
        EndIf
    Else
        Local $threshold=Supply_GoldThreshold()
        Local $total=Supply_TotalGold()
        If $total>=$threshold Then
            AddOns_Out("[SUPPLY] Gold "&$total&"g (bank + carried) reached the "&$threshold&"g trigger; running "&$profile)
            Supply_KeepGold()
            If Not Supply_Produce($profile) Then $l_b_SupplySuccess=False
        Else
            $l_b_SupplySuccess=False
            AddOns_Out("[SUPPLY] Automatic production skipped: gold "&$total&"g (bank + carried) is below threshold "&$threshold&"g")
        EndIf
    EndIf
    ; Leave the bags clean before farming resumes, whether or not production succeeded.
    Supply_CleanInventory()
    If $l_b_SupplySuccess Then
        AddOns_Out("[SUPPLY] Routine complete")
    Else
        AddOns_Out("[SUPPLY] Routine ended with errors; see messages above")
    EndIf
    If $oldState=$GC_I_BOTSTATE_RUN Then $g_i_BotState=$GC_I_BOTSTATE_RUN
    $g_b_SupplyBusy=False
    Return $l_b_SupplySuccess
EndFunc
Func Supply_CheckManualRequest()
    If $g_b_SupplyBusy Then Return False
    Local $request=Supply_RequestPath(),$running=Supply_RunningPath()
    If Not FileExists($request) Then Return False
    ; Atomic rename lets the Hub know the routine has started and prevents duplicate pickup.
    If Not FileMove($request,$running,1) Then Return False
    Supply_Run(True)
    FileDelete($running)
    Return True
EndFunc
Func Supply_CheckRequests()
    If $g_b_SupplyBusy Then Return
    If Supply_CheckManualRequest() Then Return
    If StringLower(IniRead(Supply_ConfigPath(),"Supply","AutomaticEnabled","false"))="true" _
    And Supply_TotalGold()>=Supply_GoldThreshold() Then Supply_Run(False)
EndFunc
; The global Buy Cons trigger compares bank + carried gold with the hub's gold threshold.
Func Supply_TotalGold()
    Return Item_GetInventoryInfo("GoldCharacter")+Item_GetInventoryInfo("GoldStorage")
EndFunc
Func Supply_GoldThreshold()
    Return Number(IniRead(Supply_ConfigPath(),"Supply","BankGoldThreshold","800000"))
EndFunc

; Argus's current offer for one carried ecto (0 when none is carried or he gives no quote).
Func Supply_EctoQuote()
    Local $items=Item_GetInventoryArray()
    For $i=0 To UBound($items,$UBOUND_ROWS)-1
        If $items[$i][$GC_I_INVENTORY_MODELID]<>$GC_I_MODELID_GLOB_OF_ECTOPLASM Then ContinueLoop
        Local $q=Supply_QuoteSell($items[$i][$GC_I_INVENTORY_ITEMID])
        If $q>0 Then $g_i_SupplyEctoQuote=$q
        Return $q
    Next
    Return 0
EndFunc

#Region ConsCrafter farm
#cs ==============================================================================================================================
	ConsCrafter farm for Encounter Re:Built (Encounter Hub's Farm column: ConsCrafter).

	Port of the standalone ConsCrafter (dasaright/ConsCrafter) without its window: the hub's Farm Options
	"ConsCrafter" tab writes the settings below to Config\supply.ini, and the hub's Launch / Pause / Resume /
	Stop buttons drive it like any other farm.

	One run = one crafting pass at Embark Beach: the checked consumables one at a time, top first, each until its
	profit per 250 stack (valued in armbraces and ectos) falls below the minimum, Shad runs out of a material, or
	its limit is reached. Materials are bought until the bags and storage are full, then crafted in one trip;
	ectos are sold to Argus (never below the break-even price) when gold runs short.
	With CheckHourly on, the bot then waits until 6 hours after the run started (at least 10 minutes after it
	ended) for the traders to restock and runs again; otherwise it goes idle after the run. With FarmWhileWaiting on
	it farms Ministerial until then, with the same character; the Ministerial run in progress is finished first.
	The next run's time is kept in Log\craftnext_<character>.ini for the hub, and for a bot relaunched by an inventory job.
	A pause (Pause, Force Pause, Trade Mode, Buy Cons) works like ConsCrafter's Stop: the current step finishes,
	what was bought is crafted, everything is stored, then the bot pauses.

	Config\supply.ini (written by Encounter Hub):
	    [ConsCrafter]
	    Items=Res Scrolls|Grail of Might        ; checked consumables in priority order
	    EctoPerArmbrace=26                      ; ectos one armbrace is worth
	    MinProfitEctos=20                       ; move on below this profit per 250 stack
	    SellEctos=true                          ; sell ectos to Argus when gold runs short
	    BankTarget=900000                       ; ...until the bank holds this much
	    Limit=0                                 ; most of each consumable per run (0 = no limit)
	    CheckHourly=true
	    FarmWhileWaiting=true                   ; farm Ministerial until the next run
	    [ConsCrafterArms]
	    Res Scrolls=3.5                         ; armbraces a 250 stack sells for
#ce ==============================================================================================================================

Global Const $GC_I_CRAFT_WORKING_GOLD = 20000 ; gold kept carried for trades
Global Const $GC_I_CRAFT_ECTO_STACK = 200 ; ectos carried for selling, withdrawn in one go
Global Const $GC_I_CRAFT_RECHECK_MS = 21600000, $GC_I_CRAFT_RECHECK_MIN_GAP_MS = 600000

Global $g_i_Craft_Limit = 0, $g_i_Craft_BankTarget = 900000
Global $g_f_Craft_EctoPerArm = 26, $g_f_Craft_ArmsPerStack = 5, $g_f_Craft_MinProfit = 20
Global $g_i_Craft_EctoPrice = 0, $g_a_Craft_LotPrice[9] = [0, 0, 0, 0, 0, 0, 0, 0, 0], $g_f_Craft_LoggedProfit = -99999 ; lot price = last price per purchase (10-unit lot, or 1 unit at Argus)
Global $g_i_Craft_Made = 0, $g_i_Craft_ItemMade = 0, $g_i_Craft_GoldSpent = 0, $g_i_Craft_EctosSold = 0, $g_i_Craft_GoldFromEctos = 0
Global $g_s_Craft_Current = ""
Global $g_h_Craft_NextRun = 0, $g_i_Craft_WaitMs = 0 ; 6-hour re-check: a run is due once TimerDiff($g_h_Craft_NextRun) >= $g_i_Craft_WaitMs

Global $g_b_Craft_Break = False ; farming Ministerial until the next run
Global $g_b_Craft_NoFarm = False ; Ministerial cannot go on (chest full): just wait for the next run

#Region Settings
Func Craft_Setting($a_s_Key, $a_v_Default)
	Return IniRead(Supply_ConfigPath(), "ConsCrafter", $a_s_Key, $a_v_Default)
EndFunc

Func Craft_SettingOn($a_s_Key, $a_b_Default)
	Return StringLower(Craft_Setting($a_s_Key, $a_b_Default ? "true" : "false")) = "true"
EndFunc
#EndRegion Settings

#Region Farm entry points
; Called by Encounter Hub when starting, restarting, or resuming this farm.
Func Craft_Setup()
	Inv_SetFarmStatus()
	If Not Craft_AtEmbarkUS() Then
		AddOns_Out("[CRAFT] Travelling to Embark Beach (American English district)")
		If Not Craft_ToEmbark() Then Return SetError(1, 0, False)
	EndIf
	AddOns_Out("[CRAFT] Ready at Embark Beach")
	Return True
EndFunc

; ConsCrafter works from Embark Beach in the American English district (lowest ping from the US); a character that logs in
; at Embark Beach in another district (Europe English, say) travels over.
Func Craft_AtEmbarkUS()
	Return Map_GetMapID() = $GC_I_SUPPLY_EMBARK And Map_GetCharacterInfo("Region") = $GC_I_DISTRICT_REGION_AMERICA _
		And Map_GetCharacterInfo("Language") = $GC_I_DISTRICT_LANGUAGE_ENGLISH
EndFunc

Func Craft_ToEmbark()
	If Craft_AtEmbarkUS() Then Return True
	Local $l_b_There = Map_TravelTo($GC_I_SUPPLY_EMBARK, $GC_I_DISTRICT_LANGUAGE_ENGLISH, $GC_I_DISTRICT_REGION_AMERICA, 0, True)
	For $i = 1 To $GC_I_MAPRETRY_ATTEMPTS
		If $l_b_There Or Not MapRetry_Enabled() Then ExitLoop
		If Not MapRetry_Wait("travel to Embark Beach", $i) Then ExitLoop
		$l_b_There = Map_TravelTo($GC_I_SUPPLY_EMBARK, $GC_I_DISTRICT_LANGUAGE_ENGLISH, $GC_I_DISTRICT_REGION_AMERICA, 0, True)
	Next
	If Not $l_b_There And $g_b_ForcePauseRequested And AddOns_GWRunning() Then Return False
	If Not $l_b_There Then Return FailHeartbeat("Travel to Embark Beach timed out")
	Sleep(1000)
	Return IsAlive("Travel to Embark Beach")
EndFunc

; A pause of any kind ends crafting the way ConsCrafter's Stop button does.
Func Craft_Stopping()
	$g_b_SupplyStop = $g_b_PauseRequested Or $g_b_ForcePauseRequested Or Supply_ManualRequestPending()
	Return $g_b_SupplyStop
EndFunc

Func Craft_NextPath()
	Return @ScriptDir & "\Log\craftnext_" & Supply_CharacterFileKey() & ".ini"
EndFunc

; Main loop, before every run: changes between crafting and Ministerial. False = the game connection was lost.
Func Craft_Shift()
	Local $l_b_Break = Farm_Chosen() = "ConsCrafter" And $g_h_Craft_NextRun <> 0 And Not $g_b_Craft_NoFarm _
		And Craft_SettingOn("CheckHourly", True) And Craft_SettingOn("FarmWhileWaiting", True)
	If $l_b_Break Then $l_b_Break = TimerDiff($g_h_Craft_NextRun) < $g_i_Craft_WaitMs
	If $l_b_Break = $g_b_Craft_Break Then Return True
	$g_b_Craft_Break = $l_b_Break
	If $l_b_Break Then
		AddOns_Out("[CRAFT] Farming Ministerial until " & Craft_ClockIn($g_i_Craft_WaitMs - TimerDiff($g_h_Craft_NextRun)))
		Return HeartbeatStep("SetupEncounter", "SetupEncounter")
	EndIf
	If Farm_Chosen() <> "ConsCrafter" Or $g_b_Craft_NoFarm Then Return True
	AddOns_Out("[CRAFT] Ministerial stops for the next crafting run; emptying the bags")
	Inventory(True)
	Return IsAlive("Emptying the bags before crafting")
EndFunc

; A bot relaunched by an inventory job keeps its crafting time, unless the job brought it something to craft with.
Func Craft_RestoreWait()
	If Farm_Chosen() <> "ConsCrafter" Then Return
	Local $l_i_Left = _DateDiff("s", _NowCalc(), IniRead(Craft_NextPath(), "Craft", "Next", ""))
	If @error Or $l_i_Left <= 0 Or $g_s_InvJobID = "" Or $g_s_InvJobKind = "collect" Or Not Craft_SettingOn("CheckHourly", True) Then
		FileDelete(Craft_NextPath())
		Return
	EndIf
	$g_i_Craft_WaitMs = $l_i_Left * 1000
	$g_h_Craft_NextRun = TimerInit()
	$g_b_Craft_Break = Craft_SettingOn("FarmWhileWaiting", True)
	AddOns_Out("[CRAFT] " & ($g_b_Craft_Break ? "Farming Ministerial until " : "Check every 6 hours: next run at ") & Craft_ClockIn($g_i_Craft_WaitMs))
EndFunc

; One main-loop pass: wait out the 6-hour restock window, or run once.
Func Craft_Main()
	AddOns_PurgeHook()
	If $g_h_Craft_NextRun <> 0 Then
		If Not Craft_SettingOn("CheckHourly", True) Then
			$g_h_Craft_NextRun = 0
		ElseIf TimerDiff($g_h_Craft_NextRun) < $g_i_Craft_WaitMs Then
			; Short naps so Pause, Trade Mode and Buy Cons are picked up within a second.
			Local $l_h_Nap = TimerInit()
			While TimerDiff($l_h_Nap) < 15000 And TimerDiff($g_h_Craft_NextRun) < $g_i_Craft_WaitMs
				If Craft_Stopping() Then Return True
				Sleep(500)
			WEnd
			If TimerDiff($g_h_Craft_NextRun) < $g_i_Craft_WaitMs Then Return True
			AddOns_Out("[CRAFT] 6-hour check: running again to see if the traders restocked")
		EndIf
	EndIf
	$g_h_Craft_NextRun = 0
	$g_b_Craft_NoFarm = False
	FileDelete(Craft_NextPath())

	AddOns_Out("[CRAFT] Starting run #" & ($g_i_Count_Runs + 1))
	Local $l_h_Start = TimerInit()
	$g_h_Runtime = $l_h_Start
	Local $l_s_Result = Craft_Run()
	$g_i_Count_Runs += 1
	If @error Then $g_i_Count_Fails += 1
	If $l_s_Result = "stop requested" Or $g_b_InvRunAborted Then Return True ; the main loop pauses next

	If Craft_SettingOn("CheckHourly", True) Then
		Local $l_i_Wait = $GC_I_CRAFT_RECHECK_MS - TimerDiff($l_h_Start)
		If $l_i_Wait < $GC_I_CRAFT_RECHECK_MIN_GAP_MS Then $l_i_Wait = $GC_I_CRAFT_RECHECK_MIN_GAP_MS
		$g_i_Craft_WaitMs = $l_i_Wait
		$g_h_Craft_NextRun = TimerInit()
		IniWrite(Craft_NextPath(), "Craft", "Next", _DateAdd("s", Int($l_i_Wait / 1000), _NowCalc()))
		AddOns_Out("[CRAFT] Check every 6 hours: next run at " & Craft_ClockIn($l_i_Wait) & " (waiting for trader restock)")
	Else
		AddOns_Out("[CRAFT] Run finished and Check every 6 hours is off; the bot is now paused")
		$g_b_PauseRequested = True
	EndIf
	Return True
EndFunc

; Wall-clock time $ms from now, as HH:MM.
Func Craft_ClockIn($a_i_Ms)
	Local $l_i_Mins = @HOUR * 60 + @MIN + Ceiling($a_i_Ms / 60000)
	Return StringFormat("%02d:%02d", Mod(Floor($l_i_Mins / 60), 24), Mod($l_i_Mins, 60))
EndFunc
#EndRegion Farm entry points

#Region Run
Func Craft_TotalGold()
	Return Item_GetInventoryInfo("GoldCharacter") + Item_GetInventoryInfo("GoldStorage")
EndFunc

Func Craft_Gold($a_i_Gold)
	Return StringRegExpReplace(String(Int($a_i_Gold)), "(\d)(?=(\d{3})+$)", "$1,") & "g"
EndFunc

Func Craft_Num($a_f)
	Return StringFormat("%.1f", $a_f)
EndFunc

; Returns the reason the run ended; @error = 1 when it could not start or work at all.
Func Craft_Run()
	Local $l_b_SellEctos = Craft_SettingOn("SellEctos", True)
	$g_f_Craft_EctoPerArm = Number(Craft_Setting("EctoPerArmbrace", "26"))
	$g_f_Craft_MinProfit = Number(Craft_Setting("MinProfitEctos", "20"))
	$g_i_Craft_Limit = Int(Craft_Setting("Limit", "0"))
	$g_i_Craft_BankTarget = Int(Craft_Setting("BankTarget", "900000"))
	If $g_i_Craft_BankTarget > 1000000 Then $g_i_Craft_BankTarget = 1000000
	If $g_f_Craft_EctoPerArm <= 0 Then
		AddOns_Out("[CRAFT] Set the ectos per armbrace in Farm Options > ConsCrafter first")
		Return SetError(1, 0, "no ecto value")
	EndIf

	; The checked consumables, top first, that can reach the minimum profit at all.
	Local $l_as_Listed = StringSplit(Craft_Setting("Items", "Res Scrolls"), "|", 2)
	Local $l_as_Items[6], $l_af_Arms[6], $l_i_N = 0
	For $l_s_Item In $l_as_Listed
		$l_s_Item = StringStripWS($l_s_Item, 3)
		If $l_s_Item = "" Or $l_i_N >= 6 Then ContinueLoop
		Local $l_f_Arms = Number(IniRead(Supply_ConfigPath(), "ConsCrafterArms", $l_s_Item, "0"))
		Local $l_i_M = 0, $l_s_Npc = "", $l_ai_Need[5], $l_i_Batch = 1
		If Not Supply_Recipe($l_s_Item, $l_i_M, $l_s_Npc, $l_ai_Need, $l_i_Batch) Then
			AddOns_Out("[CRAFT] Skipping unknown consumable " & $l_s_Item)
		ElseIf $l_f_Arms <= 0 Then
			AddOns_Out("[CRAFT] Skipping " & $l_s_Item & ": set how many armbraces a 250 stack sells for")
		ElseIf $g_f_Craft_EctoPerArm * $l_f_Arms <= $g_f_Craft_MinProfit Then
			AddOns_Out("[CRAFT] Skipping " & $l_s_Item & ": a stack sells for " & Craft_Num($g_f_Craft_EctoPerArm * $l_f_Arms) & " ectos, which can never beat the minimum profit of " & Craft_Num($g_f_Craft_MinProfit))
		Else
			$l_as_Items[$l_i_N] = $l_s_Item
			$l_af_Arms[$l_i_N] = $l_f_Arms
			$l_i_N += 1
		EndIf
	Next
	If $l_i_N = 0 Then
		AddOns_Out("[CRAFT] Nothing to craft: check at least one consumable and set its armbraces per stack in Farm Options > ConsCrafter")
		Return SetError(1, 0, "nothing to craft")
	EndIf

	$g_i_Craft_Made = 0
	$g_i_Craft_GoldSpent = 0
	$g_i_Craft_EctosSold = 0
	$g_i_Craft_GoldFromEctos = 0
	$g_i_Craft_EctoPrice = 0
	$g_s_Craft_Current = ""
	Local $l_s_Plan = ""
	For $i = 0 To $l_i_N - 1
		$l_s_Plan &= ($i ? ", then " : "") & $l_as_Items[$i] & " (" & $l_af_Arms[$i] & "a)"
	Next
	AddOns_Out("[CRAFT] Crafting " & $l_s_Plan & ($g_i_Craft_Limit > 0 ? ", up to " & $g_i_Craft_Limit & " each" : "") & "; armbrace = " & Craft_Num($g_f_Craft_EctoPerArm) & _
		" ectos; each moves on below " & Craft_Num($g_f_Craft_MinProfit) & " ectos profit per stack" & _
		($l_b_SellEctos ? "; when gold runs out, selling ectos until the bank has " & Craft_Gold($g_i_Craft_BankTarget) : "; ectos will not be sold"))

	Local $l_s_Reason = "", $l_b_Ready = True
	If Not Craft_ToEmbark() Then $l_s_Reason = "could not travel to Embark Beach"
	If $l_s_Reason = "" And Not Craft_PriceEcto($l_b_SellEctos) Then $l_s_Reason = "could not get an ecto price from Argus (are there ectos in the bags or storage?)"
	If $l_s_Reason <> "" Then $l_b_Ready = False

	Local $l_s_Done = "", $l_ai_FromStock[6] = [0, 0, 0, 0, 0, 0]
	If $l_b_Ready Then Craft_UseOwned($l_as_Items, $l_i_N, $l_ai_FromStock)
	If $l_b_Ready Then
		For $i = 0 To $l_i_N - 1
			If Craft_Stopping() Then
				$l_s_Reason = "stop requested"
				ExitLoop
			EndIf
			$g_s_Craft_Current = $l_as_Items[$i]
			$g_f_Craft_ArmsPerStack = $l_af_Arms[$i]
			$g_i_Craft_ItemMade = $l_ai_FromStock[$i]
			$g_f_Craft_LoggedProfit = -99999
			For $m = 0 To $GC_I_SUPPLY_MATS - 1
				$g_a_Craft_LotPrice[$m] = 0
			Next
			AddOns_Out("[CRAFT] == " & $l_as_Items[$i] & " (" & ($i + 1) & " of " & $l_i_N & "), a stack sells for " & $l_af_Arms[$i] & "a = " & Craft_Num($g_f_Craft_EctoPerArm * $l_af_Arms[$i]) & " ectos")
			$l_s_Reason = ""
			While $l_s_Reason = ""
				If Not $g_b_Heartbeat Then
					$l_s_Reason = "lost the game connection"
					ExitLoop
				EndIf
				$l_s_Reason = Craft_Cycle($l_as_Items[$i], $l_b_SellEctos)
				SupplyStats_Update()
			WEnd
			Craft_StoreLeftovers($l_as_Items[$i])
			AddOns_Out("[CRAFT] " & $l_as_Items[$i] & " done: " & $l_s_Reason & ". Crafted " & $g_i_Craft_ItemMade & ".")
			$l_s_Done &= ($l_s_Done = "" ? "" : ", ") & $g_i_Craft_ItemMade & " " & $l_as_Items[$i]
			If Craft_IsFatal($l_s_Reason) Then ExitLoop
			If $i < $l_i_N - 1 Then AddOns_Out("[CRAFT] Moving on to " & $l_as_Items[$i + 1])
		Next
	EndIf
	Craft_StoreEctos()
	$g_s_Craft_Current = ""
	$g_b_SupplyStop = False
	Local $l_s_Why = ($l_b_Ready And Not Craft_IsFatal($l_s_Reason)) ? ($l_i_N > 1 ? "all checked consumables are done" : $l_s_Reason) : $l_s_Reason
	AddOns_Out("[CRAFT] Finished: " & $l_s_Why & ". Crafted " & ($l_s_Done = "" ? "nothing" : $l_s_Done) & ", spent " & Craft_Gold($g_i_Craft_GoldSpent) & " on materials" & _
		($g_i_Craft_EctosSold > 0 ? ", sold " & $g_i_Craft_EctosSold & " ecto(s) for " & Craft_Gold($g_i_Craft_GoldFromEctos) : "") & ".")
	If $l_s_Reason = "stop requested" Then Return "stop requested"
	If Not $l_b_Ready Then Return SetError(1, 0, $l_s_Why)
	Return $l_s_Why
EndFunc

; What the bags and storage already hold is crafted before anything is bought, top item first. Otherwise full bags would
; stop the first item that needs a purchase, and nothing would ever get used up.
Func Craft_UseOwned(ByRef $a_as_Items, $a_i_N, ByRef $a_ai_Made)
	For $i = 0 To $a_i_N - 1
		If Craft_Stopping() Then Return
		Local $l_i_Model = 0, $l_s_Npc = "", $l_ai_Need[5], $l_i_Batch = 1
		If Not Supply_Recipe($a_as_Items[$i], $l_i_Model, $l_s_Npc, $l_ai_Need, $l_i_Batch) Then ContinueLoop
		Local $l_i_Units = Craft_UnitsOwned($l_ai_Need)
		If $g_i_Craft_Limit > 0 And $l_i_Units > $g_i_Craft_Limit Then $l_i_Units = $g_i_Craft_Limit
		Local $l_i_Points = Supply_SpendableSkillPoints()
		If $l_i_Points <= 0 Then Return
		If $l_i_Units > $l_i_Points Then $l_i_Units = $l_i_Points
		If $l_i_Units < 5 Then ContinueLoop ; not worth the walk; the item's own turn uses it
		$g_s_Craft_Current = $a_as_Items[$i]
		AddOns_Out("[CRAFT] The stored materials make " & $l_i_Units & " " & $a_as_Items[$i] & "; crafting those before buying")
		Local $l_i_Made = Supply_CraftBulk($a_as_Items[$i], $l_i_Units)
		$a_ai_Made[$i] = $l_i_Made
		$g_i_Craft_Made += $l_i_Made
		If $l_i_Made > 0 Then Craft_AddTotal($a_as_Items[$i], $l_i_Made)
		Craft_StoreLeftovers($a_as_Items[$i])
		SupplyStats_Update()
		If Not Craft_AtEmbarkUS() And Not Craft_ToEmbark() Then Return
	Next
EndFunc

; Reasons that end the whole run rather than moving on to the next consumable.
Func Craft_IsFatal($a_s_Reason)
	Return $a_s_Reason = "stop requested" Or StringInStr($a_s_Reason, "no skill points") > 0 Or $a_s_Reason = "lost the game connection" Or StringInStr($a_s_Reason, "could not reach") > 0 Or _
		StringInStr($a_s_Reason, "could not get back") > 0 Or StringInStr($a_s_Reason, "cannot carry") > 0 Or StringInStr($a_s_Reason, "ecto selling is off") > 0
EndFunc

; Free bag space: materials go to their material-storage slot first, then full stacks go to the regular storage
; tabs. Returns True when at least one bag slot was freed.
Func Craft_Stash(ByRef $a_ai_Need)
	Local $l_i_Before = AddOns_GetEmptyInventorySlotCount()
	For $i = 0 To $GC_I_SUPPLY_MATS - 1
		If $a_ai_Need[$i] = 0 Then ContinueLoop
		Supply_DepositMatStorage(Supply_MatModel($i))
		AddOns_DepositItemsToStorage(Supply_MatModel($i), -1, 1, True, False)
	Next
	Sleep(200)
	Return AddOns_GetEmptyInventorySlotCount() > $l_i_Before
EndFunc

; Items the owned materials (bags + storage) can make.
Func Craft_UnitsOwned(ByRef $a_ai_Need)
	Local $l_i_Units = -1
	For $i = 0 To $GC_I_SUPPLY_MATS - 1
		If $a_ai_Need[$i] = 0 Then ContinueLoop
		Local $l_i_U = Floor(Supply_MatOwned($i) / $a_ai_Need[$i])
		If $l_i_Units < 0 Or $l_i_U < $l_i_Units Then $l_i_Units = $l_i_U
	Next
	Return $l_i_Units < 0 ? 0 : $l_i_Units
EndFunc

; One cycle: buy materials until the bags and storage are full (or a trader runs out, the gold runs out, the limit is
; reached), then make a single trip to the crafter and craft everything. Returns "" to continue, or why to stop.
; Shad sells the common materials in lots of 10, Argus the rare ones (Jadeite Shards, Monstrous Eyes) one at a time.
; Jadeite Summoning Stones are crafted by Alaris in The Deep; the cycle comes back to Embark Beach afterwards.
Func Craft_Cycle($a_s_Item, $a_b_SellEctos)
	Local $l_i_Model = 0, $l_s_Npc = "", $need[5], $l_i_Batch = 1
	If Not Supply_Recipe($a_s_Item, $l_i_Model, $l_s_Npc, $need, $l_i_Batch) Then Return "unknown consumable " & $a_s_Item
	If Craft_Stopping() Then Return "stop requested"
	If $g_i_Craft_Limit > 0 And $g_i_Craft_ItemMade >= $g_i_Craft_Limit Then Return "reached the limit of " & $g_i_Craft_Limit
	If Not Craft_AtEmbarkUS() And Not Craft_ToEmbark() Then Return "could not reach Embark Beach"
	Local $l_i_Fee = Supply_RecipeFee($a_s_Item), $l_i_SkillPts = Supply_RecipeSkillPoints($a_s_Item)

	; Buy in chunks of about one 250-stack of the largest material (10 Res Scrolls, 5 of the others), so the
	; materials stay balanced and the trader quote stays cached within a chunk.
	Local $l_i_MaxNeed = 0
	For $i = 0 To $GC_I_SUPPLY_MATS - 1
		If $need[$i] > $l_i_MaxNeed Then $l_i_MaxNeed = $need[$i]
	Next
	Local $l_i_Chunk = Floor($GC_I_SUPPLY_STACK / $l_i_MaxNeed)
	If $l_i_Chunk < 1 Then $l_i_Chunk = 1
	Local $l_i_MaxUnits = ($g_i_Craft_Limit > 0) ? $g_i_Craft_Limit - $g_i_Craft_ItemMade : 1000000
	; Items that cost skill points: never buy for more than the character can craft.
	If $l_i_SkillPts > 0 Then
		Local $l_i_BySp = Floor(Supply_SpendableSkillPoints() / $l_i_SkillPts)
		If $l_i_BySp <= 0 Then Return "no skill points left (" & World_GetWorldInfo("CurrentSkillPoints") & ", keeping " & Int(Craft_Setting("SkillPointReserve", "0")) & ")"
		If $l_i_BySp < $l_i_MaxUnits Then $l_i_MaxUnits = $l_i_BySp
	EndIf

	Local $l_ai_Owned[$GC_I_SUPPLY_MATS], $l_ai_Bought[$GC_I_SUPPLY_MATS]
	For $i = 0 To $GC_I_SUPPLY_MATS - 1
		$l_ai_Owned[$i] = ($need[$i] = 0) ? 0 : Supply_MatOwned($i)
		$l_ai_Bought[$i] = 0
	Next
	Local $l_i_Units = Craft_UnitsOwned($need)
	If $l_i_Units > $l_i_MaxUnits Then $l_i_Units = $l_i_MaxUnits
	Local $l_s_Stop = "", $l_b_Full = False, $l_i_Lots = 0, $l_b_Priced = False, $l_s_At = ""

	; 1. Buy until full.
	While $l_i_Units < $l_i_MaxUnits And $l_s_Stop = "" And Not $l_b_Full
		Local $l_i_Target = $l_i_Units + $l_i_Chunk
		If $l_i_Target > $l_i_MaxUnits Then $l_i_Target = $l_i_MaxUnits
		For $i = 0 To $GC_I_SUPPLY_MATS - 1
			If $need[$i] = 0 Then ContinueLoop
			Local $l_s_Trader = Supply_MatTrader($i), $l_i_Lot = Supply_MatLot($i)
			Local $l_i_Missing = $need[$i] * $l_i_Target - $l_ai_Owned[$i] - $l_ai_Bought[$i] * $l_i_Lot
			Local $l_i_LotsNow = ($l_i_Missing > 0) ? Ceiling($l_i_Missing / $l_i_Lot) : 0
			For $j = 1 To $l_i_LotsNow
				If Craft_Stopping() Then
					$l_s_Stop = "stop requested"
					ExitLoop 2
				EndIf
				If Not $l_b_Priced Then
					; Price every material first so the profit is known before spending anything.
					For $m = 0 To $GC_I_SUPPLY_MATS - 1
						If $need[$m] = 0 Then ContinueLoop
						If Not Craft_AtTrader(Supply_MatTrader($m), $l_s_At) Then
							$l_s_Stop = "could not reach " & Supply_MatTrader($m)
							ExitLoop 3
						EndIf
						Local $l_i_Q = Supply_QuoteBuy(Supply_MatModel($m))
						If $l_i_Q > 0 Then $g_a_Craft_LotPrice[$m] = $l_i_Q
					Next
					$l_b_Priced = True
					$l_s_Stop = Craft_ProfitGate($need)
					If $l_s_Stop <> "" Then ExitLoop 2
				EndIf
				; Keep two bag slots free: move materials to storage, or stop buying when it is full.
				If AddOns_GetEmptyInventorySlotCount() <= 2 Then
					If Not Craft_Stash($need) Then
						AddOns_Out("[CRAFT] Bags and storage are full; going to craft")
						$l_b_Full = True
						ExitLoop 2
					EndIf
					$l_s_At = ""
				EndIf
				; Traders give no quote to a character who can't pay, so make sure there is gold first: enough in total
				; for the fees owed plus a working float, and the float carried.
				If Craft_TotalGold() < $l_i_Fee * $l_i_Target + $GC_I_CRAFT_WORKING_GOLD Then
					If Not $a_b_SellEctos Then
						$l_s_Stop = "out of gold (ecto selling is off)"
						ExitLoop 2
					EndIf
					$l_s_At = ""
					If Not Craft_RefreshGold($g_i_Craft_BankTarget + $GC_I_CRAFT_WORKING_GOLD, $need) Or Craft_TotalGold() < $l_i_Fee * $l_i_Target + $GC_I_CRAFT_WORKING_GOLD Then
						$l_s_Stop = Craft_ProfitGate($need)
						If $l_s_Stop = "" Then $l_s_Stop = "out of gold and no more ectos could be sold"
						ExitLoop 2
					EndIf
				EndIf
				If Not Craft_AtTrader($l_s_Trader, $l_s_At) Then
					$l_s_Stop = "could not get back to " & $l_s_Trader
					ExitLoop 2
				EndIf
				If Item_GetInventoryInfo("GoldCharacter") < $GC_I_CRAFT_WORKING_GOLD / 2 Then Supply_KeepGold($GC_I_CRAFT_WORKING_GOLD)
				Local $l_i_Quote = Supply_QuoteBuy(Supply_MatModel($i))
				If $l_i_Quote <= 0 Then
					$l_s_At = ""
					If Craft_AtTrader($l_s_Trader, $l_s_At) Then $l_i_Quote = Supply_QuoteBuy(Supply_MatModel($i))
				EndIf
				If $l_i_Quote <= 0 Then
					$l_s_Stop = $l_s_Trader & " has no " & Supply_MatName($i) & " for sale (out of stock)"
					ExitLoop 2
				EndIf
				$g_a_Craft_LotPrice[$i] = $l_i_Quote
				$l_s_Stop = Craft_ProfitGate($need)
				If $l_s_Stop <> "" Then ExitLoop 2
				; Gold for this purchase plus the crafting fees of everything bought so far.
				Local $l_i_FeeReserve = $l_i_Fee * $l_i_Target
				If Craft_TotalGold() - $l_i_Quote < $l_i_FeeReserve Then
					If Not $a_b_SellEctos Then
						$l_s_Stop = "out of gold (ecto selling is off)"
						ExitLoop 2
					EndIf
					; Sell enough for about five more chunks so Argus isn't visited for every purchase...
					Local $l_i_Goal = $l_i_FeeReserve + Craft_StackCost($need) / $GC_I_SUPPLY_STACK * $l_i_Chunk * 2 * 5
					; ...and at least enough to put the bank target in the bank (about 20k stays carried).
					If $g_i_Craft_BankTarget + 20000 > $l_i_Goal Then $l_i_Goal = $g_i_Craft_BankTarget + 20000
					$l_s_At = ""
					If Not Craft_RefreshGold($l_i_Goal, $need) Then
						$l_s_Stop = Craft_ProfitGate($need)
						If $l_s_Stop = "" Then $l_s_Stop = "out of gold and no more ectos could be sold"
						ExitLoop 2
					EndIf
					If Not Craft_AtTrader($l_s_Trader, $l_s_At) Then
						$l_s_Stop = "could not get back to " & $l_s_Trader
						ExitLoop 2
					EndIf
					$l_i_Quote = Supply_QuoteBuy(Supply_MatModel($i))
					If $l_i_Quote <= 0 Or Craft_TotalGold() - $l_i_Quote < $l_i_FeeReserve Then
						$l_s_Stop = Craft_ProfitGate($need)
						If $l_s_Stop = "" Then $l_s_Stop = "out of gold"
						ExitLoop 2
					EndIf
				EndIf
				If Not Supply_KeepGold($l_i_Quote) Then
					$l_s_Stop = "cannot carry " & Craft_Gold($l_i_Quote) & " for the next purchase"
					ExitLoop 2
				EndIf
				Supply_PaceTrade()
				Supply_TraderBuy()
				$l_ai_Bought[$i] += 1
				$l_i_Lots += 1
				$g_i_Craft_GoldSpent += $l_i_Quote
			Next
		Next
		If $l_s_Stop = "" And Not $l_b_Full Then $l_i_Units = $l_i_Target
	WEnd
	; Wait for the last purchases to land, then count what is really owned.
	If $l_i_Lots > 0 Then
		Sleep(1500)
		Local $l_h_T = TimerInit(), $l_b_Arrived
		Do
			Sleep(250)
			$l_b_Arrived = True
			For $i = 0 To $GC_I_SUPPLY_MATS - 1
				If $need[$i] > 0 And Supply_MatOwned($i) < $l_ai_Owned[$i] + $l_ai_Bought[$i] * Supply_MatLot($i) Then $l_b_Arrived = False
			Next
		Until $l_b_Arrived Or TimerDiff($l_h_T) > 5000
		If Not $l_b_Arrived Then AddOns_Out("[CRAFT] Some purchases have not arrived yet; crafting what is there")
		AddOns_Out("[CRAFT] Bought " & $l_i_Lots & " lot(s) of materials")
	EndIf

	; 2. One trip to the crafter: craft everything the materials cover.
	Local $l_i_K = Craft_UnitsOwned($need)
	If $l_i_K > $l_i_MaxUnits Then $l_i_K = $l_i_MaxUnits
	If $l_i_K > 0 Then
		Local $l_i_Made = Supply_CraftBulk($a_s_Item, $l_i_K)
		$g_i_Craft_Made += $l_i_Made
		$g_i_Craft_ItemMade += $l_i_Made
		If $l_i_Made > 0 Then Craft_AddTotal($a_s_Item, $l_i_Made, Craft_StackCost($need) / $GC_I_SUPPLY_STACK)
		If $l_i_Made = 0 And $l_s_Stop = "" Then $l_s_Stop = "crafting failed (see above)"
		If $l_i_Made > 0 And StringLeft($l_s_Stop, 6) = "profit" And Craft_UnitsOwned($need) > 0 Then $l_s_Stop = "" ; more in storage: next cycle crafts it
	ElseIf $l_s_Stop = "" Then
		$l_s_Stop = $l_b_Full ? "bags and storage are full" : "not enough materials for one " & $a_s_Item
	EndIf

	; 3. Crafted items go to storage (The Deep has a Xunlai chest too), then back to Embark Beach.
	If Supply_Count($l_i_Model) > 0 Then
		AddOns_DepositItemsToStorage($l_i_Model, -1, -1, True, False)
		Supply_WaitGone($l_i_Model, 0, 2000)
	EndIf
	If Not Craft_AtEmbarkUS() Then
		Craft_StoreLeftovers($a_s_Item)
		AddOns_Out("[CRAFT] Travelling back to Embark Beach")
		If Not Craft_ToEmbark() And $l_s_Stop = "" Then $l_s_Stop = "could not get back to Embark Beach"
	EndIf
	Return $l_s_Stop
EndFunc

; Talk to $a_s_Trader unless its window is already open ($a_s_At names the trader last talked to; "" = none).
Func Craft_AtTrader($a_s_Trader, ByRef $a_s_At)
	If $a_s_At = $a_s_Trader Then Return True
	If Not Supply_Talk($a_s_Trader) Then
		$a_s_At = ""
		Return False
	EndIf
	$a_s_At = $a_s_Trader
	Return True
EndFunc

; Sell ectos to Argus until bank + carried gold reaches $target. Ectos come from the bags, then from storage.
; Returns True when gold went up.
Func Craft_RefreshGold($a_i_Target, ByRef $a_ai_Need)
	; Never sell an ecto below the price that still leaves the minimum profit.
	Local $l_i_MinEcto = Craft_BreakEvenEcto($a_ai_Need)
	Local $l_i_Ecto = $GC_I_MODELID_GLOB_OF_ECTOPLASM
	Local $l_i_Before = Craft_TotalGold()
	AddOns_Out("[CRAFT] Gold " & Craft_Gold($l_i_Before) & " is short of " & Craft_Gold($a_i_Target) & "; selling ectos at " & Craft_Gold($l_i_MinEcto) & " or more")
	While Craft_TotalGold() < $a_i_Target And Not Craft_Stopping()
		; Carry a working stack of ectos: top the bags up to about 200 in one withdrawal.
		If Supply_Count($l_i_Ecto) < 20 Then
			Local $l_i_Got = Supply_WithdrawMat($l_i_Ecto, $GC_I_CRAFT_ECTO_STACK - Supply_Count($l_i_Ecto))
			If $l_i_Got > 0 Then AddOns_Out("[CRAFT] Took " & $l_i_Got & " ecto(s) from storage")
			If Supply_Count($l_i_Ecto) = 0 Then
				AddOns_Out("[CRAFT] No ectos left in the bags or storage")
				ExitLoop
			EndIf
		EndIf
		Local $l_i_Round = Craft_TotalGold(), $l_i_Carried = Supply_Count($l_i_Ecto)
		If Not Supply_SellEctos($l_i_MinEcto, $a_i_Target) Then ExitLoop
		Local $l_i_Sold = $l_i_Carried - Supply_Count($l_i_Ecto)
		$g_i_Craft_EctosSold += $l_i_Sold
		$g_i_Craft_GoldFromEctos += Craft_TotalGold() - $l_i_Round
		If $g_i_SupplyEctoQuote > 0 Then $g_i_Craft_EctoPrice = $g_i_SupplyEctoQuote
		If $l_i_Sold = 0 Then ExitLoop ; price below the minimum, or gold is capped
	WEnd
	Return Craft_TotalGold() > $l_i_Before
EndFunc
#EndRegion Run

#Region Profit
; Gold to make one 250 stack at Shad's current lot prices, plus the crafting fees; 0 while unpriced.
Func Craft_StackCost(ByRef $a_ai_Need)
	Local $l_f_Each = Supply_RecipeFee($g_s_Craft_Current)
	For $i = 0 To $GC_I_SUPPLY_MATS - 1
		If $a_ai_Need[$i] = 0 Then ContinueLoop
		If $g_a_Craft_LotPrice[$i] <= 0 Then Return 0
		$l_f_Each += $a_ai_Need[$i] * $g_a_Craft_LotPrice[$i] / Supply_MatLot($i)
	Next
	Return $l_f_Each * $GC_I_SUPPLY_STACK
EndFunc

; Lowest ecto price that still leaves the minimum profit per stack.
Func Craft_BreakEvenEcto(ByRef $a_ai_Need)
	Local $l_f_Cost = Craft_StackCost($a_ai_Need), $l_f_Spare = $g_f_Craft_EctoPerArm * $g_f_Craft_ArmsPerStack - $g_f_Craft_MinProfit
	If $l_f_Cost = 0 Or $l_f_Spare <= 0 Then Return 1
	Return Ceiling($l_f_Cost / $l_f_Spare)
EndFunc

; Recompute the profit per stack (logged when it moves by an ecto or more). Returns "" or the reason to stop buying.
Func Craft_ProfitGate(ByRef $a_ai_Need)
	Local $l_f_Cost = Craft_StackCost($a_ai_Need)
	If $l_f_Cost = 0 Or $g_i_Craft_EctoPrice <= 0 Then Return ""
	Local $l_f_Value = $g_f_Craft_EctoPerArm * $g_f_Craft_ArmsPerStack
	Local $l_f_CostEctos = $l_f_Cost / $g_i_Craft_EctoPrice, $l_f_Profit = $l_f_Value - $l_f_CostEctos
	If Abs($l_f_Profit - $g_f_Craft_LoggedProfit) >= 1 Then
		AddOns_Out("[CRAFT] " & $g_s_Craft_Current & ": profit " & ($l_f_Profit >= 0 ? "+" : "") & Craft_Num($l_f_Profit) & " ectos (" & StringFormat("%.2f", $l_f_Profit / $g_f_Craft_EctoPerArm) & "a) per stack" & _
			" | cost " & Craft_Gold($l_f_Cost / $GC_I_SUPPLY_STACK) & " each = " & Craft_Num($l_f_CostEctos) & " ectos/stack | ecto " & Craft_Gold($g_i_Craft_EctoPrice) & _
			" | stack sells for " & Craft_Num($l_f_Value) & " ectos")
		$g_f_Craft_LoggedProfit = $l_f_Profit
	EndIf
	If $l_f_Profit < $g_f_Craft_MinProfit Then Return "profit fell to " & Craft_Num($l_f_Profit) & " ectos per stack (minimum " & Craft_Num($g_f_Craft_MinProfit) & "); stopped buying and crafted what was owned"
	Return ""
EndFunc

; Get Argus's current offer for one ecto (takes ectos from storage if none are carried).
Func Craft_PriceEcto($a_b_SellEctos)
	Local $l_i_Ecto = $GC_I_MODELID_GLOB_OF_ECTOPLASM
	If Supply_Count($l_i_Ecto) = 0 Then Supply_WithdrawMat($l_i_Ecto, $a_b_SellEctos ? $GC_I_CRAFT_ECTO_STACK : 1)
	If Supply_Count($l_i_Ecto) = 0 Then Return False
	If Not Supply_Talk("Argus") Then Return False
	Local $l_i_Q = Supply_EctoQuote()
	If $l_i_Q <= 0 And Supply_Talk("Argus") Then $l_i_Q = Supply_EctoQuote()
	If $l_i_Q <= 0 Then Return False
	$g_i_Craft_EctoPrice = $l_i_Q
	AddOns_Out("[CRAFT] Argus pays " & Craft_Gold($l_i_Q) & " per ecto")
	Return True
EndFunc
#EndRegion Profit

#Region Totals
; All-time crafted totals per character, Log\crafted_<character>.ini [Totals]; Encounter Hub shows them in Status.
Func Craft_TotalsPath()
	Return @ScriptDir & "\Log\crafted_" & Supply_CharacterFileKey() & ".ini"
EndFunc

; $a_f_CostEach: gold per item at Shad's current lot prices plus the crafting fee (0 when unknown). [Costed] counts the items
; that have a cost and [Spent] their gold, so the average cost is Spent / Costed; Log\craft_history_<character>.csv keeps
; one line per craft: time, item, made, gold each, ecto price.
Func Craft_AddTotal($a_s_Item, $a_i_Made, $a_f_CostEach = 0)
	Local $l_s_Path = Craft_TotalsPath()
	DirCreate(@ScriptDir & "\Log")
	IniWrite($l_s_Path, "Totals", $a_s_Item, Int(IniRead($l_s_Path, "Totals", $a_s_Item, "0")) + $a_i_Made)
	If $a_f_CostEach > 0 Then
		IniWrite($l_s_Path, "Costed", $a_s_Item, Int(IniRead($l_s_Path, "Costed", $a_s_Item, "0")) + $a_i_Made)
		IniWrite($l_s_Path, "Spent", $a_s_Item, Int(IniRead($l_s_Path, "Spent", $a_s_Item, "0")) + Round($a_i_Made * $a_f_CostEach))
	EndIf
	Local $l_s_Csv = @ScriptDir & "\Log\craft_history_" & Supply_CharacterFileKey() & ".csv"
	Local $l_b_New = Not FileExists($l_s_Csv)
	Local $l_h_Csv = FileOpen($l_s_Csv, $FO_APPEND + $FO_UTF8_NOBOM)
	If $l_h_Csv <> -1 Then
		If $l_b_New Then FileWrite($l_h_Csv, "time,item,made,gold_each,ecto_price" & @CRLF)
		FileWrite($l_h_Csv, @YEAR & "-" & @MON & "-" & @MDAY & " " & @HOUR & ":" & @MIN & "," & $a_s_Item & "," & $a_i_Made & "," & Round($a_f_CostEach) & "," & $g_i_Craft_EctoPrice & @CRLF)
		FileClose($l_h_Csv)
	EndIf
	Local $l_s_Line = ""
	For $l_s_Name In StringSplit("Res Scrolls|Essence of Celerity|Armor of Salvation|Grail of Might|" & $GC_S_SUPPLY_JADEITE, "|", 2)
		$l_s_Line &= ($l_s_Line = "" ? "" : ", ") & $l_s_Name & " " & IniRead($l_s_Path, "Totals", $l_s_Name, "0")
	Next
	AddOns_Out("[CRAFT] Crafted totals: " & $l_s_Line)
EndFunc
#EndRegion Totals

#Region Storage
; After each consumable: its crafted items and leftover materials into storage.
Func Craft_StoreLeftovers($a_s_Item)
	Local $l_i_Model = 0, $l_s_Npc = "", $l_ai_Need[5], $l_i_Batch = 1
	If Not Supply_Recipe($a_s_Item, $l_i_Model, $l_s_Npc, $l_ai_Need, $l_i_Batch) Then Return
	For $i = 0 To $GC_I_SUPPLY_MATS - 1
		If $l_ai_Need[$i] = 0 Or Supply_BagCount(Supply_MatModel($i)) = 0 Then ContinueLoop
		Supply_DepositMatStorage(Supply_MatModel($i))
		If Supply_Count(Supply_MatModel($i)) > 0 Then AddOns_DepositItemsToStorage(Supply_MatModel($i), -1, -1, True, False)
	Next
	If Supply_Count($l_i_Model) > 0 Then AddOns_DepositItemsToStorage($l_i_Model, -1, -1, True, False)
EndFunc

; End of the run: unsold ectos carried for selling go back to storage, and spare gold to the bank.
Func Craft_StoreEctos()
	Local $l_i_Ecto = $GC_I_MODELID_GLOB_OF_ECTOPLASM
	If Supply_Count($l_i_Ecto) > 0 Then
		Supply_DepositMatStorage($l_i_Ecto)
		If Supply_Count($l_i_Ecto) > 0 Then AddOns_DepositItemsToStorage($l_i_Ecto, -1, -1, True, False)
	EndIf
	Supply_KeepGold()
EndFunc
#EndRegion Storage
#EndRegion ConsCrafter farm
