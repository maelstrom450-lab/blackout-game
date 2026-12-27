# Blackout

A free sci-fi RPG for friends: isometric, melee first, co-op for up to four. A modern remake of The Last Gate's design.

## How to play

1. Download **Blackout.zip** from [the newest release](https://github.com/maelstrom450-lab/blackout-game/releases/latest).
2. Unzip it and start **Blackout.exe**. There is nothing to install.

After that the game updates itself: when there is a newer version, the title screen shows **Update the game**. To play together, everyone needs the same version.

## Credit and terms

Combat rules, item values and enemy stats come from The Last Gate, which runs on the Mercenaries of Astonia engine by Daniel Brockhaus. Its license asks for this credit and forbids making money from it, so Blackout is free and has to stay free, and so does anything made from it. Names, art, maps, story and code are our own. Steam play uses GodotSteam, with its license in `addons/godotsteam`.

## Run the source

Open the folder in Godot 4.8 and press F5. Open it in the editor once first, so it can import the pictures and models.
## Controls

| Input | Action |
|---|---|
| WASD, wheel | Move, zoom |
| Click an enemy | The first click looks: name, rank and your odds. A second click starts the fight, and it goes on by itself until they are down. Walk away to stop. Someone already after you needs only one click |
| Right-click an enemy | Only ever looks |
| Tab, Esc | Next target, clear target |
| 1-8, Q E R F Z X V G | 16 action keys, and 8 more with the + on the bar. Right-click one to change what it does or its key, or drag a skill onto it |
| F | Use whatever is near: loot, people, relays, ways out |
| Shift + key | Cast on yourself when an ally is selected |
| T | Pace: careful, steady or fast. Fast costs endurance |
| Y | Fight back when hit, or stand your ground and parry |
| B | Recall, once Pim has taught you: home in 3 seconds, once a minute |
| C, I, L, M, P, F1 | Stats, pack, quests, map, play together, test console |
| Esc with no target | Pause: all controls, save, switch character, quit, lock windows, put windows back |
| Drag a title | Move that window. Dropped against another it stacks, and closes up when the other folds |
| Arrow by a title, or double-click it | Fold or unfold the window |
| Drag the small corner | Resize the skills, pack, log or map |
| Click an item | Put on, take off or use |
| Right-click an item | Drop it, or repair it if worn |
| + and - by a stat | Plan points; Shift for 10, Ctrl for as many as you can pay. Update buys them |

Keys are set in `data/controls.json`.

### How strong is it?

Every enemy carries marks over its health bar. Five ranks to a shape, one mark more for each rank: chevrons (Private to Sergeant), bars, diamonds, stars, rings. A line over them is an elite, a crown a boss. The color is the danger to you, one against one, with your present gear and skills: grey none, green easy, yellow fair, orange hard, red deadly. Point at one to see its name.

## What is in it

- **Lantern Ward**: the walled town. Shop (all six tiers of weapons, shields and armor, each once your base stats allow it), storage, smith (honing, echo chips), the Loom (imprints and overloads), quest givers in their own houses, contracts, gates to nine zones for ranks 0-24, and a train to the Dead Exchange.
- **Under the ward**: the Morgue, Sunken Baths, Shuttered Theatre and Dead Substation, for ranks 3-4. Each has its own idea, a boss, and a quest that teaches a skill.
- **The Dim Blocks**: four dark districts on one dead Grid, ranks 2-5. Wake enough nodes and it surges, paying everyone there. Guards and surges also pay Amps, spent at the vault.
- **The Canal Blocks**: the next ones out, ranks 7-10, with a laundry, a tram barn, a brewery and a grand hotel around a drowned canal. Opens at Master Sergeant.
- **Around the ward**: the Ticket Hall (ring the bell for your next fight), the Mail Depot (chase a thief), the Scrapyard (dig, but not in every pile), the Old Gym (three bouts, three tricks), Butcher's Hall (follow the sound in the dark) and the Glasshouse (hide from something you can't fight), for ranks 0-3.
- **Zones**: a boss each, enemies that return, patrol and call for help, named variants, five relays that restore the power, three landmarks, and a vault whose key someone there carries. Three are laid out by hand, with locked boss doors, key carriers and shortcuts.
- **Characters**: Bruiser, Operator, Breaker. From rank 13, beating the third wing of the Descent opens two arch classes for each. The Gatekeeper is only for those who want to start over as a Paragon.
- **The Descent**: six themed wings below the ward, for ranks 4-22. The first win in each pays two perk points; Warden Teel trades them for perks.
- **The Shaft**: one boss after another at your own rank, harder at each depth. New records pay; dying there costs nothing.
- **Co-op**: press P. One of you hosts, up to three join, each with their own character. A group splits kill XP and credits, everyone new to an enemy gets the whole first kill bonus, and a quest taken or handed in by one counts for all. You can be in different places. Over Steam, or by address on a home network (UDP port 24680). The Steam plugin is GodotSteam, in `addons/godotsteam` with its license.
- **Saving**: every 30 seconds, and when you leave. Characters are kept in Godot's user folder under `characters`.

## Layout

- `data/` every number: tuning, skills, origins, routines, gear, enemies, ranks, maps, quests, contracts, paths
- `rules/` formulas, characters and items, no scenes or nodes
- `sim/` the 20-tick simulation; state only changes here, through `SimCommand`
- `game/` drawing, input and interface
- `design/` tile plans of the hand-made zones; `draw.ps1` checks them, draws them and writes `data/plans/`
- `tests/` headless tests and a play check
- `source.ps1` and `publish.ps1` put the code and a new version on GitHub
- `pack.ps1` makes `build\Blackout.zip`, which a friend can unzip and start

## Test

    powershell -ExecutionPolicy Bypass -File tests\run_tests.ps1
    powershell -ExecutionPolicy Bypass -File tests\play_check.ps1
    powershell -ExecutionPolicy Bypass -File tests\coop_check.ps1

`tests\check.ps1` runs all of it. The `full_*` groups play the whole demo, from a new character to the end of the Kennels. The co-op check runs two real games that play together over a slow line.

The play check opens a window per origin, plays with synthetic input and saves images to `screenshots/`.
