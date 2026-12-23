# Scout 0.1 creative test

Use a separate flat test line. Both machines run the same `scout.lua`. Keep the tested `rig.lua` with `on auto` on the mining scout. Keep all blocks loaded. Avoid unrelated inventories, other computers running this test, wireless Rednet traffic, redstone power and entities in the work area.

## Base

Put a full wired modem on a solid floor. Put a normal computer behind it, a single vanilla chest on its right, and optionally a Redstone Relay on its left with a redstone lamp above the relay. All three touch the modem directly. The computer's screen can face outwards. The scout starts **on top of the modem** facing the open cable route.

Enable sharing on this base modem manually. Put just one fresh unequipped normal or advanced turtle item in the chest. A used turtle can carry startup code, so use a blank one for testing. Run `scout base lamp` on the base computer, or `scout base` without a relay. Leave this program running.

## Scout inventory

| Slot | Item | Count for 8 blocks |
|---|---|---:|
| 1 | Empty Create Deployer in Use mode | 1 |
| 2 | Charged Create Connected Kinetic Battery | 1 |
| 3 | Cobblestone | 1 |
| 4 | Redstone torch | 1 |
| 5 | CC Networking Cable | 7 |
| 6 | Full wired modem | 1 |
| 7 | Vanilla chest | 1 |
| 8 | Dirt | 1 |

Equip a diamond pickaxe and supply at least 32 movement fuel. Run `scout build 8`. For distance N from 2 to 65, load exactly N minus 1 cables and at least N plus 24 fuel. A straight route of 16 moves reaches the same relative position in the neighboring chunk.

Keep a solid level floor and two clear blocks of height. For the 8-block test clear rows 1 through 11 ahead, two blocks left and one right of the centerline. Row 8 contains the modem and a chest immediately to its right. Rows 9 through 11 and the left side are needed for the temporary rig. The turtle does not clear terrain, turn corners or load chunks.

## Expected result

The scout checks for the base on Rednet before departure. It builds the line and activates the second modem from the far side. It deposits dirt into the new chest. The base moves the dirt home and pushes the worker item back. The scout takes it and places it on top of the new modem, then calls `turnOn()`. The optional lamp indicates pickup. The scout prints the ID after confirming startup.

The scout remains above the forward chest facing the deployed worker. The base pulls subsequent cargo from this chest every two seconds and skips turtle items. Try a stack of stone. If the base chest fills, clear space. Ctrl+T ends hauling. This test delivers one blank worker. It does not install mining software or tools, set coordinates, or build the rear chest required by the existing miner.

## Recovery

* `scout finish` continues from the rig gap on the far side at floor level facing the new modem. First recover any loose rig pieces and clear the work area.
* `scout receive` resumes from on top of the forward chest facing the space above the forward modem. Slot 8 should contain the original dirt, be empty if already deposited, or contain the worker if already picked up.
* `scout boot` powers up the already placed worker directly ahead.
* `scout base retry` or `scout base retry lamp` re-arms a stopped test with two connected chests. Only use this when the home chest contains just one worker and the forward chest is awaiting or holding the single dirt marker. Restore these contents manually if necessary.
* The build has no movement checkpoint. If interrupted on the line, inspect the physical setup before restarting. Never launch a second worker to fix a stalled pickup.
