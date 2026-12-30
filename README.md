# Blackout

A free sci-fi action RPG for one to four players. Explore a walled city where the power went out, build your fighter point by point, and take on harder places as you rise from Private to Sovereign. It is a modern remake of The Last Gate, with its own world and story.

> **This is a test version.** Expect bugs, and numbers that still change. We don't plan to reset characters, but that may change while we test. If it does, the patch notes will say so.

**Your feedback shapes the game.** Press **F2** any time to tell us what is broken, confusing or fun.

## Play

You need Windows.

1. Download **Blackout.zip** from [the newest release](https://github.com/maelstrom450-lab/blackout-game/releases/latest).
2. Unzip it and start **Blackout.exe**. There is nothing to install.

Windows may warn you about an unknown program, because the game isn't signed. Choose **More info**, then **Run anyway**. If you have any concerns, the full source code is here to read or download: use **Code**, then **Download ZIP**, at the top of this page, or **Source code** under any release.

The game updates itself: when there is a newer version, the title screen shows **Update the game**. If it runs slowly, set **Graphics** to low on the title screen or in the Esc menu.

New here? Press **H** in the game for the field guide.

## Play together

Steam has to be running, and you need to be friends on Steam. Everyone needs the same version of the game.

1. One of you presses **P** and chooses **Open my game on Steam**.
2. The others press **P** and choose **Join**, or accept an invitation.

Steam shows the game as "Spacewar". That is its name for games that are still being tested.

On the same home network you can also join by address, without Steam.

## Tell us what you think

Press **F2** in the game, or choose **Send feedback** in the Esc menu or on the title screen. The game also asks when you quit, and you can skip it. What you write goes to us over the internet, together with a picture of your screen (you can leave that out), your character and the last lines of the log. What people said in chat is not in the text, but it can be seen in the picture.

## Controls

| Input | Action |
|---|---|
| WASD, mouse wheel | Move, zoom |
| Click an enemy | The first click looks, the second starts the fight. Walk away to stop |
| Tab, Esc | Next target, clear target |
| 1-8, Q E R F Z X V G | Your action keys. Right-click one to change it |
| F | Use whatever is near: loot, people, doors |
| T, Y | Pace, and fight back or stand your ground |
| C, I, L, M | Character, pack, quests, map |
| P, H, F2 | Play together, field guide, feedback |
| Esc with no target | Menu |

The color of an enemy's marks is the danger to you: gray none, green easy, yellow fair, orange hard, red deadly.

## Credit and terms

Combat rules, item values and enemy stats come from The Last Gate, which runs on the Mercenaries of Astonia engine by Daniel Brockhaus. Its license asks for this credit and forbids making money from it, so Blackout is free and has to stay free, and so does anything made from it. Names, art, maps, story and code are our own. Steam play uses GodotSteam, with its license in `addons/godotsteam`.

## The source

Made with Godot 4.8. Open the folder in the editor once, so it can import the pictures and models, then press F5. One thing is left out: the key that protects saved characters. A copy you build yourself keeps its own, unprotected ones.

- `data/` every number, `rules/` formulas and characters, `sim/` the simulation, `game/` drawing, input and windows
