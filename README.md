# ChristmasTurtles

CC: Tweaked Lua source for one central computer and one main turtle.

## Redstone chest sorter

Download [sorter.lua](central/sorter.lua) at the central computer's CraftOS prompt. This requires CC HTTP access to raw.githubusercontent.com. Run the command from the directory where you want to keep the program.

~~~text
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/central/sorter.lua sorter.lua
~~~

If the file already exists, back it up before replacing it. Routing settings live separately in `/sorter.cfg`. The sorter is self-contained. Start with a barrel on the left, another on the right and a button or redstone line behind the computer. Put cobblestone and dirt into the left barrel.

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

Exact item IDs beat tags, then namespaces, then catch-all. Equally specific outputs provide overflow in registration order. Updating an output moves it to the end. Blocked items stay in the input rather than slipping into a broader category. The program routes deposits only. It leaves existing output slots alone.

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
