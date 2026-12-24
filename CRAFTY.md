# Crafty 0.11.1 | Academy workshop

The first student makes supplies for [Scout](SCOUT.md) and [Rig](RIG.md). Run orders at the turtle. Choose the wired dock or the original two-chest bench. Neither needs GPS or movement fuel.

For Central #0, Storage #4, Crafting #5 and multiple docked workers, see [Central crafting](ORDERS.md). The commands below remain available for standalone use.

## Set up Copper

1. Use a separate turtle with a crafting table upgrade. For a blank turtle with a free left side, put one crafting table in slot 1 and enter the following at the CraftOS prompt.

~~~text
lua
turtle.select(1)
turtle.equipLeft()
exit()
~~~

2. Empty all 16 slots. At the dock, enable sharing on the wired modem behind Crafty. For the standalone bench, face the turtle toward an ingredient chest and put the output chest underneath.
3. Install the worker. The label is optional. If upgrading, first run `mv crafty.lua crafty-old.lua` with an unused backup name.

~~~text
label set Copper
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/turtle/crafty.lua crafty.lua
crafty list
crafty plan cable 2
~~~

## Central's recipe book on the turtle

Run `crafty sync` once to download Central's exact snapshot to `/workshop.ct`. Allow about 660 KB free after installing the script. Sync verifies the checksum and reuses a matching file. If a different book exists, move it to an unused backup name first. You can also copy Central's file to the same path on the turtle. Search works offline after installation.

~~~text
crafty sync
crafty book
crafty find crafting_table
crafty book minecraft:crafting_table
crafty dock plan minecraft:crafting_table 1
crafty dock make minecraft:crafting_table 1
~~~

Search lists recipe IDs with + for enabled and - for reference. Use the full recipe ID for an exact match. An output ID also works if it identifies a single recipe and does not name a different recipe. Book details number the grid from 1 to 9 by row and show the first ingredient choice plus the number of alternatives. Plans choose ingredients from current stock. Quantities are batches.

The dock and furnace commands use Central's grid filter and matching shortcuts. Short names such as `barrel` keep their old behavior. Automatic prerequisites still use the built-in producers and supported furnace recipes. Supply other ingredients or plan them as separate orders. Keep manual transfers separate from managed jobs.

Run `crafty worker furnace` to resume managed service with the furnace, or `crafty worker` without it. With the book installed, the worker checks incoming grids against enabled local recipes before pulling ingredients. Without the file, the worker can still use grids supplied by Central.

## Shared miner dock

In worker mode, Central can send a single book recipe grid or a local recipe key. Completed orders go to `sophisticatedstorage:chest_2` in front of Central. Keep `sophisticatedstorage:chest_0` available for intermediate results and furnace fuel. Manual dock and furnace jobs also deliver finished goods to chest_2 by default. If it is offline, Crafty stops before taking ingredients. To send an order to the mining input explicitly, use `crafty dock make alloy 1 sophisticatedstorage:chest_0`.

~~~text
crafty dock scan
crafty dock plan alloy 1
crafty dock make alloy 1
~~~

The first two commands only read the network. Verify the back modem reports a turtle name and the display shows chest_0 for work and chest_2 for delivery. One alloy uses two andesite and two iron nuggets. Leave room for the result. Run the last command when ready.

The dock searches every numbered `minecraft:chest_N` and `sophisticatedstorage:chest_N` on the back network, except Central's pickup chest `sophisticatedstorage:chest_2` and Scout's FOB kit `minecraft:chest_15`. It can use earlier results from the working chest for the next order. Keep reserved supplies outside these chests. Other turtles and machines are skipped. No central program or Rednet listener is needed. The modem name is read each run. Chests push ingredients into the grid and the output chest pulls from slot 16.

To change the destination for one order, include the batch count and chest name, for example `crafty dock plan shaft 1 minecraft:chest_6` followed by `crafty dock make shaft 1 minecraft:chest_6`. Without a matching output chest the job stops. Keep the sorter idle during transfers. If stock changes, a recipe fails or the output fills, inspect the turtle and destination before retrying. Clear any remaining items manually.

