# Proton fix for Indiana Jones and the Infernal Machine

Unofficial fix for the Steam version (App ID 904540) on Linux with Proton.

[Deutsche Kurzfassung](#deutsch) · [Ausführliche deutsche Anleitung](ANLEITUNG.md)

## What it fixes

| Problem | Cause | Fix |
|---|---|---|
| The load/save dialog can't be used with the mouse | The dialog hook sets `HWND_TOPMOST`. Windows ignores that, Wine puts an invisible window on top of the dialog ([Wine bug 50968](https://bugs.winehq.org/show_bug.cgi?id=50968)) | Set `SWP_NOZORDER` |
| Black screen after closing a dialog, while the game keeps running | The game calls `SetCooperativeLevel` again when its window is reactivated, and Wine discards the swapchain | Skip the redundant call |
| Cut-off image, or a crash when switching modes | The game is set to 1920×1440, which the monitor doesn't offer | Set the resolution to 1600×1200 |

Tested with GE-Proton11-11.

## Usage

You need your own copy of the game and `python3`. Start the game once through Steam so that its registry entries exist, then close the game and the launcher.

```bash
git clone https://github.com/Kilian654/indy-proton-fix.git
cd indy-proton-fix
./indy-proton-fix.sh
```

Then start the game through Steam. No launch options, DLL overrides or virtual desktop needed.

The script only patches the known Steam version of `Resource/Indy3D.exe` (SHA1 `0e44449756d07923aa113d8a85891964cc49321b`) and stops if it finds unexpected bytes. It keeps the original as `Indy3D.exe.orig` and backs up the prefix's registry files.

A game update or "Verify integrity of game files" reverts the patch. Just run the script again.

### Options

| Option | Meaning |
|---|---|
| `--game DIR` | Game folder, if it isn't in the standard Steam library |
| `--prefix DIR` | Proton prefix, if it isn't in `<library>/steamapps/compatdata/904540/pfx` |
| `--resolution WxH` | Game resolution (default `1600x1200`, `keep` = leave as is). Your monitor must offer it |
| `--desktop WxH` | Set up a Wine virtual desktop (fallback only) |
| `--no-desktop` | Remove an existing Wine virtual desktop |
| `--patch-only` | Only patch the EXE |
| `--restore` | Restore the original EXE and remove the virtual desktop |

### Undo

```bash
./indy-proton-fix.sh --restore
```

This does not reset the game resolution.

## Patching by hand

The offsets and bytes are listed in [AI-PROMPT.md](AI-PROMPT.md), which you can also paste into an AI assistant to be guided through the fix.

## Deutsch

Der Fix macht den Laden-/Speichern-Dialog wieder mit der Maus bedienbar, behebt das schwarze Bild nach Dialogen und stellt eine passende Auflösung ein.

1. Spiel einmal über Steam starten, dann Spiel und Launcher beenden.
2. `./indy-proton-fix.sh` ausführen.
3. Spiel über Steam starten.

Rückgängig machen: `./indy-proton-fix.sh --restore`. Alles Weitere steht in der [Anleitung](ANLEITUNG.md).

## Legal

This is an unofficial fan project. It is not affiliated with or endorsed by Lucasfilm Games, Disney or Valve. All trademarks belong to their respective owners. No game files are included, and you need a legally purchased copy of the game.

The [MIT license](LICENSE) covers only the script and texts in this repository, not the game.
