# BYTE BACK

A maze game for the ZX Spectrum Next, written in Z80N assembly.
Inspired by **Maziacs** (1983, DK'Tronics) by **Don Priestley**.

![Title picture](docs/img/title.png)

Download the game: [serdjuk.itch.io/byte-back](https://serdjuk.itch.io/byte-back).

The player's guide with pictures: [docs/booklet.pdf](docs/booklet.pdf).

## Story

A program failed to load from tape: one byte got lost.
You are a bit. Find the lost byte deep in the circuit board maze and bring it back to the port.

| The maze | 1. Take the byte | 2. Bring it to the port |
|---|---|---|
| ![Maze](docs/img/maze.png) | ![Byte](docs/img/byte.png) | ![Port](docs/img/port.png) |

## Controls

| Key | Action |
|---|---|
| W / A / S / D | up / left / down / right |
| Space | FIRE: start the game, hold to see the map |
| W / S on the title | difficulty or level code |
| A / D on the title | choose the difficulty |
| Joystick | port 1 (MD mode), button B is FIRE |

## Things in the maze

| Thing | What it does |
|---|---|
| Bit | This is you. Stand still too long and you fall asleep. |
| Byte | The lost byte. Carry it to the green port in the start room. |
| Bug | The monster. Fight it or run away. |
| Soldering iron | Kills one bug for sure, then it is gone. |
| Battery | Gives you energy. |
| Lamp | Lights up the way: to the byte, or to the start if you carry the byte. |
| Capacitor | Freezes all bugs for 5 seconds. Stays in the wall and charges again. |
| Chip | A wall. |
| Board | The floor. |

A capacitor has just been used, the bit walks through the frozen bugs:

![Frozen bugs](docs/img/frozen.png)

The map with the way lit by a lamp:

![Lamp](docs/img/lamp.png)

## Difficulty

| Level | Maze |
|---|---|
| EASY | many loops, the byte is at least 100 moves away |
| NORMAL | some loops, at least 140 moves |
| HARD | few loops, at least 200 moves |

The title shows the wins, losses, win rate, best time and longest winning streak of the chosen difficulty.
On EASY an arrow at the edge of the screen points to the byte, or to the port once you carry it.
The game over screen shows your time, moves, bugs killed and the medals you have just won.
It also shows the level code and three buttons: REPLAY (the same maze again), MAP (your route) and MENU.

![Route](docs/img/route.png)

The difficulty, the score and the medals are saved to `byteback.sav` next to the game.

## Medals

Every difficulty has its own medals, four on EASY and NORMAL, three on HARD:

![Medals](docs/img/medals.png)

| Medal | Win... |
|---|---|
| No iron | without beating a bug with a soldering iron |
| No lamps | without using a lamp |
| No batteries | without taking a battery (EASY and NORMAL only) |
| Quick | faster than 1:00 on EASY, 1:30 on NORMAL, 3:00 on HARD |

1. One win can bring several medals; a loss never takes one away.
2. The title shows them on the right, the ones you have not won yet are dark.
3. Wins by REPLAY and by a level code count too.

## Level code

1. Every maze has a code, for example `E04217`: the letter is the difficulty (E, N, H), the digits are the maze.
2. Give the code to a friend to play the same maze with the same things and bugs at the start.
3. On the title choose LEVEL CODE and press FIRE.
4. Up / down changes a character, left / right or FIRE moves on, then choose PLAY or BACK.
5. The same version of the game is needed on both sides.

## Rules

1. The maze is 64x64 cells, has no edges (it wraps around) and is new every game, unless you replay it or enter its code.
2. You start in a 3x3 room with the green port in the middle.
3. The byte lies in another 3x3 room, far away: how far depends on the difficulty.
4. Soldering irons, batteries, lamps and capacitors are built into the walls.
5. To take a thing, push toward it: you stay in your cell.
6. You carry one thing at a time; it is shown in the frame at the top.
7. Carrying the byte and pushing a soldering iron swaps them.
8. A battery is not taken while your energy is full.
9. Every move and every fight costs energy; the bar at the top shows what is left.
10. A lamp shows the way in yellow for 10 seconds, then the lamp is gone.
11. With a soldering iron you always win a fight; without one you win 1 time in 4.
12. Other bugs stand still while you fight.
13. Stand still for 5 seconds and the bit falls asleep: a bug always kills a sleeping bit.
14. A bug that cannot reach you for 5 seconds loses you and wanders off.
15. Hold FIRE to see a big part of the maze; bugs keep moving and the sleep timer keeps running.
16. You win when you bring the byte to the green port.
17. You lose when a bug wins a fight or the battery runs out.
18. Push a capacitor and every bug freezes for 5 seconds: walk through them without a fight.
19. Frozen bugs are blue; they blink in the last second. If one wakes up on you, the fight starts.
20. A used capacitor is grey and is ready again 10 seconds after the push.
21. There are 16 capacitors on EASY, 12 on NORMAL and 6 on HARD.

## Building

1. Requires Windows, VS Code and the bundled assembler `sjasmplus/sjasmplus.exe`.
2. Open the folder in VS Code and press Ctrl+Shift+B: it assembles `code/launcher.asm` and starts an emulator.
3. The output path of `ByteBack.nex` is set by `SAVENEX OPEN` at the end of `code/launcher.asm`; change it for your machine.
4. The emulator path is in `.vscode/tasks.json`; change it for your machine.
5. The game is a single `.nex` file for a Next with 1 MB. It keeps only `byteback.sav` on the SD card, next to itself.
6. Tested in an emulator only, not yet on a real Next.
7. Graphics, music and sounds are made by Python scripts (Python 3 and Pillow) in `assets/byteback/`.

## Documentation

1. `docs/guide.html`: how things are done (in Russian).
2. `docs/plan.md`: game design and decisions (in Russian).
3. `docs/magic_values.md`: numbers used in the code.
4. `docs/credits.md`: credits.

## License

Free for noncommercial use: play, change and share it, but do not sell it. See `LICENSE.md` (PolyForm Noncommercial 1.0.0).

## Credits

1. Inspired by Maziacs, Don Priestley, DK'Tronics, 1983.
2. In memory of Don Priestley (1940 - 2024), the author of Maziacs, Popeye and Trap Door.
3. Created by Mr.Claude, carefully guided by Serdjuk.
4. Title music: Carry the Byte.
5. Assembler: sjasmplus, see `sjasmplus/LICENSE.md`.
