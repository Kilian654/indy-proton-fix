[Deutsche Version unten / German version below](#deutsch)

# Proton fix for Indiana Jones and the Infernal Machine

Unofficial fix for the Steam version (App ID 904540) on Linux with Proton.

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

The offsets and bytes are listed in [AI-PROMPT-eng.md](AI-PROMPT-eng.md), which you can also paste into an AI assistant to be guided through the fix. To set only the resolution, import `resolution-1600x1200.reg` into the prefix, for example with Protontricks.

## Legal

This is an unofficial fan project. It is not affiliated with or endorsed by Lucasfilm Games, Disney or Valve. All trademarks belong to their respective owners. No game files are included, and you need a legally purchased copy of the game.

The [MIT license](LICENSE) covers only the script and texts in this repository, not the game.

---

# Deutsch

[English](#proton-fix-for-indiana-jones-and-the-infernal-machine) · **Deutsch**

Inoffizieller Fix für die Steam-Version (App-ID 904540) von Indiana Jones and the Infernal Machine unter Linux mit Proton.

## Was behoben wird

| Problem | Ursache | Lösung |
|---|---|---|
| Der Laden-/Speichern-Dialog lässt sich nicht mit der Maus bedienen | Der Dialog-Hook setzt `HWND_TOPMOST`. Windows ignoriert das, Wine legt damit ein unsichtbares Fenster über den Dialog ([Wine-Bug 50968](https://bugs.winehq.org/show_bug.cgi?id=50968)) | `SWP_NOZORDER` setzen |
| Schwarzes Bild nach dem Schließen eines Dialogs, das Spiel läuft aber weiter | Das Spiel ruft beim Reaktivieren des Fensters erneut `SetCooperativeLevel` auf, Wine verwirft dabei die Swapchain | Den überflüssigen Aufruf überspringen |
| Abgeschnittenes Bild oder Absturz beim Moduswechsel | Das Spiel ist auf 1920×1440 eingestellt, der Monitor bietet das nicht an | Auflösung auf 1600×1200 setzen |

Getestet mit GE-Proton11-11.

## Anwendung

Du brauchst dein eigenes Spiel und `python3`. Starte das Spiel einmal über Steam, damit die Registry-Einträge entstehen, und beende dann Spiel und Launcher.

```bash
git clone https://github.com/Kilian654/indy-proton-fix.git
cd indy-proton-fix
./indy-proton-fix.sh
```

Danach das Spiel über Steam starten. Startoptionen, DLL-Overrides oder ein virtueller Desktop sind nicht nötig.

Das Skript patcht nur die bekannte Steam-Version von `Resource/Indy3D.exe` (SHA1 `0e44449756d07923aa113d8a85891964cc49321b`) und bricht bei unerwarteten Bytes ab. Das Original bleibt als `Indy3D.exe.orig` erhalten, die Registry-Dateien des Prefix werden gesichert.

Ein Spiel-Update oder „Dateien auf Fehler überprüfen“ macht den Patch rückgängig. Dann das Skript einfach erneut ausführen.

### Optionen

| Option | Bedeutung |
|---|---|
| `--game DIR` | Spielordner, falls er nicht in der Standard-Steam-Bibliothek liegt |
| `--prefix DIR` | Proton-Prefix, falls es nicht unter `<Bibliothek>/steamapps/compatdata/904540/pfx` liegt |
| `--resolution WxH` | Spielauflösung (Standard `1600x1200`, `keep` = nicht ändern). Der Monitor muss sie anbieten |
| `--desktop WxH` | Virtuellen Wine-Desktop einrichten (nur als Ausweichlösung) |
| `--no-desktop` | Vorhandenen virtuellen Wine-Desktop entfernen |
| `--patch-only` | Nur die EXE patchen |
| `--restore` | Original-EXE zurückspielen und virtuellen Desktop entfernen |

### Rückgängig machen

```bash
./indy-proton-fix.sh --restore
```

Die Spielauflösung wird dabei nicht zurückgesetzt.

## Von Hand patchen

Die Offsets und Bytes stehen in [AI-PROMPT-ger.md](AI-PROMPT-ger.md). Den Text kannst du auch in eine KI kopieren und dich durch den Fix führen lassen. Nur die Auflösung setzt du, indem du `resolution-1600x1200.reg` in das Prefix importierst, z. B. mit Protontricks.

## Rechtliches

Dies ist ein inoffizielles Fan-Projekt ohne Verbindung zu Lucasfilm Games, Disney oder Valve. Alle Marken gehören ihren jeweiligen Inhabern. Spieldateien sind nicht enthalten, du brauchst ein legal gekauftes Spiel.

Die [MIT-Lizenz](LICENSE) gilt nur für das Skript und die Texte in diesem Repository, nicht für das Spiel.
