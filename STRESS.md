# Stress distribution center | 0.2

## Paused Creative test | 23 December 2026

**Confirmed in-game.** The computer reads the Stressometer. Two Create Connected Inverted Clutches are positioned on opposite sides of the relay. Adding items to the millstone while `stress meter` was running produced no signal. This is expected because the meter only displays readings.

**Resume here.** A basic computer is sufficient. Version 0.2 adds relay control and direct millstone input monitoring. The code passed simulated tests. Installation in the world, millstone visibility, the relay ID, the face linked to the mill and its measured SU cost still need verification.

1. Stop the meter with Ctrl+T if necessary. Install 0.2 using the commands below. Run `stress scan` with wheat in the mill. Record the relay name and confirm slot 1 contains wheat.
2. Test one relay face at a time. Record which face spins the mill and the positive SU increase. The example ID 0, left face and 128 SU below are placeholders.
3. Refill the mill if needed. Run the single-branch check and then run mode. Verify that input starts the mill and finished products alone leave it off after the drain delay.
4. Add the second branch and test priority with both inputs occupied. A future color dashboard with mouse controls could use an advanced computer. The current controller does not require one.

This Creative trial keeps the generators running and switches machine branches. The computer reads a Create Stressometer and watches input inventories. It can drive a named CC redstone relay or its own redstone outputs. The miner, sorter and Crafty do not need software changes.

## Wired relay and direct millstone

Keep the Stressometer on the continuously rotating main shaft. Attach a sharing wired modem to the relay and a separate sharing modem to the millstone. Both must be on the computer's network. Use Create Connected Inverted Clutches. Stop any running meter with Ctrl+T. If upgrading, rename the old file first with `mv stress.lua stress01.lua`.

~~~text
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/a98a97430954661872db4e8e4d9731110d70076e/central/stress.lua stress.lua
stress scan
~~~

Look for redstone_relay_N, create:millstone_N with 10 slots and the gauge. With wheat in the mill, scan should show it in slot 1. The [Create millstone source](https://github.com/Creators-of-Create/Create/blob/mc1.21.1/dev/src/main/java/com/simibubi/create/content/kinetics/millstone/MillstoneBlockEntity.java) exposes one input followed by nine output slots. The controller ignores finished products. If the mill is absent, check the modem or monitor a dedicated input chest instead.

Use the number after redstone_relay_ in place of 0 below. A full name also works. Confirm that the connected machines can turn safely. A test energizes one relay face for three seconds and measures peak SU increase. Faces are relative to the relay. Test the other face if needed.

~~~text
stress relay 0 test left
stress relay 0 test right
~~~

Use the face that started the mill and the measured positive SU increase. Replace the example 128 below. If the increase is zero, check the clutch direction, power source, network splits and gauge location. Reload the mill if the test processed the input.

~~~text
stress relay 0 check left mill 128
stress relay 0 run left mill 128
~~~

The short name mill finds one wired millstone. With several, give the full name such as create:millstone_2. A single branch can use any relay face. Only the specified face is changed. Ctrl+T requests shutdown. Use `stress relay 0 off left` to clear that output from the shell.

For two branches, omit the face and list the left input and cost followed by the right input and cost. For example, `stress relay 0 run mill 128 13 256 8` watches the mill on the left and minecraft:chest_13 on the right with an eight-second drain. The left branch gets priority. Replace all example IDs and costs. The two-branch mode controls both left and right outputs. Use `stress relay 0 off` to clear both.

Only run continuously switches outputs. Meter reads stress, scan lists peripherals, and check previews demand. If the relay disconnects, physically check its outputs because the computer may lose the ability to turn them off. The relay and mill tests passed in simulation. In-game verification is pending.

## Alternative test stand using the computer's own outputs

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
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/a98a97430954661872db4e8e4d9731110d70076e/central/stress.lua stress.lua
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
