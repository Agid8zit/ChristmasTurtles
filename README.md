# ChristmasTurtles

CC: Tweaked programs for the base computer and turtle crew.

[Automatic startup](startup/README.md) | [Scout field notes](SCOUT.md) | [Rig field guide](RIG.md) | [Turtle Academy](ACADEMY.md) | [Crafty workshop](CRAFTY.md)

## Mining turtle

Run this at the **turtle's** CraftOS prompt.

~~~text
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/turtle/miner.lua miner.lua
~~~

Equip a diamond pickaxe. Place a vanilla or Sophisticated Storage chest or barrel one block directly **behind** the turtle at the same height. Face the turtle into the work area. Put coal or charcoal and cobblestone or cobbled deepslate in its inventory. Keep at least two slots empty. A first test with 8 coal, one stack of stone filler and three steps is enough to check the layout. Stay nearby and check the area for builds and protected blocks.

| Command | What it does |
|---|---|
| `miner stairs 3` | Cuts three descending steps, each one wide and four blocks high. Each step goes one forward and one down. It returns to the starting block, unloads and faces forward. |
| `miner raise` | Raise the ceiling along the entire registered staircase to four blocks. Use `miner raise 3` to work on just the first three steps from the dock. |
| `miner dock 77` | Calibrate the dock to the Y coordinate of the turtle block. The initial default is Y=77. |
| `miner route` | Show the route, choose Y or depth, enter dimensions and confirm. Enter at the first prompt exits. |
| `miner route show` | Show built steps, selected target, additional steps and stair travel fuel without prompting. |
| `miner route y -10 3 3 20` | Mine at absolute Y=-10. Extend the stairs first if needed. Starts immediately. |
| `miner route depth 87 3 3 20` | Same job using steps below a Y=77 dock. |
| `miner route 3` | Registers three already-built steps from the dock. Does not dig or move. Substitute the actual step count. |
| `miner test` | Walks the saved route down and back without digging, placing or unloading. May consume fuel. |
| `miner mine 3 3 20` | Use the selected level or the saved bottom. Extend stairs if necessary, cut 3 wide × 3 high × 20 forward and climb home to unload. |
| `miner tunnel 3 3 20` | Cuts 3 wide × 3 high × 20 forward. Width extends right, height extends up and the first slice is one block ahead. The starting block is outside the cut. |
| `miner status` | Shows phase, completed slices, successful moves, estimated position relative to the dock, heading (0 forward, 1 right, 2 back, 3 left), fuel and return moves. |
| `miner resume` | Continues a paused job after refilling supplies, freeing storage or resolving an obstruction. A job that stopped while returning finishes the return first. |
| `miner home` | Recalls a stopped job using its saved path. A running program owns the terminal. This command is not a wireless interrupt. |
| `miner cancel` | Discards an unfinished job when back at the dock and facing the original direction. |

**Dimensions are absolute from the starting block.** For a dock at Y=77, three steps end at Y=74 and ten end at Y=67. Running ten after a completed three-step trial retraces the first three and adds seven. A tunnel started from the dock starts at dock height. Staircases are cut into the floor, with no crafted stair blocks placed. Maximum slice area is 1,024 cells.

### Corner tests and multi-chunk quarry (Miner 1.12)

Upgrade at the dock after the last job finishes. Keep both /ct-miner checkpoints, the map and the signal settings. Replace only the program. Choose another backup name if miner111.lua already exists.

~~~text
mv miner.lua miner111.lua
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/turtle/miner.lua miner.lua
miner version
miner status
~~~

Keep the original dock, chest and facing. Select the branch you want with `miner branch right` or `miner branch left` if needed. The selected stairs must already reach the target Y. Use the same player position and loading conditions as the successful spokes run.

~~~text
miner corners -10 4 plan
miner corners -10 4
miner status
~~~

The plan only prints the route. The second command digs four real 1?1 paths. Each follows a cardinal approach, turns clockwise and ends one block inside a far corner of the square. It returns to the surface after each leg. Look for **Corners reached 4 / 4**. A range limit can end a leg early even if the job says done. If a leg falls short, test a smaller radius. Changing who is nearby can change the result. This does not force-load chunks. If the turtle freezes, approach its last position to reload it. Check status before resuming.

