# ChristmasTurtles

CC: Tweaked Lua source for one central computer and one main turtle.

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
