# Scout 0.12 — forward dock field notes

See [automatic startup and recovery](startup/README.md) for Mining #6 and the two turtle roles.

## Wired mining operations

Update idle machines individually. Stop the running program in its own tab with Ctrl+T and run these commands from the root directory (`cd /`). Skip a delete if the file is absent. If replacing an existing fob.lua, delete just that file before downloading it. Keep your registry, checkpoints, sorter configuration, rig.lua and recipe book.

### Mining #6

```shell
delete scout.lua
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/turtle/scout.lua scout.lua
scout base 15
```

Leave the controller running. Use one operation at a time.

### Central #0

```shell
delete orders.lua
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/central/orders.lua orders.lua
bg orders
```

Use the Central shell for mining commands. The Mining page shows the last phase on row 9.

### Storage #4

```shell
delete sorter.lua
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/central/sorter.lua sorter.lua
sorter show
sorter managed relay
```

Keep your usual relay options. Use `sorter managed` if you have no relay. Check that `sophisticatedstorage:chest_0` is an input. Adjust the input constant in the worker's fob.lua if needed. Keep chest 15 out of sorter routes.

### Worker #1 at FOB-01

```shell
delete scout.lua
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/turtle/scout.lua scout.lua
delete miner.lua
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/turtle/miner.lua miner.lua
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/turtle/fob.lua fob.lua
fob install worker
fob worker
```

For a worker that hasn't registered here, run `scout checkin 1` before `fob worker`. The one-time `fob install worker` command writes the turtle's own startup hook so it can accept orders after being placed again. It downloads nothing.

### Attendant #7

Keep a pickaxe equipped, inventory empty and at least 20 fuel for testing. Leave the attendant on top of the modem in its original orientation.

```shell
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/turtle/fob.lua fob.lua
fob install attendant
fob test 1
```

The one-time attendant command enables local startup. The test looks for worker #1 under adjacent spaces and returns to the modem without digging. Once it verifies the ID, run `fob attendant`. Leave the attendant facing the bay. The old attendant.lua diagnostic cannot run the bay service.

### First recovery and redeployment

1. Verify the input chest, free space in chest 15, working cable and both active turtles. Remove personal cargo. Recovery unloads all 16 slots. Keep the FOB and base loaded.
2. On Central run `orders recall 1 1` for site 1, worker 1. The attendant locates the correct turtle. The worker empties itself and signals readiness. The attendant checks the ID and label again, digs down, returns above the modem and transfers the item into chest 15. Watch for Stored. Confirm the actual item and label in the chest before the first redeployment. The first successful recovery records the bay orientation by leaving the attendant facing it.
3. Add cobblestone or cobbled deepslate and charcoal or coal to chest 15. Use `orders mine 1 1 tunnel 1 1 4` for a short straight test. The attendant pulls one labelled worker, places it in the calibrated bay, verifies the computer ID and boots it. When the startup hook checks in, #6 sends the work. The worker faces away from the modem. Fuel and up to three stacks of stone come from chest 15. A worker at the bay can take a job directly.
4. Completion requests pickup automatically. Future Central deployments also request Scout pickup when the programmed attendant and Scout both report within a minute of completion. Leave just the attendant on duty. Each worker must return to the bay individually. There is no command to break arbitrary nearby turtles. For future kit launches use one attendant uniquely labelled `FOB-A-<ID>` among stored workers. `fob install attendant` sets this label on an unlabelled attendant.

### Commands on Central

```shell
orders fleet
orders nearest X Y Z
orders recall FOB_NUMBER WORKER_ID
orders mine WORKER_ID FOB_NUMBER OPERATION ...
orders mine WORKER_ID xyz X Y Z OPERATION ...
```

A numbered job uses the worker bay at modem Y as the local origin. XYZ uses the nearest staffed site with its forward chest online, measured by the sum of differences along the three axes from the bay. The worker digs an access path to XYZ and treats that point as the local origin. A tunnel starts one block ahead. The facing is 90 degrees right of the original surface launch heading. XYZ access is limited to 192 moves. It follows horizontal legs then a vertical leg, with a detour for the modem. It does not find alternate paths around arbitrary obstacles. Check terrain, server chunk loading, active builds and other shafts first. There is no GPS correction or chunk loader.