## Planning prerequisites

~~~text
crafty dock plan gearbox 1
crafty dock plan deployer 1
crafty gaps
~~~

The dock plans each order against a snapshot of connected chests. It reserves existing components first, then works out the missing batches, sharing spare outputs across steps. The requested final quantity is always newly crafted. Only the wired dock performs this planning.

For one gearbox with no intermediate stock, supply an andesite casing, four matching planks, four andesite and one iron ingot. Crafty can turn the ingot into nine nuggets, make two alloys, make eight shafts, make four cogs and assemble the gearbox. Five nuggets and four shafts remain. Run `crafty dock make gearbox 1` to execute a fresh plan.

* **Supply** means a basic material is missing. The plan totals shortages across branches and shows which steps need it.
* **No pattern** means Crafty has no registered way to produce that item. Check the pack recipe or supply it directly. `crafty gaps` lists such inputs across the entire recipe book with the names of recipes that use them. It does not inspect chest stock.
* **Processing instructions** identify known manual or machinery steps. Supply the finished item to continue. Crafty can now assemble an electron tube from polished rose quartz and an iron sheet.

If prerequisites are missing at planning time, nothing moves. Leave room in the output chest for intermediate products and keep the sorter idle. Execution rechecks stock between batches. If interrupted, inspect the turtle and chest before ordering the outstanding quantity. Completed steps stay in storage.

Iron is the default for alloy. Use `crafty dock make zincalloy` explicitly to spend zinc instead. Both nugget recipes can use ingots. For each new recipe, add a grid and output to the Lua recipe table and assign any new ingredient symbols in the items table. The planner indexes outputs automatically. Choose one preferred producer for alternate recipes.

Simulated tests covered mixed stocks, multi-step gearbox and deployer assembly, shared iron shortages, blocked delivery and missing patterns. The recursive planner still needs in-game testing.

## Workshop supplies

Clutter No More 3.1.6 overrides the Minecraft barrel recipe in `data/clutternomore/recipe_fixes/minecraft/barrel.json`. Place a wooden trapdoor at the top center, leave the middle empty and fill the seven remaining positions with planks. The standalone bench needs both components supplied.

Run `crafty dock plan barrel 1` then `crafty dock make barrel 1`. The dock can use stocked wooden trapdoors or make missing pairs. Starting with matching vanilla planks alone, one barrel costs 13 planks and leaves a spare trapdoor. Two barrels cost 20 planks. Three cost 33 and leave one spare. Crafty selects one vanilla wood type for the body and one for the trapdoors. Slabs and stairs remain stock-only ingredients for other recipes.

| Recipe | One batch uses | Produces |
|---|---|---|
| barrel | 7 planks and 1 wooden trapdoor | 1 Minecraft barrel |
| trapdoor | 6 matching vanilla planks | 2 wooden trapdoors |
| sticks | 2 matching planks | 4 sticks |
| panes | 6 plain glass blocks | 16 glass panes |
| kelp | 1 dried kelp block | 9 dried kelp |
| furnace | 8 cobblestone | 1 furnace |

Wired wrench and computer orders make missing sticks and panes automatically. Belt and andesite funnel orders use loose dried kelp first, then unpack blocks. Try `crafty dock plan belt 2`. With one loose piece and one dried kelp block, the order needs two more pieces. Cook two raw kelp in a furnace or smoker and put the results in network storage. The blocked plan leaves the block intact.

Use `crafty dock make furnace` to craft the furnace block. Standard dock orders leave existing machines alone. Use furnace mode below to include smelting.

## Wired furnace trial

Use one dedicated vanilla furnace with a sharing modem on Crafty's back network. Keep all three slots empty, turn off hoppers and sorting, and leave room in the output chest. Keep the area loaded.

~~~text
crafty furnace scan
~~~

