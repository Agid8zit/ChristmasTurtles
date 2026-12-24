# Turtle Academy and ChristmasOS

## Local attendant startup test

Use the deployed attendant's own terminal above the forward modem. Check `id` against the attendant ID shown at Central. Leave Scout #1 and Mining #6 running as they are. Use a clean startup environment. A startup disk on a visible drive can take priority over local startup.

~~~text
wget https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/turtle/attendant.lua /attendant.lua
attendant install
reboot
~~~

The installer creates a small ID-specific file at `/startup/ct_attendant.lua`. It refuses to overwrite a different hook and leaves existing startup scripts in place. After reboot look for **STARTUP OK**, the attendant ID, remaining fuel, inventory occupancy, the bottom modem name, kit chest visibility and Scout visibility. Run `attendant status` to check again after the wired network settles. The attendant returns to the shell. It cannot move, mine or ship a turtle in this version. Use `attendant remove` to remove its own startup hook.

The standard remote deployment leaves the attendant on top of the modem and Scout beside it one block lower. They are diagonal. **No computer in front** can be normal even with Scout on the wire. Before any future recovery test, verify the two computer IDs, ensure the target inventory is empty, and establish a face-to-face pickup position.

## Design notebook — 23 December 2026

The Academy is a proposed physical school where a newly crafted turtle receives a name, learns a trade and demonstrates it before assignment. The first classroom will be a crafting bench. Each role should remain useful before headquarters is built.

[Rig](RIG.md) activated a modem. [Scout](SCOUT.md) delivered and placed a blank worker at a forward dock. The next unsolved step is to give a fresh turtle persistent software, equipment and orders.

## First commissioning experiment

1. Insert a fresh turtle item into a disk drive. Check for a writable mount before that turtle has ever started. If available, install a greeting, retrieve the item, place it and check the greeting on boot. Repeat with a labelled turtle that has booted. Preserve existing files.
2. If a fresh item has no writable mount, try a dedicated installation floppy beside the placed worker. The local CC BIOS allows disk startup by default. Verify multiplayer settings. Isolate the drive so unrelated computers cannot boot the installer.
3. Copy the role program and startup file to internal storage. Record the worker ID, label and software version. Remove the disk and reboot to prove the installation persists. Keep the disk reusable and protect local records on repeat installations.
4. Issue tools, fuel and a known starting pose. Require a practical exercise before dispatch. The first graduation test is to craft a batch, deliver the exact output and report a shortage without losing materials.

## Campus and trades

The factory supplies blank turtles. Registration assigns names and IDs. Classrooms teach a role. The equipment depot supplies upgrades. The employment office dispatches graduates and receives reports. Workers can return to school for retraining or upgrades.

| Classroom | Practical examination |
|---|---|
| Manufacturing | Craft from a recipe and account for ingredients. |
| Engineering and maintenance | Assemble a Rig, operate it and recover its parts. |
| Networking | Connect a dock, verify Rednet and identify a shared chest. |
| Geography | Survey a cable route and install an outpost. |
| Geology | Mine a room, preserve both stairways and unload. |
| Logistics | Deliver supplies and report a full destination. |
| Construction | Build a small structure from a blueprint. |
| Farming and forestry | Harvest and replant a test plot. |

Example registration record

~~~text
Name      Copper         ID       014
Trade     Engineer       Rank     Apprentice
Home      Christmas Colony
Passed    Navigation, inventory, Rednet
Next      Mechanical deployment
History   Jobs completed, distance, repairs, software version
~~~

## ChristmasOS roadmap

Start with local programs and explicit dock positions. Headquarters could track population, education, production orders, infrastructure, resources and geography on monitors. Keep worker ID separate from role and label. Use wired check-ins first. Add GPS when the base has enough modems and established reference stations. Prove commissioning and supply accounting before attempting automated replication.
