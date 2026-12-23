# Crafty 0.1 | Academy workshop

The first student makes supplies for [Scout](SCOUT.md) and [Rig](RIG.md). This is a stationary, manually ordered job. It needs no modem, drive, GPS or movement fuel. The [Academy](ACADEMY.md) installation and dispatch system is still planned.

## Set up Copper

1. Use a separate turtle with a crafting table upgrade. For a blank turtle with a free left side, put one crafting table in slot 1 and enter the following at the CraftOS prompt.

~~~text
lua
turtle.select(1)
turtle.equipLeft()
exit()
~~~

2. Empty all 16 slots. Face the turtle toward a dedicated ingredient chest. Put a separate output chest directly underneath the turtle. Use ordinary chests for the first test. Keep the sorter and hoppers off these chests during jobs.
3. Install the worker. The label is optional.

~~~text
label set Copper
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/6fb732a79533d34d6c395e596da755dde51512fd/turtle/crafty.lua crafty.lua
crafty list
crafty plan cable 2
~~~

## First practical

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
