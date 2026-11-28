# Astra Arena

A 2.5D pixel-art 1v1 fighting game inspired by Indian mythology, made with Godot 4.7.

## Download and play (Windows)
1. Go to **[Releases](../../releases/latest)** and download **AstraArena-Windows.zip**.
2. Extract it and run **AstraArena.exe**.
   If Windows says "Windows protected your PC", click **More info → Run anyway** (the game isn't code-signed).

## Modes
- **2 Players** on one keyboard or two controllers
- **VS Computer**
- **Online**: one player picks *Create Room* and shares the 4-letter code; the other picks *Join Room* and types it.
  Both players need the same version. The first connection after a quiet spell can take up to a minute while the free server wakes up.

## Warriors
Forge your own fighter: **Manava** (archer, bows and astras), **Vanara** (gada and siddhis),
**Asura** (dark elements) or **Devata** (divine elements), each with their own ultimate.

## Controls
| | Player 1 | Player 2 | Controller |
|---|---|---|---|
| Move | W A S D | Arrow keys | Stick / D-pad |
| Jump | C | / | A |
| Attack (hold to charge) | F | . | X |
| Super | G | , | Y / LT |
| Roll / Blink | Left Shift | Right Shift | B / bumpers |

Esc, P or Start pauses · M toggles sound · F11 full screen · keys can be changed under **Controls**.

## Working on it
Open `project.godot` in Godot 4.7. To build the Windows game, put `tools/BUILD_EXE.bat` next to the
Godot executable and the project folder and run it. The online relay server lives in
[Astra-arena-Relay](https://github.com/akashkumarsahu029-rgb/Astra-arena-Relay); its address is in `scripts/net_config.gd`.