Operations include `tunnel W H L` (also `excavate W H L`), `stairs STEPS`, `raise [STEPS]`, `mine W H L` on a saved staircase, `room Y HEIGHT`, `layer Y HEIGHT`, `spokes Y RADIUS [HEIGHT]`, `probe Y RADIUS`, `corners Y RADIUS`, `quarry Y RADIUS HEIGHT` and `resume`. Use an interior origin with room for the first forward step for chunk operations. At origin Y the worker can start horizontal cuts directly. For lower levels first build stairs with the same worker and origin. Saves are local per worker, site and origin under /ct-work-*. Surface Miner saves are independent.

Rednet carries commands and sorting requests. Inventory transfers use the wired modem. Workers return for unload and supplies. Loot goes to the mining input, and #6 requests a managed sort on #4. Away from the cable the worker cannot stream cargo or report progress. The access leg patches adjacent liquid and can stop on a blocked path, insufficient supplies or full inventory.

### Recovery

On the worker, run `fob status 1` to inspect the latest Miner checkpoint for FOB-01. If multiple origins appear, append the displayed save number to status or cancel. The surface `miner status` and `miner cancel` commands use a different save. A controller clear cannot cancel a local job.

If the saved quarry position is away from home but you have physically returned the worker to the original parking bay, use `fob redock 1` locally for FOB-01. Confirm the bay and save number yourself. A shared modem proves connectivity and cannot identify world coordinates. The command aligns the worker with the modem behind it, backs up the latest checkpoint, and parks the job without digging or clearing completed columns. It refuses uncertain actions. On resume the worker follows the saved route and starts any unfinished column again from its floor. Run `fob status 1` to verify zero position and home moves. Review the worker ticket if needed and restart the listener before requesting resume.

If status shows `Unload pending` for a job started at the bay itself, check space in chest 15 and the mining input. After confirming the worker is physically at that bay, review the interrupted ticket and restart the listener. Request `resume` from Central. FOB 0.5 finishes the deposit before continuing the saved cut. Remote XYZ return paths and uncertain movements still require inspection.

If the job is parked at the correct bay with the shared modem behind the turtle, choose whether to keep the existing progress. To abandon the parked job, run `fob cancel 1` locally. To keep it, leave it intact. After checking position and cargo, run `fob reviewed` only if the worker ticket is interrupted, then `fob worker`. On Central, use `orders mine 1 1 resume` for the saved bay job or issue a new order after cancellation. For an XYZ job use the original XYZ selector. Stop for inspection if the save shows an uncertain move or a position away from the origin.

Run `orders fleet` before repeating a command. Check both turtles physically after interruption. The controller persists an outstanding operation and does not replay a placement or dig on restart. If a turtle stops off wire, recover it manually. Do not restart a job from an uncertain position. After checking nothing is running, `orders clear WORKER_ID` releases a stale controller record only. A worker parked at the same origin with a paused job can take `resume` after restarting `fob worker`. If a recovered item remains in attendant slot 1 after a blocked transfer, return the attendant to the modem facing the bay, free space and run `fob ship Scout-1` with the actual label, then `fob attendant`. A fresh bay needs a successful recovery before automated placement. These checks assume a trusted wired network.

## Scout check-ins

Run `scout base 15` on Mining #6. On a Scout already parked against the shared FOB modem, run `scout checkin 1` for FOB-01. The number selects a saved site. Without it, #6 tries the last completed job's attendant ID. Wait for the receipt. No movement or kit is required. Central deployments check in automatically. Use `scout serve` only at the surface launch position.

Mining remembers Rednet sender IDs and labels in the existing FOB registry. Scouts without a label get `Scout-<ID>`. Give each turtle a unique label before pickup. If you rename one, check in again. Tap the Scout row in Central's Mining panel to cycle through registered IDs. The selected Scout must be serving to check a kit. Each approval belongs to one Scout. Keep one launch per listener session.

