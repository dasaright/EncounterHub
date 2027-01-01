# Encounter Hub 2 Desktop

Native Windows application for controlling multiple Encounter ReBuilt bots, styled to match TacoBot's current Qt desktop: dark panels, Segoe UI, teal accents, rounded buttons and compact tables.

## Install / taskbar

Download **EncounterHub-Windows.zip** from [Releases](https://github.com/dasaright/EncounterHub/releases/latest), extract the whole EncounterHub folder to a permanent writable location, and run **EncounterHub.exe**. No Python installation is required. The main folder contains only `EncounterHub.exe`, `_internal`, and `Encounter ReBuilt`. Python support files and update manifests live in `_internal`; the bot source, compiled bot, Images, and Config live in `Encounter ReBuilt`. Right-click the running taskbar icon and choose **Pin to taskbar**.

Existing script installations migrate to the executable automatically after updating and reopening. Settings stay in `%LOCALAPPDATA%\EncounterHub\settings.json`.

## Controls

Columns: Select, Account, Character, Farm, Bot Status, Command, Disable Rendering, Pause, Resume, Trade, Stop, Launch, Automatically Craft. There is one row per Guild Wars account: characters in `characters.ini` that share a login email are grouped together, and the Account name can be edited in place. **Farm** chooses the routine (Ministerial = the Encounter quest, Fiber = the Drazach Thicket fiber farm), and **Character** selects the character that account plays. Ministerial allows any character to be selected directly in the row; Encounter ReBuilt handles the selected profession. Fiber remains locked to the account's Ranger and Vaettir to its Assassin. Use **Add Accounts** to enter 1–10 new accounts at once (character name, `Gw.exe` location, email, and password); the hub checks for `Gw.exe` and its neighboring `Gw.dat` and stores the password with Windows DPAPI protection in `characters.ini`. Add or remove additional characters in the Characters tab (the hub copies that account's login lines in `characters.ini`). Farm and Character are locked while the account's bot runs. The hub writes `Config\farms.ini` (`[Farms] character=farm`), which the bot reads to pick its routine. The crafting dropdown is saved per account and defaults to Res Scrolls. Qt lays out cell controls directly; all column borders can be dragged. Custom widths are saved and remain fixed when the window resizes; horizontal scrolling preserves space at narrow sizes. Fit Columns resets the layout to fit the window and restores automatic sizing until you manually drag a border again. The Disable Rendering checkbox synchronizes with the actual bot and respects disabled bot controls. Row actions do not change bulk selections.

Stop waits for that bot executable to exit, then closes its owned game clients. Normal Close closes all supervisor-owned bot/game sessions. Windows job objects restrict shutdown to tracked descendants; unrelated clients are not matched by name or PID.

## Updates without interrupting bots

**Check for Updates** is above **Update Now**. Checking does not install code. When a newer bundle is available, Update Now downloads and validates the desktop and AutoIt bot files from the same commit, migrates old root-level support files and the existing Config folder into the clean layout, installs with rollback, attempts to recompile the AutoIt bot with the local Aut2Exe compiler, updates the saved bot path, and restarts only the hub GUI. If the old bot executable is still in use, the new executable is staged alongside it and used for future launches. The background supervisor retains ownership of active bots and games, and the reopened hub detects and reconnects those sessions automatically. Queued GUI commands are cancelled at restart; processes continue uninterrupted. Regular Close still stops owned sessions.

If the GUI unexpectedly exits, reopen the executable and it reconnects to the supervisor's active sessions. It does not claim or close unrelated manually launched Guild Wars clients. The local supervisor uses an authenticated loopback socket and stores its endpoint in `%LOCALAPPDATA%\EncounterHub\supervisor.json`. Do not manually delete that file while sessions are running.

The first migration from 1.x requires closing the old hub once; its old ownership model cannot preserve jobs across a restart. Subsequent 2.x Update Now restarts preserve bots. The supervisor keeps its running version until normal Close stops all jobs; the next launch starts the updated supervisor.


## Conset Supply Manager

