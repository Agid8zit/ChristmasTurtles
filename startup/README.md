# Automatic startup

Each machine runs its own local files. No downloads happen at boot. Install while idle, in the root directory. Use `cd /` first. If `startup` is absent, create it with `mkdir startup`. If it is already a directory, keep the other files in it. If it is a regular file or there is another hook for the same role, check that startup before adding a second service. A disk with its own startup can take priority over local startup.

Download only the file for the machine you are using. On an advanced computer, the controller opens in its own tab and leaves the shell available. On a standard computer the program runs in the foreground. Ctrl+T in the service tab stops it until the next boot. To disable automatic startup, move just that role's file out of /startup. Keep backups outside that directory because CraftOS runs every startup script.

## Controllers

### Central #0

```shell
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/startup/central.lua startup/central.lua
```

Starts /orders.lua in a tab after the wired modem and advanced monitor appear. For the first minute after the modem connects, it tries to power up visible computers #4, #5 and #6 once each. Each needs its own startup file. The monitor may come online later.

### Storage #4

```shell
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/startup/storage.lua startup/storage.lua
```

Runs `sorter managed relay`. With multiple relays, edit /startup/storage.lua and set relayName to the quoted storage relay name. With no relay set relay=false. The default waits for exactly one relay.

### Crafting #5

```shell
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/startup/crafting.lua startup/crafting.lua
```

Starts `orders` when wired. Keep the existing queue and storage gate.

### Mining #6

```shell
delete scout.lua
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/turtle/scout.lua scout.lua
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/startup/mining.lua startup/mining.lua
```

Runs `scout base 15` after the modem and chest are visible. Scout 0.12 checks for registered attendants and any worker assigned to a saved operation during the first minute of the listener. It tries to power up each visible ID once. This requires modem sharing and loaded chunks.

## Turtles

### Crafty

```shell
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/startup/crafty.lua startup/crafty.lua
```

Waits for the shared wired modem behind the crafting turtle and runs `crafty worker furnace`. The normal interrupted-order checks still apply. Inspect inventory and the furnace before using `crafty worker reviewed` if asked.

### Attendant and mining worker

Use the following on each idle turtle. Skip the delete for a first installation. Update a stored worker when it is next placed and idle. Leave the controller idle during manual placement. Keep all checkpoint files.

```shell
delete fob.lua
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/turtle/fob.lua fob.lua
```

Run `fob install attendant` on the stationary pickaxe turtle above the modem. Run `fob install worker` on the mining turtle. Both use the existing ID-specific /startup/ct_fob.lua hook. Only install one role per turtle. No separate startup download is needed. Use Ctrl+T if the worker boots away from the bay and you need its local shell. The surface launch command `scout serve` stays manual.

## First reboot and recovery

Reboot each updated idle machine once, with Central last. Confirm Storage and Crafting appear on Central, check the Crew page for Crafty, and use `orders fleet` plus the Mining page for the last operation and current FOB. A past result is not a new order. Computers must be powered up and loaded. A turtle item in chest 15 cannot boot.

FOB 0.3 waits for modem sharing and reopens Rednet after reconnecting. Workers keep listening after a successful unload if collection fails. A worker confirms a matching completed ticket only while all 16 slots are empty. Mining can request a fresh bay verification and pickup for a saved operation with that confirmation and a live attendant. An attendant that already shipped the worker can report its saved receipt after a reboot. Neither path repeats the mining order.

If a turtle stops during movement or crafting, inspect it before clearing anything. A worker with an interrupted ticket will stop at the shell. After confirming its position at the intended bay, reconciling cargo, and checking `orders fleet`, run `fob reviewed` then `fob worker`. This retires the worker ticket only. Preserve Miner checkpoints. For an unresolved controller operation see [recovery instructions](../SCOUT.md#recovery). Automatic startup cannot recover a turtle off the wire, guarantee chunk loading or reconstruct an uncertain physical move.
