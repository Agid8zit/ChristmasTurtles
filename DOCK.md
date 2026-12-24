# Shared dock | 24 December 2026

## Wired controllers

| Role | Computer ID | Assignment |
|---|---:|---|
| Central | 0 | Advanced computer for the dashboard and job coordination |
| Storage | 4 | Sorter, inventory and dock relay |
| Crafting | 5 | Recipe planning and Crafty coordination |
| SCADA | Pending | Dedicated industrial controller |

All three assigned computers share the wired network and floppy drive. These are CraftOS computer IDs for Rednet. Crafty is a separate turtle. Check each computer's local sides for a wired modem at startup as Scout does. Only Storage should run the sorter after the configuration transfer. Rednet connectivity and the sorter migration still need confirmation.

The miner parks facing west at (-3753, 77, -603) with its deposit chest behind it. Crafty shares the dock network. The central computer sits on the wired modem. The disk drive has a floppy inserted and its front is accessible at (-3749, 76, -602). The printer and drive still need a visibility check. Keep the existing sorter routes and miner checkpoints.

## Central display

Central (#0) has four advanced monitor blocks arranged 2×2 and joined into one colour touchscreen. Use the combined monitor's getSize() after setting the text scale, recalculate on monitor_resize and handle monitor_touch on the selected display. Keep the computer terminal available for commands. SCADA runs on its own controller.

See [Central crafting](ORDERS.md) for managed sorting, touchscreen orders and worker assignment. The standalone tests below are for checking individual devices with the controllers stopped.

## Proposed relay placement

Place a redstone relay directly below the miner at (-3753, 76, -603). Keep the top face touching the turtle. Put a wired modem on an accessible side of the relay, cable it into the storage network and enable sharing. The miner pulses down for one second after unloading. The computer watches the top of the relay and its configured local trigger independently. Neither a miner modem nor Rednet is needed.

## First test

Stop any running sorter with Ctrl+T. Install the new programs under temporary names so the old programs stay available. Use the same computer and mining turtle. These versions read the existing settings.

On the computer run

~~~text
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/05555e150bf5cfd83477d98ae482da22d2de8406/central/sorter.lua sorter32.lua
sorter32 dock
sorter32 show
sorter32 preview
sorter32 run relay
~~~

Check the input and output names before starting the listener. If multiple relays are visible, use the name printed by the dock check, for example `sorter32 run relay redstone_relay_0`. Keep the listener running. A held high signal triggers once. Avoid simultaneous sorting and Crafty transfers.

With the miner idle at the dock, put a single sortable item in the input chest. The test asks for a real sorting pass over all configured inputs.

~~~text
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/05555e150bf5cfd83477d98ae482da22d2de8406/turtle/miner.lua miner191.lua
miner191 signal test
~~~

Look for `Dock pulse` and check the item's destination. Run `miner191 signal on` after the test succeeds. Use `miner191` for mining jobs going forward. The setting persists in /ct-sort-signal. A full chest also requests a sort, then the miner waits for `miner191 resume`. The pulse has no acknowledgement or automatic retry. Use `miner191 signal off` to disable it and `sorter32 run` for local input only.

## Floppy

The central computer can report a mounted disk through `sorter32 dock`. Check `peripherals` on the miner separately. The miner needs its own connection to the drive for `miner191 export`. With exactly one mounted data disk visible to it, this writes or replaces ct-map.txt. A relay transfers a signal only. No floppy is required for sorting.

Simulated relay, manual trigger, unload and route tests passed. Multiplayer verification is pending.