The Supply Manager window holds the automatic replenishment settings, plus market prices. With Automatic replenishment enabled, each bot (except ConsCrafter, which does its own crafting) checks **bank + carried gold** after every run; at the gold trigger it pauses its farm, runs the account's **Automatically Craft** profile (Full Conset, Res Scrolls, ...) until the affordable gold is spent, then resumes the farm.

## Inventory and trading

The **Inventory** tab lists what every character carries plus the shared chest (counted once per account). Search by name, type, requirement or mod: `Demon` finds shields with Armor +10 (vs. Demons), `Cupcake` shows how many Birthday Cupcakes each character has. A running bot logs its own character and the chest between runs; **Assign Storage** sets which items a character stores, the most important first: consumables, tomes, DoA gems, Mini Rift Wardens, weapon types, and whatever you tick on the list and add with **Add as Assignable Storage**. Defrag Organize and Organize put these items there before anything else, moving other things out of the way, and fill the space that is left as usual; **Expand All** and **Collapse All** open or close every row of the list; **Scan** logs in every character of the chosen account(s) in turn, which stops the current run.

Tick a stackable item, or the row that sums it up for all accounts, to choose how many stacks (consumables, gems, tomes and materials) or how many pieces you want; typing `40 items` asks for an exact number. The amount can also be changed in the Trade pane. The hub takes it from the fewest characters, and then the fewest trades of 7 slots.

Drag items to **Trade**, choose a name from **Registered Traders**, and press **Start Trade**. The bot switches to each character that holds the items, travels to Great Temple of Balthazar, and hands them over as soon as they submit their side of the trade, even if it is empty. A registered name covers its whole account: the bots add it to their friend list, which shows who that account is playing. Changes under **Registered Traders** count at once, without a Save button: running bots add a new name within a few seconds, also in the middle of a run, and remove one you take off the list. Bots that are closed catch up at their next start. Equipped and customized items cannot be traded. Afterwards the bot goes back to farming, stays paused, or closes, whichever it was before. All accounts with items for the trade drop their run at once, travel to the temple without restarting the game, and wait there. Scans, deleting and organizing leave the run the same way; a bot is restarted only when it no longer answers. Whoever is ready first trades first, and while one account switches characters the next one takes over. Full bags are no obstacle: the bot puts other items into the chest for the length of the trade and takes them back afterwards. A player has 5 minutes to come and finish a trade; after that it is cleared, also for the other accounts of the same trade, and has to be started again.

Tick an item that is there more than once and its **Qty** becomes a field for how many you want: white consumables in full stacks of 250, everything else by count. The same field is in the Trade list. **Custom…** in the list of traders takes a name for a single trade: only that very character can pick the items up, and it is not added to the Registered Traders or to a friend list.

**Trade requests by whisper**: choose an account under **Registered Traders** and any registered trader can whisper its bot `Trade me 7 pie` for 7 full stacks (250 each) of a consumable. Short names work (`pie`, `corn`, `lunars`, `GitB`, `tengu`, `seals`, `guards`). It whispers back which character to meet in Great Temple of Balthazar, International district, or how many stacks there are. The accounts that hold the stacks stop what they do and trade, then go back to it. The chosen account shows as Away instead of Offline while its bot runs. Several items fit into one request: `Trade me 2 cupcake, 2 egg, 1 warsup, 1 transmo`; they come from as few characters as possible, and nothing is traded when one of them is short. Turtle Stones (Jadeite Summoning Stones) are counted one by one: `Trade me 20 turtle` means 20 stones. `Take this stuff` works the other way round: the account with the most room in its shared chest sends its main character, which accepts everything you trade it, stores it in the chest and leaves 90 seconds after your last trade. Add a name to choose the account yourself: `Take this Fifty` sends the main character whose name has that word in it. It sets off at once, next to whatever the other accounts are doing.

Click an item's row to tick it; the commands above the list act on everything ticked. **Trade** puts it into the Trade pane, **Delete** destroys it in the game after a confirmation that lists every item, and **Hide** takes it off the list until **Show Hidden** is on (tick it there to unhide). **Characters** takes whole characters off the list and out of organizing.