The scan lists each distinct vanilla furnace on the back network and its visible slots. One matching furnace is selected automatically. With several, choose the intended furnace by the number after the underscore. For minecraft:furnace_0 run `crafty furnace use 0`. The choice persists in /crafty-furnace.txt. If it goes offline Crafty waits for a new selection. Use `crafty furnace use auto` to clear the saved choice.

With zero matches check the furnace modem, sharing and cable. A material plan can still show requirements. Smelting needs a selected furnace with three visible slots. The scan cannot prove that the server permits transfers. The first live order tests input slot 1, fuel slot 2 and output slot 3.

Put normal sand and coal or charcoal in network storage. Leave Crafty empty. Run the plan first, then make one glass block.

~~~text
crafty furnace plan glass 1
crafty furnace make glass 1
~~~

Check for one glass block in Central's pickup chest. Crafty reserves one coal or charcoal for each group of up to eight items per smelting step. Small orders can waste burn time. It tries to return any unused fuel item to storage. Smelting runs in the furnace while Crafty waits.

| Command | Operation |
|---|---|
| `crafty furnace make stone 8` | Smelt eight cobblestone into stone |
| `crafty furnace make drykelp 8` | Cook eight raw kelp |
| `crafty furnace plan panes` | Check glass stock, sand and fuel for 16 panes |
| `crafty furnace make belt` | Use dried kelp, unpack blocks, then cook any remainder before crafting |

Only furnace mode adds smelting to the planner. If progress stalls for 45 polls, the output fills, or a transfer fails, check the furnace, turtle and destination before retrying. The furnace can continue burning after Crafty stops. Clear any remaining slots manually. Furnace behavior has been tested with simulated inventories and needs multiplayer verification.

## Ingot orders

Use **Craft** on Central and search for the ingot. Select the **[Furnace]** row. For iron, the terminal equivalents are `orders plan ironingot 8` on Central and `crafty furnace plan ironingot 8` at an idle turtle. Replace plan with make to produce eight new ingots. Finished items go to chest_2. For other recipes the furnace worker first consumes stocked ingots and smelts missing quantities into chest_0 for the next step.

Use the metal name followed by ingot for iron, copper, gold, zinc, platinum, aluminum, lead, nickel, silver and uranium. Crafty checks raw materials, then supported crushed materials, then ore and deepslate ore. Gold also accepts nether gold ore. Each input type gets its own fuel budget. The five Immersive Engineering routes use that mod's raw material and ore IDs. These static routes need an in-game check for modpack overrides. Plan checks supplies. Crafty stops if the furnace returns an unexpected output.

## Starting with no fuel

Leave the selected furnace empty and put ten ordinary oak logs in network storage. Keep two output slots free. Run the plan first. It reads stock without moving items.

~~~text
crafty furnace plan charcoal 8
crafty furnace make charcoal 8
~~~

With no coal or charcoal, Crafty burns one log to cook a second, delivers the first charcoal to storage and uses it to cook eight more logs. Eight charcoal remain. With a coal or charcoal already available, the same order uses one existing fuel and eight logs. Omitting the number on a charcoal order defaults to eight. Larger orders may reinvest fresh charcoal to reach the requested output.

Furnace orders also make fuel automatically when supplies fall short. For example, with no fuel, ten logs and one sand, `crafty furnace make glass 1` should leave one glass and seven charcoal. Standard dock orders never burn logs.

Crafty can draw plain oak, spruce, birch, jungle, acacia, dark oak, mangrove and cherry logs from any eligible network chest. Reserve building timber outside those chests. Each furnace input batch needs one species, which may span multiple stacks. Modded logs, stripped logs, wood blocks and planks are excluded. No fuel loop runs in the background.

## Create starter workshop

Gather 10 andesite, 10 iron nuggets, 8 matching planks, 2 stripped logs and 1 iron block. Bring water for the wheel. If starting from ingots, use `crafty make nuggets 2` and `crafty make ironblock` with 11 iron ingots. Keep the eight spare nuggets.