A FOB name is a reported location while connected, without GPS verification. Mining checks shared turtle IDs and, for missing Scouts, wired chests and barrels every five seconds while polled. Stored shows a chest and slot. Where item details omit the computer ID, matching uses the registered label on a turtle item. A different turtle with the same label can fool this check. Duplicate matches show Ambiguous. Off wire alone cannot confirm pickup. Use a uniquely marked attendant when sharing chest 15.

## Persistent FOB records on Mining #6

Stop the listener between missions. Use `scout register <modem X> <modem Y> <modem Z> <launch facing> [chest number] [attendant ID]` on #6 to import a surveyed site. Enter the full modem block position. An attendant standing on it is one block higher. The facing is Scout's compass heading at the surface before leaving, one of north, south, east or west. Supply the forward chest number and the attendant computer ID, not the turtle peripheral suffix. The first registration also derives the launch origin by reversing the right-modem left-bypass route. Repeating the coordinates updates the same record.

* `scout fobs` lists sites and the launch origin.
* `scout fobs 1` shows the modem, attendant position, predicted forward chest and Scout parking spot, chunk boundaries, and current network visibility. A visible turtle ID confirms network access but cannot verify its physical position.
* `scout bind 1 <chest number> <attendant ID>` updates peripheral assignments. Use a dash to leave either assignment unchanged.
* `scout origin <surface X> <surface Z> <facing>` sets the launch turtle's position for the next mission at Y 77. Update this before using a different launch site. Coordinates are inferred without GPS.
* `scout base 15` starts the listener. The last saved FOB appears in Central's Mining panel at the corresponding Y. A saved site is reported online only when its chest is visible and its attendant is powered on. Scout dock status is independent of the FOB status.

For Central-dispatched vertical missions with a configured origin, #6 saves the calculated modem and discovered chest on link verification, then updates the attendant ID on completion. Local turtle commands do not transmit the target Y to #6. Register those sites manually. Keep both `/ct-fobs-a` and `/ct-fobs-b` across updates. These alternating snapshots preserve the registry, not the in-progress handshake. Wait for a deployment to finish before restarting #6.

## Water and lava on vertical missions

Update Scout #1 between runs. Keep Mining #6 running during an active mission. A running turtle keeps its loaded code. For a paused 0.6 job, check `scout status` first. When running 0.11, `scout resume` can add the new inspections before the modem placement step if there is no uncertain action and there is enough movement fuel. A job already in the rig area keeps its original route. Once migrated, keep 0.11 for that checkpoint. The first cover after an older checkpoint may still use the previous behavior if Scout has no record of that cell.

On each descent Scout records whether it dug the block it entered. When leaving that cell, Scout replaces a mined block with cobblestone or cobbled deepslate. A pre-existing open room stays open, even when Scout mined rock alongside it for the cable. The kit check still budgets for solid ground all the way down.

In flooded stretches Scout keeps the cable on one side, patches exposed fluid on the other three sides, and leaves the center open where it displaced only fluid. It tries the cable directly and accepts existing plain waterlogged cable. If the game refuses direct placement, Scout tries a temporary plug. A cable can carry the network while letting water through, so the passage can stay wet. It checks the rig room perimeter at both heights before setup. It can displace ordinary water, bubble columns and lava, and temporarily plug a flooded equipment cell. It never deliberately digs a waterlogged machine. Repeated flooding, protected blocks or insufficient cover can still require manual intervention. The original horizontal test line keeps its fluid stops.

Use regular cobblestone or cobbled deepslate. Kit loading takes up to 16 extra blocks when available and space permits. The manual loading example below gives the minimum. Bring extras in slots 9-13 for wet terrain. Extra turns take time. The vertical fuel budget includes 16 additional movement fuel for lower room inspections. For a dry run from Y 77 to -10 via left, 157 movement fuel is enough for the planned route including the spare attempt.

See [the attendant startup test](ACADEMY.md) when the dock is ready.

## Central dispatch on the wired network

Use one controller session per mission. Central #0 runs `bg orders`. Mining #6 runs `scout base 15`. Scout #1 runs `scout serve` with an empty inventory, a pickaxe and rig.lua. Check the actual launch height before starting. Remote mode assumes Y 77, a shared full modem on the right and the left bypass around the relay. It cannot measure absolute Y. Use the local commands below for other layouts.

