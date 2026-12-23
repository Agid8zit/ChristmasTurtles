# Stress distribution center | 0.1

This Creative trial keeps the generators running and switches two parallel machine branches. One dedicated CC computer reads two input chests and a Create Stressometer. It controls the branches with its left and right redstone outputs. The miner, sorter and Crafty do not need software changes.

## Build the test stand

~~~text
Water wheels ---- main shaft ---- Stressometer
                       |
                       +---- Inverted Clutch A ---- press and feed belt
                       |
                       +---- Inverted Clutch B ---- millstone and feed belt

Input A modem ---- wired network ---- input B modem
                         |
             Stressometer modem and computer modem

Computer left  ---- isolated redstone line ---- A
Computer right ---- isolated redstone line ---- B
~~~

1. Use gearboxes or cogwheels to split the main shaft. Put the Stressometer on the continuously powered side. Keep the branches mechanically separate after the split. Disconnecting one must leave the other free to run.
2. Use **Create Connected Inverted Clutches**. A redstone signal connects them. A standard Create clutch has the opposite polarity. The installed conversion recipe takes one regular clutch. Verify with a lever, then remove it. For distant branches use two Create Redstone Link pairs with distinct frequencies. One line can engage several clutches together if their combined cost is measured as one branch.
3. Place a dedicated buffer chest for each branch. Start with plain chests and no extraction. Attach wired modems to both chests, the Stressometer and the computer. Enable sharing on the chests and gauge. Keep all of it loaded. Use a separate wired network for the trial so Crafty cannot take the materials.
4. Wire left and right as seen by the computer. Check with lamps before connecting the clutches. Keep the redstone lines separate. Neither the printer nor the miner's relay is needed.

## Measure the loads

~~~text
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/7e92f5e1004f828e748e4535948be28c2a658c34/central/stress.lua stress.lua
stress scan
stress meter
~~~

Note the two chest names and gauge. With both clutches off, record the baseline SU. Manually enable A, record the increase, then turn it off. Repeat for B. Measure everything downstream at its intended RPM, including belts and auxiliary equipment. Use the largest observed increase for each branch. Remove the levers and stop the meter with Ctrl+T. Recalibrate after gear or machinery changes.

Create exposes [getStress and getStressCapacity](https://github.com/Creators-of-Create/Create/wiki/Stressometer-%28Peripheral%29). The meter measures the entire connected network. The chests tell the controller which branches have work waiting.

## First test

The examples assume minecraft:chest_12 feeding A with a measured cost of 256 SU, and minecraft:chest_13 feeding B with a measured cost of 128 SU. Substitute your actual IDs and measured costs. A full peripheral name also works. If several gauges are visible append the desired gauge name after the drain seconds.

~~~text
stress check 12 256 13 128 8
stress run 12 256 13 128 8
~~~

Check reads the buffers and predicts the first choice without changing redstone. Run starts with both outputs off, waits one second and measures baseline. Ctrl+T stops the program and requests both outputs off. At the shell, `stress off` clears both outputs. A hard shutdown or unloaded chunk can prevent cleanup.

* Put an item in each chest before starting. A has priority. Starts are staggered by at least one second. B can then join if both fit within 90% of capacity. A request too large to run by itself is marked too large.
* For a queue test with the example loads, use 400 SU capacity and 80 SU baseline or substitute a similar combination. Each branch fits alone. Together they need 464 SU. A runs first and B waits.
* Remove the item from A. A stays engaged for eight seconds after the empty reading, then disconnects. After a one-second settling delay B can start. Add an item back to A during the delay before disconnect to keep it running.
* For the actual machines, feed items only while their branch is powered. A belt under a funnel can hold a waiting item after the chest empties, so test your feed system with a single item. Gate extraction with the same enable signal if necessary. Set drain time longer than the last item's travel, processing and discharge time. The default is eight seconds, adjustable from 1 to 600.

This controller lets running jobs drain before reassigning their capacity. A continuously filled or jammed branch can monopolize the shaft. Use bounded batches for this first trial. The controller does not confirm product delivery, detect jams or start generators. On a sensor error, detected overload or zero capacity, it requests both branches off and exits. Inspect the machinery before restarting. Use physical isolation for machinery that must stay off.

Simulated checks covered concurrent starts, priority, draining, stale load readings, overload and lost inventory access. Live Creative verification is pending.