A bot that hangs in one step of a Ministerial run for 5 minutes is restarted with its game by itself. Its log is kept as `Log\stuck_<character>.log`.

**Organize** and **Defrag Organize**, described below, never move Globs of Ectoplasm: they stay with whoever has them.

**Organize** is the quick one. Loose items in the shared chests and on the main characters go to a storage character that already collects them, on any account; what has no such home goes into open slots of its own account. It lists what goes where and asks before the bots start; **Stop Organizing** ends it.

**Ignored Characters** lists the characters both kinds of organizing leave alone; add or remove them there. Every other character, new ones too, is used for storage. **Free spaces** next to **Stored** counts their open bag slots; point at it to see them per character.

**Defrag Organize** is the thorough one: it previews a layout in which every character is filled up with the kind of item it mostly holds already (one consumable, weapons, tomes…), smaller kinds share what is left, and the main characters and shared chests end up as empty as possible. Free equipment pack slots take weapons on any storage character. Leave characters out, choose another character or a home account for an item, or mark an item for deletion (**Delete Marked…** asks before destroying anything); the hub remembers it. The layout is only a preview: nothing moves until you press **Start…**. That first takes inventory of every character and works the layout out again from what it finds. The bots then work in rounds: characters move items to and from their own shared chest, and the main characters trade between accounts in Great Temple of Balthazar. **Stop** ends it at any time and **Continue** picks up from where it is.

While **Organize** or **Defrag Organize** runs, the accounts that take part do nothing else: their bots are paused first, so they finish their run, identify and sell; then they stay in the game between two steps and work next to each other. When it is over, or stopped, they go back to what they did before.

**Store by itself when a chest has fewer free slots than** (in Defrag Organize) puts stacks into free slots of the storage characters automatically when a chest runs low, first inside the account then on characters of other accounts by trade, and last into the shared chest of an account with plenty of room. It checks at most every 30 minutes and never starts a bot that is off.

## ConsCrafter

Select **ConsCrafter** in the Farm column; it plays the account's main character. It crafts the consumables checked in Farm Options > ConsCrafter until the traders are out of materials, the skill points are used up or the profit falls below the minimum. With **Check every 6 hours** and **Farm Ministerial until the next run** on, it then farms Ministerial and goes back to crafting 6 hours after the last crafting run began, once the Ministerial run in progress is finished. If the chest is full, it waits for the next crafting run instead.

## Fiber farm

Select **Fiber** in the Farm column and a Ranger (R/A) in Character. The character needs the quest "A New Escort"; the bot recruits Pyre Fierceshot and loads both builds itself. It farms Dragon Moss in Drazach Thicket from Saint Anjeka's Shrine (route ported from gw-suite's fiber bot), salvages dragon roots during runs, and cleans its inventory at the normal merchant when bags fill or salvage kits run out. When the stored fiber (bags, storage and the material tab) reaches the Supply Manager's fiber threshold (default 6,500), it travels to Embark Beach, buys the bones missing to match the fiber at Shad (stored bones are used first), crafts Scrolls of Resurrection at Alcus Nailbiter, stores the scrolls and leftovers, and resumes. Bones are bought and crafted in rounds sized to the free bag slots, and a gold reserve (default 30,000) is never spent. The global gold trigger above applies to the Fiber farm too. The farm lives in `Encounter ReBuilt - PUBLIC/Files/FiberFarm.au3`.

## Vaettir farm

Select **Vaettir** in the Farm column; it plays the account's Assassin from the Characters tab. The route is ported from gw-suite's Vaettir bot: from Longeye's Ledge through Bjora Marches into Jaga Moraine, taking the Norn blessing, pulling the left and right groups while staying alive (Shadow Form, Shroud of Distress, Way of Perfection, Channeling, Heart of Shadow), balling them and killing with Wastrel's Demise and Arcane Echo, then rezoning through Bjora. Build `OwVUI2h5lPP8Id2BkAiAvpLBTAA` (A/Me). It picks up gold items, lockpicks, glacial stones, black dye, event drops and weapons to salvage; mesmer tomes and Deeprunner's map pieces can be enabled with `[Vaettir] PickUpMesmerTomes=true` / `PickUpMapPieces=true` in `Config\supply.ini`. The global gold trigger applies here too. The farm lives in `Encounter ReBuilt - PUBLIC/Files/VaettirFarm.au3`.

