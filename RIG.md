# Rig — portable wired modem switch

## Checkpoint — 23 December 2026

Tested in creative with CC:Tweaked 1.122.0, Create 6.0.10 and Create: Connected 1.3.4. The turtle activated a full wired modem with a Deployer, charged Kinetic Battery and redstone torch. [Scout](SCOUT.md) calls [rig.lua](turtle/rig.lua) at the new dock. No custom datapack was needed.

* Wired Rednet worked through an adjacent full modem with sharing disabled. Moving away and back restored the connection in the test. Reopen Rednet after reboot.
* Sharing made the turtle visible as a remote peripheral. An attached chest kept sharing active when the turtle left. The turtle reappeared on return.
* A Deployer in Use mode toggled sharing. A Creative Motor worked on the bench. The portable battery replaced it. Charge the battery with shaft power and no redstone. Local settings give 64 RPM and 2,048 SU capacity. One Deployer at that speed needs 256 SU.
* The first Deployer pointed upward because placement used the floor. Temporary cobblestone provides a horizontal face. Timed pulses were unreliable. Automatic mode watches the modem's [getNameLocal()](https://tweaked.cc/peripheral/modem.html#getNameLocal) and verifies the final block state after cleanup.

## Scout spare battery

Scout 0.3 calls `rig on auto spare` when equipped with a spare. Use single batteries in slots 2 and 15 and leave 14 empty. Allow 32 movement fuel for both rig attempts. The rig prints the placed battery level before and after operation. It can try the spare once after normal cleanup if the modem still reports sharing off. Mechanical errors require inspection. A battery level alone never counts as successful activation.

## Bench setup

Use a mining turtle with 16 or more fuel. Face the full modem from one block away. Attach a chest to the far side. Clear two blocks behind the turtle and two to its right, including overhead room. Use a solid floor and disconnect other power sources.

~~~text
Top view during automatic operation

[Permanent chest]
[Full modem]      [Turtle facing down the page]
[Air gap]         [Torch]
[Deployer]        [Battery]
[Cobblestone]
~~~

The turtle starts and finishes in the gap facing the modem. Load an empty Deployer in Use mode in slot 1, charged Kinetic Battery in 2, cobblestone in 3 and redstone torch in 4. Extra items are allowed.

| Command | Expected behavior |
|---|---|
| `rig status` | Read the sharing flag without moving. |
| `rig fit auto` | Check placement and side sensor, retrieve parts, send no power. |
| `rig on auto` | Enable sharing if needed. Confirmed in creative. |
| `rig off auto` | Request the opposite state. Test on an isolated network. |
| `rig on 1.2` | Timed fallback in seconds. Longer pulses may toggle twice. |

Automatic mode places the torch from above, watches for a change for about three seconds at most and removes power. A redstone block or second cobblestone in slot 4 are experimental alternatives. Verify repeated cycles and survival battery charge retention before unattended operation.

**Recovery.** Rig has no movement journal. After interruption remove live power, recover parts and restore the starting pose. Check `rig status` before trying again. For interrupted Scout stage G, restore the gap pose on the far side facing the modem and use `scout finish`.