~~~text
miner quarry -10 4 4 plan
~~~

Arguments are **bottom Y, radius in chunks, height in blocks**. Radius is 1?32 and height is 1?16. The dock chunk is included. Radius 4 gives 9?9 chunks, 144?144 blocks, Y ?10 through ?7 for this example. Radius 1 gives a 48?48 pilot. The preview shows coordinates, protected or unreachable columns, planned volume and minimum cutting moves. Allow extra fuel for travel and unloading. Previously dug space still gets traversed. Check the bounds for builds, claims and other players first. Ordinary building blocks can be mined.

Only run this command when ready to excavate. It starts immediately, even if you skipped the corner test.

~~~text
miner quarry -10 4 4
~~~

Miner clears the reachable dock layer, reserves both stair routes and their supports, then cuts clockwise rings outward. A conflicting old straight descent or blocked perimeter stops planning. No need to repeat on the opposite branch for the outer rings. The miner uses cleared paths to return, unloads and continues automatically when inventory fills, and returns at completion. Bring plenty of coal or charcoal, three stacks of cobblestone or cobbled deepslate, free slots and enough output storage. Keep the sorter running. If fuel or stone runs low, restock at the dock and run `miner resume`. The turtle does not fetch supplies from the chest.

Miner patches exposed floors, roofs and outside walls, and temporarily plugs visible water or lava in adjacent future columns. Keep previously recorded passages open. Liquid can still enter through those passages, newly opened caves or after a fluid update. The outer wall may need blocks just outside the footprint. Vein trips and torch recesses stay off. The trail map can fill before the job ends. Quarry progress is saved separately.

Use `miner status` for the ring and cumulative column count. Slice numbers restart each ring. If interrupted, check position and use `miner resume` for a clean checkpoint. Never reset the dock while underground. A pending move requires manual position recovery. Use `miner home` to recall a stopped job, then `miner cancel` only at the dock if abandoning it.

### Four cardinal tunnels and range tests (Miner 1.11)

Start idle at your original dock on a branch built down to the requested Y. The miner follows its saved staircase and finds routes around protected staircase columns inside the dock chunk. The four tunnels leave that chunk heading north, east, south and west in world coordinates. Check the surrounding area for builds before digging.

~~~text
miner range 5 0
miner probe -10 4 plan
miner probe -10 4
miner status
~~~