1. Open Orders > Mining. The monitor shows Mining #6 and the Scout status reported by #6. Select the modem Y with the four buttons. The initial target is -10.
2. Tap Check kit. Scout inspects chest_15 without moving anything. Resolve shortages and check again. The kit check does not survey terrain or test battery charge.
3. Tap Launch FOB and confirm the displayed Y within seven seconds. Scout accepts the checked target only from #6, rechecks stock, loads and departs. No automatic launch retry runs.
4. During the descent Scout leaves the wired network. The monitor shows the last confirmed phase. If the link never comes up, check Scout locally. Keep #6 running, since chest discovery and mission status use in-memory state.
5. At the forward modem Scout reconnects, verifies the new empty chest with #6 and returns the kit. Remote missions deploy the attendant from above the rig gap. Scout then drops into the gap facing the modem and reports the attendant ID through #6. This differs from the local route's final position. If the final report is lost, verify locally before taking any further action. Use the Central shell commands above for mining orders and pickup.

## Single FOB kit chest at headquarters

Use `minecraft:chest_15` for the vertical route. Keep it out of all sorter routes. Crafty 0.11.1 skips this chest when collecting ingredients. A single stack per item or a particular slot order is unnecessary.

* Install scout.lua on the controller and on the mining Scout. Keep rig.lua on Scout. The initial surface arrangement and left path are described below.
* Put one fueled attendant turtle item, one empty deployer, at least two charged kinetic batteries, a redstone torch, a full wired modem block, a vanilla chest, networking cable, cover blocks and charcoal in chest_15. Check the attendant's startup program before deployment. All batteries in this chest should be ready to use. The inventory check cannot measure charge.
* Run `scout base 15` on the controller. Keep it running and avoid adding other chests to the wired network until the link is verified. Restart the listener between builds.
* Empty the Scout's inventory. Equip the diamond pickaxe. Run `scout kit -10 77 left` on Scout to preview the route and inspect chest_15 without transfers. This example needs 87 cables and 86 cover blocks, including at least one regular cobblestone for the rig. Use cobblestone or cobbled deepslate for the remaining 85. With a right-side launch modem, the left route needs 157 fuel. The program budgets 80 movement fuel per charcoal and verifies the fuel after refueling.
* `scout shaft -10 77 left` starts the mission. Scout fetches its supplies, leaving the attendant at base until the forward modem and new empty chest are verified. It sends the recovered rig, both batteries, unused cable and remaining cobble back to chest_15, then pulls the attendant into slot 16 over the link, places it above the modem and checks its power and ID. No dirt marker is needed. This mode leaves the new chest for future use. It does not run the legacy cargo hauler, install attendant software, or break and ship Scout home.

If transfers are interrupted before departure, check Scout's inventory and restore the kit before retrying. If the return chest is full, free space and use `scout finish` from the verified rig gap. A sealed shaft may require side access during recovery. Test at a shallow site first. The kit flow has passed simulated tests only.

## Vertical FOB with a relay below the starting turtle

Use the kit mode above or the older two-chest mode below. The advanced mining turtle runs scout.lua with rig.lua installed. Finish its miner jobs first. This is a one-way deployment. Scout stays at the FOB. It uses its own checkpoints and does not update the original miner dock or map.

Place the turtle beside an active full wired modem at the same height. With the modem on its right, leave the first block straight ahead clear. The left route moves forward, turns right, digs through one ordinary wall block if necessary, moves into that space and turns right again to face the modem. It verifies the full modem before descending. Nothing is dug directly below the starting position. The shaft is under the wall, with a parallel cable column under the launch modem. Check both columns for existing wiring, machines and intersecting stairs. The cable column can reuse an existing plain cable. At the bottom the rig needs a solid torch floor and a clearable area extending three blocks away from the cable, two left and one right when looking away from the cable.

~~~text
scout plan -10 77 left
scout shaft -10 77 left
scout status
~~~

Plan only reads inventory and detects the modem. Check the printed side and coordinates before starting. The first number is the forward modem Y. The second is the turtle block Y at launch (default 77). No GPS or terrain survey is performed. The worker stands one block higher. Left and right are relative to looking toward the launch modem. The default here starts directly under Scout and is unsuitable above a relay. Right, past and pastRight require open surface paths. Commands are case sensitive.