Move finished components from below to the front as needed. Load one job at a time. Excess materials are fine.

| Order | Load in front | Collect below |
|---|---|---|
| `crafty make alloy 5` | 10 andesite and 10 iron nuggets | 5 andesite alloy |
| `crafty make shaft` | 2 alloy | 8 shafts |
| `crafty make wheel` | 1 shaft and 8 matching planks | 1 water wheel |

Place the two stripped logs, use one andesite alloy on each and mine both andesite casings. Reserve the last alloy for the depot. Run `crafty plan casing` for a reminder.

| Order | Load in front | Collect below |
|---|---|---|
| `crafty make press` | 1 shaft, 1 andesite casing and 1 iron block | 1 mechanical press |
| `crafty make depot` | 1 alloy and 1 andesite casing | 1 depot |

Connect the water wheel to the press with the remaining shafts. Leave one empty block between the press and the depot below it. Place iron ingots on the depot to press sheets.

## Create recipe names

Use `crafty plan deployer` to see the final grid or `crafty dock plan deployer` for the full chain. Standard Create item names such as `mechanical_press` also work. New shortcuts include `tube` and `zincnuggets`.

* Materials and power include `alloy`, `zincalloy`, `shaft`, `crank`, `wheel` and `largewheel`.
* Transmission includes `cog`, `largecog`, `gearbox`, `vertical`, `belt`, `clutch` and `gearshift`.
* Processing includes `press`, `depot`, `millstone`, `basin`, `whisk`, `mixer`, `propeller` and `fan`.
* Automation includes `chute`, `funnel`, `pipe`, `pump`, `drill`, `saw`, `hand`, `deployer` and `wrench`.

Use one type of planks per order. Crafty chooses the most plentiful item ending in `_planks`. If a modded plank fails validation, use ordinary vanilla planks.

Create grid recipes checked against Create 6.0.10. The five starter orders passed simulated inventory tests. Multiplayer recipe changes and actual machinery still need an in-game test.

## Networking practical

Put 64 regular stone and 64 redstone dust in the front chest. Run `crafty make cable 2`. Check for 12 cable below, 56 stone and 62 dust in front, and an empty turtle. Next run `crafty make cable 15`. It should report a shortage of four stone without pulling anything.

Orders count **recipe batches**. Omit the number for one batch. Use `crafty plan <recipe> [batches]` for exact item IDs and quantities. Orders of 1 to 999 batches run in groups of at most 64 finished items.

| Recipe | Ingredients per batch | Output |
|---|---|---|
| cable | 4 stone, 1 redstone dust | 6 networking cables |
| modem | 8 stone, 1 redstone dust | 1 wired modem |
| full | 1 wired modem | 1 full-block wired modem |
| drive | 7 stone, 2 redstone dust | 1 disk drive |
| computer | 7 stone, 1 redstone dust, 1 clear glass pane | 1 normal computer |
| relay | 4 stone, 4 redstone dust, 1 wired modem | 1 redstone relay |
| battery | 1 precision mechanism, 1 brass casing, 2 iron sheets, 1 redstone dust | 8 Create Connected kinetic batteries |

## Recovery

Use a small ingredient chest for the current job. Full stacks are fine. The turtle takes stacks in chest order and uses seven spare slots to hold surplus or unrelated stacks. If these fill before it finds everything, it tries to return the ingredients. Remove unrelated stacks and retry. Chest slot order can change.

Crafty checks the grid with [turtle.craft(0)](https://tweaked.cc/module/turtle.html#v:craft) before consuming materials. Server recipe overrides may still change the result. If output is blocked, leave the turtle in place, collect any finished items from its inventory and count what reached the chest. After any interruption, manually clear remaining slots and order only the outstanding batches. There is no saved job or automatic restart.

Recipe patterns and yields checked against installed mod files. Cable orders, shortages, surplus, blocked delivery, rejected recipes and a full buffer tested with simulated inventories in Cobalt. In-game testing pending.
