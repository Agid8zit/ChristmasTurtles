# Central orders | Workshop 1.7

See [wired mining operations](SCOUT.md#wired-mining-operations) for per-machine downloads, the bay test, worker recall, dispatch by site or XYZ, return fuel and loot sorting. Run `orders fleet` from the Central shell for status.

Central #0 takes orders on the 2x2 advanced touchscreen or in CraftOS. Crafting #5 maintains a queue, picks a docked turtle and coordinates with Storage #4. Each turtle runs its own Crafty planner against current stock. Central can go offline once #5 accepts a request. SCADA, the miners and the FOBs are independent.

## Adding Mining to an existing 1.4 installation

Update orders.lua on Central #0 only. Stop the old dashboard in its own tab with Ctrl+T and run `bg orders` after replacing it. Keep the recipe book. Crafting #5, Storage #4 and Crafty can keep running. Install scout.lua on Mining #6 and Scout #1. See [Scout setup and recovery](SCOUT.md).

Central sends kit checks and launch requests only to Mining #6, which directs the selected Scout at the wired launch dock. Feedback follows the same path in reverse. Run `scout base 15` on #6 and `scout serve` on #1. Use **Orders > Mining** on #0. Confirm the displayed launch geometry before choosing the modem Y, checking the kit and confirming a launch. A checked request expires after a minute. The confirm button expires after seven seconds. The Mining panel works independently of the crafting controller. Tap the Scout row to cycle through registered Scouts. A stored Scout shows its chest and slot. See [check-ins](SCOUT.md#scout-check-ins) for label requirements. These IDs are routing checks on a trusted network.

## Install on the wired network

Keep all machines loaded. Use a trusted network. Rednet IDs are routing checks, not authentication. Stop earlier copies with Ctrl+T while idle. Install under these new filenames once. For an update, back up an existing destination before downloading. Keep the configuration and job files.

**Upgrading the crafting system from before 1.4**

Wait for the queue and every active order to finish. Stop the dashboard, controller, sorter and workers with Ctrl+T in their respective tabs. On #0 and #5, rename orders.lua to an unused backup such as orders-old.lua. Then use the commands below. Keep the configuration, state files and existing /workshop.ct.

**Storage #4** needs the existing /sorter.cfg with the correct chest names and taught rules. Run one sorter. Check the assignments before starting.

~~~text
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/central/sorter.lua sorter34.lua
sorter34 show
sorter34 managed relay
~~~

Use `sorter34 managed relay redstone_relay_0` with the actual relay name if there are several. Use `sorter34 managed` for the local trigger alone. Managed mode still sorts on the configured rising edges. Old `run relay` mode works standalone and cannot grant a crafting hold. Do not run a second sorter, manual transfer, reorg or other crafter during a job.

**Crafting #5** needs a wired modem on any side. Keep this program running.

~~~text
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/central/orders.lua orders.lua
orders
~~~

**Each crafting turtle** needs a crafting table upgrade and an empty inventory. Enable sharing on its own back modem. Workers need the main chests, sophisticatedstorage:chest_0 for ingredients and sophisticatedstorage:chest_2 for delivery. Use the turtle's CraftOS computer ID for assignment. Its shared inventory name such as turtle_0 is separate.

~~~text
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/turtle/crafty.lua crafty11.lua
crafty11 sync
crafty11 dock scan
crafty11 worker
~~~

Run `crafty11 sync` once per turtle for local search, planning and grid verification. See [Crafty](CRAFTY.md) for disk space and usage. Update both #0 and #5 to Workshop 1.4 and each worker to Crafty 0.11. Storage #4 needs no change. Reuse the existing workshop.ct files.

For a worker with a dedicated wired furnace, check `crafty11 furnace scan`, select a furnace if needed with `crafty11 furnace use 0` and run `crafty11 worker furnace` instead. That worker can smelt prerequisites and offers glass, stone, drykelp, charcoal and supported ingots. Keep the furnace empty and clear of hoppers. Use the same worker mode after a restart.

**Central #0** needs the joined advanced monitor. The dashboard runs in a background tab, leaving the terminal available.

~~~text
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/central/orders.lua orders.lua
bg orders
orders status
~~~

With multiple monitors, choose one with `bg orders screen monitor_0` using its actual peripheral name. Run `orders` in the foreground to diagnose display problems. The screen uses text scale 0.5 and needs at least 26x17 characters.

## Recipe book on Central #0

If you already have /workshop.ct, keep it. On a fresh install download it on #0 before starting the screen.

~~~text
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/central/workshop.ct /workshop.ct
~~~

Allow about 710 KB free on Central for the program and catalog. The other four tabs work without the catalog.

1. On the Orders home screen choose **Craft**. The **Craft** tab opens the browser directly. **Mining** opens the wired FOB controls through Mining #6. **Storage** opens the pickup and deposit controls. **0 Vanilla** is first. The remaining 117 recipe namespaces are alphabetical. Tap a mod, or use **All** to search across mods. Use the arrows by the selected name to change mods. **Mods** returns to the index.
2. Tap **Search** to open a touch keyboard. Search the index for an item, a mod name or an exact mod number. Inside a mod, type a recipe ID, item name or Crafty key. Spaces and underscores are interchangeable. **Clear** removes the filter, **Done** hides the keyboard. Changing mods clears the filter.
3. For physical typing, focus the Orders tab on Central and tap Search. Type or paste, use Backspace and press Enter. From a separate shell tab on Central, `orders find mechanical press` searches the selected mod or all mods from the index. Run `orders find` alone to clear. The dashboard must be running on that same computer.
4. Tap a recipe to see its ID, output count, shape and numbered ingredients. Read shaped slots across each row. A dash marks an empty slot. Tap any occupied slot to inspect all item alternatives. Special recipes can have dynamic results or incomplete details.
5. A green **+** marks a recipe eligible for planning. Tap the recipe, then **Plan x1** to check one batch without moving anything or **Craft >** to choose batches and a worker. On the order form tap Plan for a revised check. Tap Make and CONFIRM to start production. Use Queue or `orders report` on #0 to inspect the result. A plan checks stock but cannot test server acceptance without loading the grid.

Search **charcoal** or **iron ingot** on the initial Craft screen. Choose the **[Furnace]** result to smelt from available inputs. Choose a separate grid row for a specific conversion like unpacking a block. Furnace rows require an online turtle running `crafty11 worker furnace`. They disappear after the controller expires the last capable worker. Check the furnace connection with `crafty11 furnace scan` before starting the worker. For a mixed crew, select a furnace worker for grid jobs that may need smelted ingredients.

The bundled snapshot has 9,518 records. The snapshot enables 8,218 candidates, including 43 local Crafty shortcuts. The other 8,175 use a temporary recipe sent through #5 to Crafty 0.11. They have ordinary crafting serializers and no recorded alternative-output overlap in this dump. This filter does not guarantee a successful craft. Special, ambiguous and other excluded recipes stay visible as references. Connected turtles add furnace operations and remaining manual recipes, including sticks and cogwheels, directly to Craft. Those two have possible overlaps. Test unfamiliar recipes one batch at a time.

For book grids, the worker selects available item alternatives and can produce prerequisites from its local recipe set. It does not recursively search the whole book. Each position uses one material across the requested batches. The worker skips tagged stacks for book grids, checks the expected output and stops if the turtle has leftovers. Check the turtle before retrying recipes with buckets, tools or other returned containers.

For a changed catalog, rebuild with `python tools/workshop.py` from the repository. Run `python tools/grid_mask.py` against the corresponding loaded snapshot and possible-conflicts.csv and replace the generated bookCheck,gridMask line in central/orders.lua. A mismatched snapshot disables direct grid orders while browsing remains available.

## Pickup and deposits at Central

The chest in front of Central must be shared as `sophisticatedstorage:chest_2` on the same wired network as #4 and each Crafty turtle. Check with `sorter34 scan` and `crafty11 dock scan`. Keep it out of the sorter's input and output lists. If previously assigned, run `sorter34 remove sophisticatedstorage:chest_2` once. The miner still uses chest_0.

Use **Store** on Central. **Stock** totals items in the configured sorter outputs and inputs. Search, select an item, choose a quantity in individual items and confirm Retrieve. **Pickup** lists the contents of chest_2. Select a type to deposit all of that type or choose Deposit ALL to sort the entire contents, including any uncollected orders. Both touchscreen operations require confirmation. Tap Refresh after transfers or manual changes.

The terminal commands on #0 act immediately. Examples follow.

~~~text
orders stock iron
orders get minecraft:iron_ingot 32
orders pickup
orders deposit minecraft:cobblestone
orders deposit
~~~

The final command sorts everything in the pickup chest using the existing rules and overflow routes. Unmatched or blocked items stay there. Stock reads and transfers may be busy while the sorter or a craft holds storage. Retry after completion. Insufficient stock or multiple NBT variants block a withdrawal. If space runs out, check the delivered count and request only the remainder. Leave the chest alone during transfers. After a timeout inspect the chest before trying again. Keep /ct-counter-last on #4 to reject duplicate transfer requests.

## First order

Allow several seconds for registration. Check Crew for Storage Ready and a Ready turtle. Choose Craft and search for andesite alloy. Select the recipe and tap Plan x1. Check Queue for the result. For a detailed report, run `orders report` on Central. A plan never moves items or reserves stock. Make followed by CONFIRM within seven seconds starts a new order and rechecks stock. The Worker button cycles through Auto and available IDs.

The equivalent terminal commands on #0 are below. Wait for the plan to finish before deciding whether to make the item.

~~~text
orders plan alloy 1
orders status
orders report
~~~

~~~text
orders make alloy 1
~~~

- `orders list` shows Crafty recipe keys and output per batch. Counts are **batches**, from 1 to 999. Terminal commands use Crafty shortcut keys. Select other supported grid recipes from the touchscreen.
- `orders make shaft 2 9` assigns two batches (16 shafts) to CraftOS turtle #9, if present. Omit the last number for automatic rotation. A busy or unavailable target can leave a job waiting while another eligible job runs.
- `orders make charcoal 8` needs a furnace worker. Furnace-enabled workers can also handle ordinary recipes. Pin an order to a furnace worker when you want automatic smelting of missing ingredients.
- `orders cancel 3` removes waiting order #3. Active jobs stay assigned to their worker. `orders report 3` shows the tail of its report if it is among the last six completed attempts.

## Coordination and recovery

The controller accepts up to 20 waiting jobs. It starts one at a time on this shared inventory network. Storage finishes any current sort before granting a hold. Miner pulses during a hold coalesce into one pass after release. Finished worker orders go to chest_2. Intermediate ingredients, spare components and ignition fuel stay in the working network. The automatic sorter leaves pickup alone. A long furnace run can delay unloading, so watch input capacity.

- **Offline** means check wired connections, programs and loaded chunks. #5 waits for #4 in managed mode. A crew entry can go quiet during a long operation. Check the turtle before assuming a stall.
- **Holding** waits for #4. **Assigned** waits for the selected turtle. **Releasing** waits for Storage to confirm the hold is clear. Restart missing programs on their original computers. A lost reply must never trigger a replacement order on another turtle.
- **Stopped** can mean some prerequisites already finished. Read the report and count stock before retrying. An interrupted worker with an unfinished ticket requires inspection of the turtle, output and furnace. Only after inspection run `crafty worker reviewed` and restart the worker. This reports the old job as stopped. It never repeats that job.
- Keep /ct-orders on #5, /ct-sort-gate on #4 and /ct-craft-ticket on each turtle together with their original computer IDs. They prevent replay and preserve holds. An interrupted .tmp write requires inspection. Do not clear state or swap worker IDs to force a retry. If hardware is lost during an assignment, stop production and reconcile the order manually.

See [automatic startup](startup/README.md) for local controller and turtle startup scripts. The touchscreen does not dispatch miners.