For manual loading in the older two-chest mode at depth 87 bring 157 or more movement fuel. Use slots 1-8 from the table below with slot 2 empty, 64 cobble in 3 and 64 cables in 5. Put at least 23 more cables in 9 and 22 more cobblestone or cobbled deepslate in 10. Clear 11-16. Extra stack quantities are fine. In general allow one cable per level plus depth minus two caps and one cobblestone for Rig. Keep at least one inventory slot free for excavation. The controller supplies the batteries through the named chest.

Scout closes only shaft cells it mined, including the launch floor if it was solid. The bottom two spaces are reserved for the modem and worker. It verifies the cover, cable and forward link. Use a shallow test at a separate clear site before a long mission. Protected terrain, persistent flooding and full cargo can stop the turtle below a sealed floor. Provide independent access from the side for recovery. Fix the obstruction and use `scout resume`. Use the recovery procedure below for uncertain motion. Never move Scout manually while resuming. A completed shaft ends in the same worker delivery test as the level route.

## Shared network and manual battery charging

Use scout.lua on a dedicated base computer and on Scout. Update rig.lua on Scout too. Keep one base listener and one active build on the network. Start with the base layout below. Share two dedicated vanilla chests on the same wired network. Keep both out of sorter routes and avoid connecting other new chests during construction. Existing chests can stay connected.

* Launch chest holds a single stack of blank turtles. It will receive the dirt marker and subsequent cargo.
* Battery chest top row (1-9) holds manually charged kinetic batteries. Put your eight here. Row two (10-18) receives used batteries for you to recharge. Keep auto-compaction and automation off.
* On the base computer, run `peripherals` to identify both. For example, if launch is minecraft:chest_12 and battery is minecraft:chest_13, run `scout base minecraft:chest_12 minecraft:chest_13`. Substitute actual names. Keep it running throughout the build.
* Place Scout above the shared full modem facing the route. Use the inventory table below except leave slot 2 and slots 9-16 empty. Bring at least N+50 movement fuel (58 for eight blocks). Use `scout build 8`. Stick to a clear level route and keep the area loaded.

Scout takes a primary in 2 and a spare in 15. Slots 9-13 are for digging, 14 is for the first battery after a swap, and 16 receives the worker. The rig checks sharing, retries once with the spare after a clean failure, then checks sharing and base communication. The base expects one newly visible empty vanilla chest. Scout returns tried cells to row two and the untouched spare to row one through the new wired connection. It then sends the dirt marker to request the worker.

For an optional transfer test while idle on or beside the base modem use `scout load minecraft:chest_13` then `scout return minecraft:chest_13`. The primary goes to row two even during this test. Move it back to row one by hand. There is no automatic charger or verified inventory charge reading. A battery in row two may have plenty of charge left.

If both attempts fail, inspect the rig and restore the gap pose. Replace the battery in slot 2 if needed. Leave the base program running and use `scout finish`. Clear space in the battery chest if returns were blocked. The base listener stores its chest list in memory. Restarting it mid-build loses the original list. Legacy `base retry` only applies to isolated networks.

Simulation covered movement, recovery, spare retry, battery transfers and named launch with other chests connected. Multiplayer commissioning is pending.

## Checkpoint — 23 December 2026

**Confirmed in creative.** The scout built the connection, sent dirt home and deployed a worker delivered as an item. The run needed several manual resumes. A clean unattended run and a multiplayer trial are pending.

Use [scout.lua](turtle/scout.lua) on both machines and [rig.lua](turtle/rig.lua) on the scout. See the [Rig field guide](RIG.md) for the switch and [Academy plan](ACADEMY.md) for commissioning.

* 0.1 assumed air underneath and exact item counts. It had no movement checkpoint.
* 0.2 added excavation, cable reuse, stack support, a separate worker slot and recovery.
* 0.2.1 permits coal ore and deepslate coal ore. These had stopped the test after cable five.

**Next test.** Run the eight-block route without intervention, recording the step and last error for each pause. Check worker ID and power, then send a stack of stone home. Test a 16-block run across a loaded chunk boundary before adding GPS or more workers.