## Rare weapons (Fiber and Vaettir)

Both farms salvage non-gold weapons for materials and never sell or salvage: gold dual-vamp weapons, gw-suite's perfect shields, and every shield the Encounter farm's item filter keeps (its shield mod table on a rare skin, a req 9 shield, or a max-armor req 8 / req 7 shield). Those are moved to storage.

## Development

Install `requirements.txt` for source development, run `hub.py`, and use `python -m unittest discover -s tests -v`. To publish app changes, bump VERSION in app_main.py and push to `main`. GitHub Actions regenerates all three update manifests, builds the Windows desktop ZIP, and publishes a versioned GitHub Release with a SHA-256 file. Each version tag is published only once; ordinary commits without a version bump do not replace an existing release. Runtime source updates do not change the packaged Python/Qt runtime; changes to runtime dependencies need a new executable build.

The legacy `bundle.json` remains a five-file migration manifest so 1.x Check for Updates can install the upgraded bootstrap. The native desktop checks `desktop-bundle.json` for the full Qt application.

Newly launched bot windows minimize once startup is confirmed. Show Selected restores them without re-minimizing. Reconnected windows keep their existing state. The per-row Trade button requests Trade Mode for that character, using the same pause-then-trade behavior as the bulk command. Trade Mode always includes Scrolls of Resurrection, Armor of Salvation, Grail of Might, and Essence of Celerity when present, in addition to the selected trade categories.

If startup needs attention, the hub looks for an enabled Start button with the correct character selected, sends one recovery Start click, and watches for startup confirmation for up to two minutes. If the bot remains in **Needs Review / Needs attention**, the hub stops that bot, closes only its owned Guild Wars client(s), waits 15 seconds, and relaunches that account automatically. Other accounts continue running.

## Icon update (2.0.5)

Encounter Hub uses its own taco pierced by an anime-style dagger icon. The window, title artwork, taskbar, new desktop shortcuts and newly built executable share the same image. Use Check for Updates, then Update Now to install the desktop artwork and restart the hub while active bots continue running. Existing shortcuts referencing the old executable icon can be recreated with Create Desktop Shortcut and pinned again. The release executable embeds the new icon; earlier executables retain their original embedded file icon until replaced with the new executable build.

Source artwork: assets/taco-dagger.png and assets/taco-dagger.ico. The ICO is also embedded in qt_app.py so existing updater allowlists can deliver it in one update. Generated with the built-in image tool from TacoBot's current taco: preserve the taco identity and add an anime-style fantasy dagger piercing through it, crisp app-icon composition, transparent background, no text or gore.

## Building the bot

`Encounter_ReBuilt.exe` must be compiled inside a GwAu3 checkout (it includes `../../../API/_GwAu3.au3`).
`tools/build_bot.ps1` copies the bot sources from `Encounter ReBuilt - PUBLIC` into
`<GwAu3>\Scripts\EncounterHub\Encounter ReBuilt`, runs Au3Check (failing only on errors in the bot's own files),
compiles a 32-bit exe with Aut2Exe, swaps it in (keeping the previous exe as `Encounter_ReBuilt.exe.previous`),
and copies the new exe back into this repository:

```powershell
powershell -ExecutionPolicy Bypass -File tools\build_bot.ps1 [-GwAu3Root <path>] [-AutoItRoot <path>]
```

Running bots keep the old build until they are relaunched. `tools/relaunch_character.ps1 -Character "<name>"`
restarts one character through its Encounter Hub row; run it elevated, like the hub.

## Live market prices

When a bot quotes trader prices during a supply run it writes them to `Config\market.prices.ini` in the bot folder
(at most once a minute across all bots). Encounter Hub picks them up automatically and uses them for the
per-item and Full Conset costs in the Supply Manager.