The range calculator takes an assumed server simulation distance and the maximum number of chunk boundaries you expect to cross away from the dock chunk along either axis. It subtracts that allowance and one chunk of margin. Moving around within the dock chunk counts as zero. A server distance of five suggests radius four if you stay in the dock chunk or three if you roam one chunk away. Check the server setting separately. The client render slider cannot establish the server's active area. See [Mojang's simulation distance notes](https://www.minecraft.net/en-us/article/minecraft-snapshot-21w38a).

The second argument to probe or spokes is the chosen radius in chunks, from 1 through 32. There is no automatic loading or distance detection. Preview with plan to see endpoints, lengths including connecting paths and fuel before extra supply trips. At radius four each tunnel reaches 63 blocks beyond the dock chunk edge, leaving one block for the end cap. At (-3753, 77, -603), west facing, the simulated probe at Y=-10 reached these targets.

| Direction | X | Z |
|---|---:|---:|
| North | -3753 | -671 |
| East | -3682 | -603 |
| South | -3753 | -530 |
| West | -3823 | -603 |

Probes dig real 1 by 1 tunnels and return to the dock after each direction. The turtle pauses four seconds before continuing. Status shows completed columns beyond the dock chunk and the last confirmed position. If an outbound probe receives the explicit error "Cannot leave loaded world", it records the last reachable X and Z, returns and tries the next direction. This measures the observed boundary for that run. Other players and chunk loaders can affect it. A turtle that stops ticking cannot report or return until loaded again. Approach the route, inspect miner status and use miner resume only when its position is certain. Never reset a job away from the dock.

~~~text
miner spokes -10 4 3 plan
miner spokes -10 4 3
~~~

Spokes uses one-block-wide tunnels of height 1 through 16, default 2. This example mines Y=-10 through -8. Between directions it turns at the underground landing. It returns to the surface for unloading, supply stops, obstructions and final completion. Both modes retain the dock signal setting and patch exposed floors, walls, ceilings and ends with cobblestone or cobbled deepslate. Planned passages and previously recorded routes stay open. Liquids can still enter through connected openings. Carry fuel and three filler stacks. Vein excursions and torch recess digging are disabled for both modes.

### Clear a layer to the chunk edges (Miner 1.10)

Start idle at the original dock, facing the dig direction with the chest behind the turtle. Keep the existing checkpoints, chunk setup and staircase selection. Run the preview first.

~~~text
miner layer -10 4 plan
miner layer -10 4
~~~

The first command previews the route without moving or saving a job. The second starts mining. The first number is the lowest air block's absolute Y. Height ranges from 1 to 16 and extends upward. This example clears Y=-10 through -7, leaving the floor at -11. The selected staircase must already reach -10. For an adjacent four-high layer below this one, preview `miner layer -14 4 plan` once the stairs reach -14.

The miner searches the full 16 by 16 dock chunk. It reserves both staircase paths, supports, caps and room for extensions, plus the old straight exit where it intersects. The preview reports how many columns are reserved or unreachable from the selected landing. Either branch can be used. One run is enough when the preview reports zero unreachable columns. A previous room is swept again, including existing air.

At (-3753, 77, -603) facing west the chunk spans X=-3760 through -3745 and Z=-608 through -593. Simulation from either branch at Y=-10 and height 4 covered 238 columns (952 positions) and reserved 18. The count includes air. Check for unrecorded buildings and hazards before excavating.

**Open edges.** The turtle stays inside the chunk and leaves outward-facing edges unsealed. Water or lava may enter from neighboring chunks. Use `miner room` to retain a perimeter wall. Keep the dock chunk ticking for the entire job. The miner returns to unload, preserves the dock signal setting and supports `miner status` and `miner resume` after a stop. Vein excursions and torch recess digging are disabled during layer jobs.

### Clear a room inside the dock chunk (Miner 1.9)

Use this mode for a single open level. Start idle at the dock, with chunk mode configured and stairs already built to the requested Y. Either branch can reach the same room. Choose one and run the job once.

~~~text
miner branch show
miner room -10 3 plan
miner room -10 3
~~~

* The arguments are the absolute Y of the lowest air block and the height (1 to 16). The example clears Y=-10 through -8. The floor underfoot stays at Y=-11. The optional `plan` prints dimensions and reachable column count without moving or changing the saved job. It uses the recorded geometry and cannot see unknown builds or bedrock.
* The turtle sweeps the 14 by 14 interior, leaving the outside ring for walls and sealing. It reserves columns overlapping the stairways, including their floors, ceilings and space for future extensions. From the west-facing dock at (-3753, 77, -603) the example covers 180 columns or 540 positions including any existing air. Check for unrecorded builds first. Ordinary construction blocks inside the footprint can be mined.
* Ore in the cut is collected. Side trips for veins and wall digging for torch recesses are disabled for this job. The miner still collects obstructing regular torches, handles falling material and patches exposed boundaries. Bring fuel and up to three stacks of cobblestone or cobbled deepslate. Keep the dock chunk loaded.
* The turtle returns through cleared columns and the selected staircase for unloading. It resumes automatically after routine unloads. Check `miner status` after a stop, resolve supply or obstruction problems, then use `miner resume`. It returns to the dock after finishing one level. Running the room command again starts a fresh sweep.

### Companion staircase (Miner 1.8)

Start with the turtle idle at the original dock facing the original dig direction. Keep the existing checkpoint files. There is no need to run chunk setup again.

1. Run `miner branch left` to select the new staircase. This command only changes the selection. It requires an existing right-turn chunk staircase built at least to the first corner and enough room for the inner loop.
2. Run `miner chunk plan match` to preview the turns and landing at the other branch's deepest completed step.
3. At the west-facing dock (-3753, 77, -603), try `miner stairs 8`. The turtle follows the six existing westward steps to Y=71, turns south and cuts two more steps. Check the return with `miner test`.
4. Run `miner stairs match` to extend the selected staircase to the other branch's depth and return. This uses the full built depth even if the other branch has a shallower mining target. Use `miner resume` for supply stops.
5. Use `miner branch right` to return to the original route. Use `miner branch show` to check which is selected and how far each is built. The selection persists across jobs. Switch only when idle at the dock.

The left branch turns the opposite way and then follows a smaller loop two blocks inside the original perimeter. This keeps the two descending paths from crossing. Each branch remembers its own mining level and tunnel locations. The dock, map, ore settings and inventory are shared. Horizontal excavations can still intersect stairs or leave the chunk. Preview the landing and check nearby builds before starting a tunnel.

### Recessed torches (Miner 1.7.1)

When a regular or soul torch occupies the movement path, the miner collects it and steps into its former position. It tries to inset the torch one block into the right wall, then the left. This works on mining trips and travel along saved stairs. The no-dig command `miner test` still turns back at obstacles. Redstone torches remain protected.

Carry cobblestone or cobbled deepslate and leave room for drops. The miner only cuts common solid wall materials outside the planned passage. It checks the opening for two seconds before placement, then verifies the torch. If water or lava enters or placement fails, it attempts to seal the opening. If sealing fails, supply filler or close the hole manually and run `miner resume`. If neither side works, the collected torch travels back with the cargo. Slow fluid updates can still arrive after the check.

### Vein mining and floppy maps (Miner 1.7)

Upgrade at the dock by replacing only `miner.lua`. Keep both `ct-miner` checkpoint files. If chunk mode is already configured, **do not repeat setup**. Confirm the saved dock with `miner chunk`. New chunk setup clears the trail and settings along with the job.

With the turtle idle and chunk mode configured, run `miner ore on`. Bring a pick, fuel, filler and at least two free slots. Use `miner ore limit 8` for a short trial. Continue with your usual stairs or mine command. Total stair depth is measured from the dock.

* Before sealing exposed floors, sides and roofs, the turtle checks for ore. It follows face-connected blocks with the same block ID, retraces the branch, then patches the entrance. It mines ordinary blocks directly in the planned cut as usual. Ignoring an ore suppresses side trips only.
* The default limit is 64 extra blocks per search, within 12 blocks of the entrance measured along the three axes combined. The miner reserves return fuel for the detour and main route. Detours stay inside the dock chunk and avoid recorded passages. A horizontal tunnel may leave that chunk. Exploration can stop early for low fuel, limited space or obstructions. Remaining ore may be sealed behind the patch.
* `miner ore status` shows settings and extra blocks mined. Use `miner ore off`, `miner ore limit 64`, `miner ore ignore minecraft:coal_ore`, `miner ore allow namespace:block` or `miner ore default namespace:block`. Rules match exact IDs. Common ore names, ancient debris and common c/forge ore tags are recognized. Only allow blocks you are happy to excavate.
* If return travel is blocked, clear the obstruction or add fuel and use `miner resume`. It unwinds a saved detour first. An uncertain movement checkpoint still requires manual recovery.

#### Dock to monitor

1. Install the same `miner.lua` on the turtle and the display computer. Place a disk drive beside the docked turtle, leaving the chest behind and the dig direction clear. Insert a dedicated writable floppy. Use one accessible mounted disk per machine.
2. On the turtle, run `miner export on` once for automatic snapshots after unloading. Run `miner export` to write immediately or retry after a missed transfer. Wait for **Map written** before removing the disk. `miner export off` disables automatic export.
3. Attach a drive and monitor to the computer. Run `miner watch` and insert the disk. The computer checks every three seconds. Return the floppy to the turtle drive after import. A shared drive visible to both can stay in place. The watcher occupies its terminal, so use a separate computer or a separate tab on an advanced computer if the sorter is running.
4. Use `miner display` for a single redraw or `miner display -10` for a horizontal slice at Y=-10. The watcher also accepts a Y level. With space available, the receiver keeps the latest snapshot in `/ct-last-map.txt` for viewing after disk removal. A terminal works without a monitor. On the turtle use `miner map` or `miner map -10` to view local history.

The map shows the last upload. **T** marks the turtle, **D** the dock, **.** visited columns and **\*** mined ore locations. The turtle symbol takes precedence at the dock. North is up in chunk mode and forward is up for straight routes. The scale is blocks per character. The all-level view overlays heights. Ore counts refer to recorded block positions, regardless of item drops.

History begins with 1.7 movement. Each export replaces only `ct-map.txt` and uses `ct-map.txt.tmp` during transfer. No programs run from the disk. A missing or full disk leaves history on the turtle. The local `/ct-trail` stops growing near 192 KiB or when free space falls below 64 KiB. Archive it before running `miner map clear` at idle. This clears map history while keeping the navigation checkpoints.

### Turning stairs inside one chunk (Miner 1.6)

Set this up **once**, with the turtle back on its dock block facing the dig direction and the deposit chest behind it. Use the turtle's X Y Z and one of `north`, `east`, `south`, `west`. The optional last number protects the opening of a previous straight staircase from being sealed. Omit it for a fresh site.

~~~text
miner chunk -3753 77 -603 west 32
~~~

Typing `NEW` at the prompt discards the current job, route count and tunnel map. The turtle starts counting the new path from zero and checks the shared steps again as it goes. The old 32-step run remains in the world. The miner can dig obstructions while checking those first steps. Keep builds clear. Use `miner chunk off` and confirm to start over with straight stairs.

1. Run `miner chunk plan 87` for a preview to Y=-10 without moving. Use `miner chunk` alone for the built path.
2. Run `miner stairs 8` to try the first turn. From this dock it descends west six steps to (-3759, 71, -603), then north two to (-3759, 69, -605). It returns to unload.
3. Run `miner test` for a round trip without digging. Run `miner stairs 87` to extend to the full depth. Use `miner resume` after supply stops.

The stair path follows the inner perimeter with a one-block margin for walls. It turns right unless the first corner requires a left turn. The miner tracks depth automatically in this mode. Numeric registration with `miner route 32` is for straight stairs only. The coordinates are manual and there is no GPS correction or chunk loading.

**Horizontal tunnels can leave the chunk.** A mine continues in the direction of arrival at its selected step, with width to the right. Check the direction with `miner route y -10` before choosing dimensions. A standalone `miner tunnel` starts in the original dock direction. Keep the working area loaded.

### Stair clearance (Miner 1.5)

New steps are four blocks high, including automatic extensions to a deeper mining level. Horizontal tunnels still use the height you specify. A job already in progress on an older version keeps its original dimensions until it finishes.

At the original dock, run `miner route show` to check the recorded step count. If necessary, register the actual number of existing steps with `miner route <steps>`. Run `miner raise` to open the fourth row above those steps and patch holes along the new roof and upper sides. Bring up to three filler blocks per step for open areas. Check for structures above the old ceiling first. The turtle stops for obstructions in the lower three rows. It keeps your selected target level and returns to the dock. Repeating the command doesn't raise the roof beyond four blocks.

### Mining at multiple levels

The turtle starts and finishes at the chest. Its starting block is the local origin. It needs no GPS. Verify the actual Y of the **turtle block**, which may differ from the player's Y. Use `miner dock 77` once if your dock is at Y=77. This changes the reference height and clears the level selection. It does not move the turtle or change the physical stair count.

Run `miner route` at the dock. Choose `y` for a signed Overworld coordinate or `d` for a positive vertical drop. The turtle shows its plan. Enter width, height and length and confirm with `y`, or leave width blank to save the selection without digging. The tunnel's bottom row is at the target Y. A new tunnel starts one block beyond the selected landing, not beyond the deepest step.

| From Y=77, in this order | Landing depth | Stair work |
|---|---:|---|
| `miner route y -10 3 3 20` | 87 | With three steps already built, add 84 |
| `miner route y -7 3 3 20` | 84 | Stop three steps early, keeping all 87 |
| `miner route y -13 3 3 20` | 90 | Reuse 87 and add three |

The direct commands with dimensions start immediately. Omit all three dimensions to select a level without movement, then run `miner mine 3 3 20`. A bare number such as `miner route 87` still **registers an already-built staircase**. Use `miner route depth 87` to request a new target. Targets must be below the dock and at or above Y=-64. Bedrock, chunk boundaries and material shortages may prevent reaching a target.

The miner saves each completed step and switches from stairs to tunnelling on the landing. After a supply stop, refill at the dock and use `miner resume`. Travel fuel shown by `miner route show` covers one round trip over completed stairs only. Cutting new steps, repeated unloading, tunnel excavation and the 16-move reserve require more.

The miner leaves intersections with recorded passages open when patching. Watch for openings in floors over descending stairs. Branches separated by three levels with three blocks of height touch directly, with no solid layer between them. Use four levels of separation for a one-block divider. New builds remember completed slices. Older checkpoints can provide only their most recent tunnel.

### Registering and testing existing straight stairs

The dock is the turtle's original block, facing away from the chest. It is the local origin. The second starting point is the bottom of one straight staircase. This uses relative movement without GPS. The turtle checks for the expected chest type behind it, but cannot distinguish two identical docks or detect a wrong step count in an open cave.

1. From the original dock, run `miner route show`. A completed staircase is saved automatically. The miner also imports the most recent completed stair job from an older checkpoint.
2. If the count is missing or incorrect, run `miner route 3` with the actual number of steps, not the Y coordinate. Use `miner route clear` before moving to an unrelated dock. Route changes require an idle miner.
3. Run `miner test` with a level that has already been built. For three steps the turtle travels six moves down and six home, requiring 12 fuel plus the 16-unit reserve. Watch it reach the landing. A blocked step makes it turn back. Clear obstructions manually. A blocked return can require assistance.
4. Run `miner mine 3 3 5` for a short trial. The first tunnel slice is one block beyond the landing at the landing's height. Each unload includes the climb to the chest and each resupply trip follows the same stairs. The travel lane is never excavated on the descent.
5. Run `miner mine 3 3 20` to reach a total of 20 forward blocks from the landing. It revisits the first five. To dig straight from dock height instead, use `miner tunnel 3 3 20`. This keeps the saved stair opening clear where it intersects the tunnel floor. Watch your footing there.

### What gets sealed

The turtle checks the outer floor, side walls and ceiling of the current passage. It patches air, water and lava there with cobblestone or cobbled deepslate. An in-bounds check prevents plugging any planned walkway cell. Neither end gets a cap. A completely exposed four-high stair column costs ten filler blocks. An exposed rectangular slice costs twice the sum of width and height. The miner does not waterproof the open ends, replace waterlogged solids or guarantee a dry passage around flowing liquids.

The miner digs repeated gravel or sand in the way and clears loose falling material immediately above the roof before it can fall back in. That roof check can reach loose blocks above the nominal height. A blocked movement is retried without attacking entities. Bedrock, turtles and several common storage blocks stop the cut. These checks cannot identify every modded machine or player build. Keep all valuables outside the work area.

### Return, unloading and recovery

The miner records the path through a partially finished slice and uses a shorter lane through completed slices. Each outward move must leave enough fuel for the recorded route home plus 16 moves. It uses only coal, charcoal and coal blocks, checking each fuel with the turtle API. It never draws from the deposit chest. Keep the chest's output face accessible and leave room for spoils.

The miner keeps the three fullest stacks of cobblestone and cobbled deepslate combined for patching, including newly mined blocks. Extra stacks go into the chest. For other items, including fuel, it records quantities before departure by item ID and available NBT hash and deposits the net gain. Remove old loot before starting a new trip so it does not count as supplies. A trip already underway on v1 keeps all fuel for its first return. Run `miner version` to check the installed build.

The dock report shows how many items moved and which transfers were blocked. Clear space or adjust filters and run `miner resume` to retry. Use `miner status` to see the job's total deposited count.

When inventory runs low on space, the turtle unloads, goes back to the same work position and continues. A full chest, shortage, repeated stalls or a blocked return can require manual intervention. Sorting is separate. The turtle deposits into the input chest without sending redstone. A fuel reserve cannot keep chunks loaded or bypass a blocked path.

**Recovery without GPS.** Keep the route and dock unchanged and loaded. Checkpoints alternate between `/ct-miner-a` and `/ct-miner-b`. Use a labeled turtle. The program never starts digging automatically on boot. If interrupted during a turn or move, it refuses to guess its pose. Check `miner status`. If uncertain, manually return the turtle to the original dock with the original heading, run `miner reset dock` and type `RESET` to discard the job. The reset command cannot verify real-world coordinates. Do not use it in the mine.

## Redstone chest sorter

Download [sorter.lua](central/sorter.lua) at the central computer's CraftOS prompt. This requires CC HTTP access to raw.githubusercontent.com. Run the command from the directory where you want to keep the program.

~~~text
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/central/sorter.lua sorter.lua
~~~

When upgrading, stop the running program with Ctrl+T and run `move sorter.lua sorter-old.lua` before downloading. Choose another backup filename if that one exists. The Lua file is self-contained. Upgrades preserve `/sorter.cfg`. Rerun setup to replace your input and output assignments.

### Teach and reorganize (v3)

The following example works with an existing `@organic` chest and a miscellaneous `*` chest. Teach changes future routing immediately. Reorg moves existing stock only when you specify `apply`.

~~~text
sorter show
sorter teach minecraft:rotten_flesh @mobdrops
sorter taught
sorter reorg
sorter reorg apply
sorter run
~~~

With no dedicated mob-drop chest, the taught item goes to the wildcard chest. When a new empty chest is available, assign its actual network name using e.g. `sorter output minecraft:chest_5 @mobdrops`. Preview and apply again to move the mob drops out of miscellaneous. Setting an output replaces that chest's previous rules.

- `sorter teach mod:item @group` assigns all stacks of that registry ID, including different data variants, to a group. Repeat to change the teaching. This overrides exact, tag, namespace and automatic rules. When no output has the group, the wildcard is used if present. When assigned storage is full, the remainder stays put.
- `sorter taught` lists the saved dictionary. `sorter forget minecraft:rotten_flesh` restores normal classification. Taught rules survive reboot, upgrades and preset setup.
- Custom groups work too. Use lowercase names such as `@vinery`. Teach items individually and assign the group to an output. Check spelling because a new name creates a separate group.
- Optional automatic groups include `@mobdrops`, `@wood`, `@agriculture`, `@food`, `@utilities`, `@construction`, `@ores`, `@metals`, `@soil` and `@geology`. These recognize common tags and selected IDs. Add them to outputs to split the original broad groups. For example, tools like torches, bowls and chests fall under `@utilities`, while glass falls under `@construction`. Unrecognized modded drops can be taught.

**Reorg scope.** `sorter reorg` and `sorter reorg preview` show proposed transfers among configured outputs. Inputs and unregistered inventories stay untouched. Unmatched stacks and stacks already in any correct overflow partner stay in place. The preview does not reserve space. `sorter reorg apply` scans current contents again and moves items directly between outputs. It checks all configured outputs are present first. It retries blocked transfers after progress, up to one pass per output. Two completely full chests may need you to clear space. No items are deliberately dropped or staged in the input.

Pause other inventory movers while reorganizing. Use storage-only outputs because reorg can extract from any configured output, including a connected machine buffer. A disconnect or interruption during transfers can leave a partial result. Check connections and preview again before resuming. Reorg runs manually only.

### Four double chests and a universal input (v3.1)

For the layout with chests 1 through 4, the explicit command is:

~~~text
sorter setup sophisticatedstorage:chest_0 4 1 2 3
~~~

The four numbers select the vanilla chest suffixes for rocks, minerals, organics and miscellaneous, in that order. Substitute any four distinct connected chest numbers. With no numbers supplied, setup uses 0 for rocks if present, otherwise 4. The other three default to 1, 2 and 3.

| Wired name | Rule | Contents |
|---|---|---|
| `minecraft:chest_0` or `minecraft:chest_4` | `@rocks` | Stone, gravel, dirt, sand and common Create stone |
| `minecraft:chest_1` | `@minerals` | Ores, raw and crushed metals, coal, ingots, nuggets, gems, dusts and plates |
| `minecraft:chest_2` | `@organic` | Logs, planks, plants, seeds, crops and food |
| `minecraft:chest_3` | `*` | Everything else |

1. Leave the Sophisticated Storage input beside the computer. Connect a wired modem to an exposed face of that chest, connect it to the same cable as the outputs and activate the modem. Check its announced name. CC's direct sides and wired peripherals cannot transfer across those two address spaces.
2. Run `sorter setup` or the explicit command above. When only the direct input is available, it previews the contents of `left` without saving routes. With a unique wired candidate it proposes that input. If several match, supply the actual network name. Type `y` only after checking the proposal. Do not assign two names for the same container.
3. Setup keeps the trigger side and replaces all routes. The previous configuration, if present, is backed up to `/sorter-before-setup.cfg` on each confirmed setup. Use `sorter show` to review. Setup never moves items.
4. Deposit a small sample and run `sorter preview`, then `sorter once`. Check the results. Run `sorter run` to wait for redstone on the back by default. A rising signal requests a pass. A held signal does not repeat. The turtle can pulse the line after unloading.

To move the input, use `sorter remove <old-name>` followed by `sorter input <new-name>` if the network name changes. Add a second input with another `sorter input`. To expand a category, use e.g. `sorter output minecraft:chest_4 @rocks` for another wired chest. Do not rerun setup to expand custom routes.

Preset groups recognize item tags and their subgroups, plus selected item IDs. For example, `c:raw_materials/aluminum` counts as minerals. Group overlap resolves in order of minerals, organics, then rocks. Untagged items may land in miscellaneous. To override one, include its exact ID alongside the existing group, e.g. `sorter output minecraft:chest_1 @minerals example:crystal`.

### Alternative two-barrel test without wiring

Start with an unconfigured sorter, a barrel on the left, another on the right and a button or redstone line behind the computer. Put cobblestone and dirt into the left barrel.

~~~text
sorter scan
sorter input left
sorter output right minecraft:cobblestone
sorter preview
sorter once
~~~

Only cobblestone should move. Preview shows routes without moving anything or testing capacity. If direct transfer fails, verify both inventories appear in the scan and try the wired setup below.

Put more cobblestone in the input. Start with the signal low, run `sorter run` and press the button. Each rising edge requests one pass through all inputs. A held signal will not repeat. A pulse during sorting can queue a follow-up pass. Stop with Ctrl+T before editing settings. Run again after a reboot. A turtle can unload into an input barrel and then pulse the line for half a second.

### Expanding the rules

- `sorter scan` refreshes the computer's `/sorter-catalog.txt`, grouped by peripheral type and name. It records live slot count and the first slot's limit. Limits can vary by item and slot.
- `sorter show` lists the current rules stored in `/sorter.cfg`. They persist when replacing the program.
- `sorter trigger top` changes the signal input from the back to the top.
- `sorter input top` registers another source. Use a side free of wiring.
- `sorter output right minecraft:cobblestone minecraft:cobbled_deepslate` replaces that output's rules. Include all wanted rules every time.
- `sorter output bottom #c:ores #c:raw_materials` routes by item tag. Check the tags on the actual drops. A gem may match neither tag.
- `sorter output right create:* immersiveengineering:*` routes by item namespace, independent of the storage mod.
- `sorter output right *` assigns a catch-all for otherwise unmatched items.
- `sorter remove left` forgets a device without moving its contents. Remove before switching roles.

For items without a teaching, priority goes from exact item IDs to explicit tags, namespaces, narrow groups, broad groups and finally catch-all. Equally specific outputs provide overflow in registration order. Updating an output moves it to the end. Blocked items stay in the source. Ordinary `once` and `run` passes only route deposits.

### Wired storage and AE2

Connect wired modems on the computer and containers with networking cable. Activate the container modems. Run `sorter scan`, remove previous side bindings and substitute the actual network names for these examples.

~~~text
sorter remove left
sorter remove right
sorter input minecraft:barrel_0
sorter input minecraft:barrel_1
sorter output minecraft:chest_0 #c:ores #c:raw_materials
sorter output minecraft:chest_1 minecraft:cobblestone minecraft:cobbled_deepslate
sorter preview
~~~

Use either direct sides or a single wired network. Attach each physical inventory once. Avoid exposing both halves of a double chest, multiple vault faces or a controller alongside its member inventories. Keep other extractors off the inputs during sorting.

For Sophisticated Storage and Create vaults, use the detected size and test the exposed face with a small stack. Filters and locks can restrict insertion. For AE2, dedicate an output barrel to an ME Import Bus that pulls from the barrel into the network. The sorter sees the barrel only and does not control ME storage directly.

[CC inventory API](https://tweaked.cc/generic_peripheral/inventory.html) · [Peripheral discovery](https://tweaked.cc/module/peripheral.html)

## Project files

- `central/` holds the base computer's programs.
- `turtle/` holds the main turtle's programs.
### Optional diagnostics

On the central computer, download and run the adjacent device check.

~~~text
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/central/dock.lua dock.lua
dock
~~~

On the turtle, check fuel, upgrades and free slots.

~~~text
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/turtle/check.lua check.lua
check
~~~