## Legacy isolated creative test setup

Use a separate flat test line. Both machines run the same `scout.lua`. Keep the tested `rig.lua` with `on auto` on the mining scout. Keep all blocks loaded. Avoid unrelated inventories, other computers running this test, wireless Rednet traffic, redstone power and entities in the work area.

## Base

Put a full wired modem on a solid floor. Put a normal computer behind it, a single vanilla chest on its right, and optionally a Redstone Relay on its left with a redstone lamp above the relay. All three touch the modem directly. The computer's screen can face outwards. The scout starts **on top of the modem** facing the open cable route.

Enable sharing on this base modem manually. Put a stack of one or more blank normal or advanced turtle items in the chest. A used turtle can carry startup code, so use a blank one for testing. Run `scout base lamp` on the base computer, or `scout base` without a relay. Leave this program running.

## Scout inventory

| Slot | Item | Minimum for 8 blocks |
|---|---|---:|
| 1 | Empty Create Deployer in Use mode | 1 |
| 2 | Charged Create Connected Kinetic Battery | 1 |
| 3 | Cobblestone | 1 |
| 4 | Redstone torch | 1 |
| 5 | CC Networking Cable | 7 |
| 6 | Full wired modem | 1 |
| 7 | Vanilla chest | 1 |
| 8 | Dirt | 1 |

Stacks are fine. Only one dirt marker is sent. Leave slots 9-15 for excavation drops and slot 16 free for the incoming worker. Update both scout and rig on the turtle for stack support.

Equip a diamond pickaxe and supply at least 42 movement fuel. Run `scout build 8`. For distance N from 2 to 65, bring N minus 1 cables or more and N plus 34 fuel. The scout reuses plain cable, so a partly built line can use fewer. It pauses for supplies if needed.

The modem can sit flush with level terrain. Keep a solid floor below the cable layer to support the rig torch. For an 8-block test the scout works up to 11 blocks ahead, two blocks left and one right. It digs ordinary stone, dirt, grass, gravel and similar terrain ahead, beneath the line and in the rig footprint. It cannot distinguish player builds made of those materials. It stops for fluids, most ores, machines and unrecognized blocks. It does not follow slopes or load chunks.

## Expected result

The scout checks for the base on Rednet before departure. It builds the line and activates the second modem from the far side. It deposits dirt into the new chest. The base moves the dirt home and pushes the worker item back. The scout takes it and places it on top of the new modem, then calls `turnOn()`. The optional lamp indicates pickup. The scout prints the ID after confirming startup.

The scout remains above the forward chest facing the deployed worker. The base pulls subsequent cargo from this chest every two seconds and skips turtle items. Try a stack of stone. If the base chest fills, clear space. Ctrl+T ends hauling. This test delivers one blank worker. It does not install mining software or tools, set coordinates, or build the rear chest required by the existing miner.

## Recovery

* `scout finish` continues from the rig gap on the far side at floor level facing the new modem. First recover any loose rig pieces and clear the work area.
* `scout receive` resumes from on top of the forward chest facing the space above the forward modem. Keep any remaining dirt in slot 8 and the worker in slot 16 if already picked up.
* `scout boot` powers up the already placed worker directly ahead.
* `scout base retry` or `scout base retry lamp` re-arms a stopped test with two connected chests. Only use this when the home chest contains just one worker and the forward chest is awaiting or holding the single dirt marker. Restore these contents manually if necessary.
* `scout status` and `scout resume` use checkpoints. Restore supplies or remove an obstruction first. Do not move the scout manually during a paused build.
* A restart during a move or turn leaves its result uncertain. Verify the physical position and facing. Use `scout recover before` if it never happened or `scout recover after` if completed, then `scout resume`. F, L, R, D and U mean forward, turn left, turn right, down and up. For G, restore the gap pose and use `scout finish`.
* To import a 0.1 run stopped at the old air check while still on the straight cable run, leave the base listening and use `scout continue 8 1` for an eight-block build stopped one block out. Replace 1 with the actual distance from the base modem, facing outward. This skips the base handshake. If already back on the base modem, use `scout build 8` instead.
* `scout reset confirm` discards only the build checkpoint. It does not remove physical blocks.
