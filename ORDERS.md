# Central crafting | Workshop 1.0

Central #0 takes orders on the 2x2 advanced touchscreen or in CraftOS. Crafting #5 maintains a queue, picks a docked turtle and coordinates with Storage #4. Each turtle runs its own Crafty planner against current stock. Central can go offline once #5 accepts a request. SCADA, the miners and the FOBs are independent.

## Install on the wired network

Keep all machines loaded. Use a trusted network. Rednet IDs are routing checks, not authentication. Stop earlier copies with Ctrl+T while idle. Install under these new filenames once. For an update, back up an existing destination before downloading. Keep the configuration and job files.

**Storage #4** needs the existing /sorter.cfg with the correct chest names and taught rules. Run one sorter. Check the assignments before starting.

~~~text
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/central/sorter.lua sorter33.lua
sorter33 show
sorter33 managed relay
~~~

Use `sorter33 managed relay redstone_relay_0` with the actual relay name if there are several. Use `sorter33 managed` for the local trigger alone. Managed mode still sorts on the configured rising edges. Old `run relay` mode works standalone and cannot grant a crafting hold. Do not run a second sorter, manual transfer, reorg or other crafter during a job.

**Crafting #5** needs a wired modem on any side. Keep this program running.

~~~text
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/central/orders.lua orders.lua
orders
~~~

**Each crafting turtle** needs a crafting table upgrade and an empty inventory. Enable sharing on its own back modem. All workers must see the main chests and sophisticatedstorage:chest_0. Use the turtle's CraftOS computer ID for assignment. Its shared inventory name such as turtle_0 is separate.

~~~text
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/turtle/crafty.lua crafty07.lua
crafty07 dock scan
crafty07 worker
~~~

For a worker with a dedicated wired furnace, check `crafty07 furnace scan`, select a furnace if needed with `crafty07 furnace use 0` and run `crafty07 worker furnace` instead. That worker can smelt prerequisites and offers glass, stone, drykelp and charcoal. Keep the furnace empty and clear of hoppers. Use the same worker mode after a restart.

**Central #0** needs the joined advanced monitor. The dashboard runs in a background tab, leaving the terminal available.

~~~text
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/central/orders.lua orders.lua
bg orders
orders status
~~~

With multiple monitors, choose one with `bg orders screen monitor_0` using its actual peripheral name. Run `orders` in the foreground to diagnose display problems. The screen uses text scale 0.5 and needs at least 26x17 characters.

## First order

Allow several seconds for registration. Check Crew for Storage Ready and a Ready turtle. Select alloy, leave the batch count at one and tap Plan. Check Queue for the result. For a detailed report, run `orders report` on Central. A plan never moves items or reserves stock. Make followed by CONFIRM within seven seconds starts a new order and rechecks stock. The Worker button cycles through Auto and available IDs.

The equivalent terminal commands on #0 are below. Wait for the plan to finish before deciding whether to make the item.

~~~text
orders plan alloy 1
orders status
orders report
~~~

~~~text
orders make alloy 1
~~~

- `orders list` shows Crafty recipe keys and output per batch. Counts are **batches**, from 1 to 999. The initial remote catalog is Crafty's curated recipes. The raw compendium and ambiguous grids are not deployed.
- `orders make shaft 2 9` assigns two batches (16 shafts) to CraftOS turtle #9, if present. Omit the last number for automatic rotation. A busy or unavailable target can leave a job waiting while another eligible job runs.
- `orders make charcoal 8` needs a furnace worker. Furnace-enabled workers can also handle ordinary recipes. Pin an order to a furnace worker when you want automatic smelting of missing ingredients.
- `orders cancel 3` removes waiting order #3. Active jobs stay assigned to their worker. `orders report 3` shows the tail of its report if it is among the last six completed attempts.

## Coordination and recovery

The controller accepts up to 20 waiting jobs. It starts one at a time on this shared inventory network. Storage finishes any current sort before granting a hold. Miner pulses during a hold coalesce into one pass after release. A finished craft goes into the existing sorter input. Without a pending pulse it stays there until the next sort. A long furnace run can delay unloading, so watch input capacity.

- **Offline** means check wired connections, programs and loaded chunks. #5 waits for #4 in managed mode. A crew entry can go quiet during a long operation. Check the turtle before assuming a stall.
- **Holding** waits for #4. **Assigned** waits for the selected turtle. **Releasing** waits for Storage to confirm the hold is clear. Restart missing programs on their original computers. A lost reply must never trigger a replacement order on another turtle.
- **Stopped** can mean some prerequisites already finished. Read the report and count stock before retrying. An interrupted worker with an unfinished ticket requires inspection of the turtle, output and furnace. Only after inspection run `crafty07 worker reviewed` and restart the worker. This reports the old job as stopped. It never repeats that job.
- Keep /ct-orders on #5, /ct-sort-gate on #4 and /ct-craft-ticket on each turtle together with their original computer IDs. They prevent replay and preserve holds. An interrupted .tmp write requires inspection. Do not clear state or swap worker IDs to force a retry. If hardware is lost during an assignment, stop production and reconcile the order manually.

No startup files are installed. Restart the respective commands after reboot. The touchscreen reports orders and workers only. It does not dispatch miners.
