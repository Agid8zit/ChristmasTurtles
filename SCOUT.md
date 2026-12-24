# Scout 0.3 — forward dock field notes

## Shared network and manual battery charging

Use scout.lua on a dedicated base computer and on Scout. Update rig.lua on Scout too. Keep one base listener and one active build on the network. Start with the base layout below. Share two dedicated vanilla chests on the same wired network. Keep both out of sorter routes and avoid connecting other new chests during construction. Existing chests can stay connected.

* Launch chest holds a single stack of blank turtles. It will receive the dirt marker and subsequent cargo.
* Battery chest top row (1-9) holds manually charged kinetic batteries. Put your eight here. Row two (10-18) receives used batteries for you to recharge. Keep auto-compaction and automation off.
* On the base computer, run `peripherals` to identify both. For example, if launch is minecraft:chest_12 and battery is minecraft:chest_13, run `scout base minecraft:chest_12 minecraft:chest_13`. Substitute actual names. Keep it running throughout the build.
* Place Scout above the shared full modem facing the route. Use the inventory table below except leave slot 2 and slots 9-16 empty. Bring at least N+50 movement fuel (58 for eight blocks). Use `scout build 8`. Stick to a clear level route and keep the area loaded.

Scout takes a primary in 2 and a spare in 15. Slots 9-13 are for digging, 14 is for the first battery after a swap, and 16 receives the worker. The rig checks sharing, retries once with the spare after a clean failure, then checks sharing and base communication. The base expects one newly visible empty vanilla chest. Scout returns tried cells to row two and the untouched spare to row one through the new wired connection. It then sends the dirt marker to request the worker.

For an optional transfer test while idle on the base modem use `scout load minecraft:chest_13` then `scout return minecraft:chest_13`. The primary goes to row two even during this test. Move it back to row one by hand. There is no automatic charger or verified inventory charge reading. A battery in row two may have plenty of charge left.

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
