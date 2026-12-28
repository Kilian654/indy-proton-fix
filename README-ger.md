# Indiana Jones and the Infernal Machine – Proton-Fix

[English](README.md) · **Deutsch**

Inoffizieller Fix für die Steam-Version (App-ID 904540) unter Linux mit Proton.

## Behobene Probleme

| Problem | Ursache | Lösung |
|---|---|---|
| Laden-/Speichern-Dialog nicht mit der Maus bedienbar | Der Dialog-Hook setzt `HWND_TOPMOST`. Windows ignoriert das, Wine legt damit eine unsichtbare Fensterebene über den Dialog ([Wine-Bug 50968](https://bugs.winehq.org/show_bug.cgi?id=50968)) | `SWP_NOZORDER` gesetzt |
| Spielbild bleibt nach einem Dialog schwarz, das Spiel läuft aber weiter | Wird das Spielfenster nach einem Dialog wieder aktiv, ruft das Spiel erneut `SetCooperativeLevel` auf. Wine verwirft dabei die Swapchain | Der überflüssige Aufruf wird übersprungen |
| Bild abgeschnitten bzw. Absturz bei Moduswechsel | 1920×1440 bietet der Monitor nicht an | Spielauflösung 1600×1200 |

## Inhalt

| Datei | Zweck |
|---|---|
| `indy-proton-fix.sh` | Skript, das alles automatisch erledigt (Ausgaben auf Englisch) |
| `README.md` | Anleitung auf Englisch |
| `README-ger.md` | diese Anleitung |
| `AI-PROMPT-ger.md` | Prompt, mit dem eine KI den Fix anleiten oder ausführen kann |
| `AI-PROMPT-eng.md` | derselbe Prompt auf Englisch |
| `resolution-1600x1200.reg` | Registry-Datei für die Spielauflösung |

Spieldateien sind nicht enthalten. Das Skript patcht die `Indy3D.exe` aus deinem eigenen, gekauften Spiel.

## Installation (automatisch)

1. Spiel einmal über Steam starten, damit die Registry-Einträge entstehen. Dann Spiel und Launcher beenden.
2. Repository herunterladen und im Terminal ausführen:
   ```bash
   cd indy-proton-fix
   ./indy-proton-fix.sh
   ```
3. Das Spiel über Steam starten.

Das Skript:
- prüft, ob die `Indy3D.exe` die bekannte Steam-Version ist (SHA1 `0e44449756d07923aa113d8a85891964cc49321b`). Bei einer unbekannten Version bricht es ab, ohne etwas zu ändern,
- sichert das Original als `Resource/Indy3D.exe.orig`,
- patcht 6 Stellen (16 Bytes) und prüft dabei an jeder Stelle die erwarteten Originalbytes,
- sichert `user.reg` und `system.reg` des Prefix (`*.bak-indyfix-<Datum>`),
- setzt die Spielauflösung. Ein virtueller Wine-Desktop ist nicht nötig, das Spiel läuft mit den normalen Wine-Einstellungen.

Gepatchte EXE: SHA1 `1a1df085f565ac822fce9cd421edf74fae97b911`

### Optionen

| Option | Bedeutung |
|---|---|
| `--game DIR` | Spielordner, falls nicht in der Standard-Steam-Bibliothek |
| `--prefix DIR` | Proton-Prefix, falls nicht unter `<Bibliothek>/steamapps/compatdata/904540/pfx` |
| `--resolution WxH` | Spielauflösung (Standard `1600x1200`, `keep` = nicht ändern) |
| `--desktop WxH` | Optional einen virtuellen Wine-Desktop einrichten (nur als Ausweichlösung) |
| `--no-desktop` | Einen vorhandenen virtuellen Wine-Desktop entfernen |
| `--patch-only` | Nur die EXE patchen |
| `--restore` | Original-EXE zurückspielen und virtuellen Desktop entfernen |

Beispiel für eine andere Steam-Bibliothek:
```bash
./indy-proton-fix.sh --game "/mnt/spiele/SteamLibrary/steamapps/common/Indiana Jones and the Infernal Machine"
```

Die Auflösung muss in der Liste der Monitor-Auflösungen vorkommen. 4:3-Modi wie `1600x1200` oder `1280x960` passen zum Original.

## Installation (manuell)

Alle Schritte nur bei **beendetem Spiel und Launcher** ausführen. Wine schreibt die Registry beim Beenden zurück und würde Änderungen sonst überschreiben.

Pfade bei einer Standard-Steam-Installation:
- Spielordner: `~/.local/share/Steam/steamapps/common/Indiana Jones and the Infernal Machine`
- Proton-Prefix: `~/.local/share/Steam/steamapps/compatdata/904540/pfx`

### Schritt 1: Prüfen, ob die EXE passt

```bash
cd ~/.local/share/Steam/steamapps/common/"Indiana Jones and the Infernal Machine"/Resource
sha1sum Indy3D.exe
```
Erwartet wird `0e44449756d07923aa113d8a85891964cc49321b`, die unveränderte Steam-Version. Bei einer anderen Prüfsumme die Patches **nicht** anwenden.

### Schritt 2: EXE sichern und patchen

Mit einem Hex-Editor (z. B. `okteta`, `ghex`, `bless`). Nach dem Sichern (`cp Indy3D.exe Indy3D.exe.orig`) diese Bytes ändern (Dateioffsets, hexadezimal):

| Offset | Original | Neu | Zweck |
|---|---|---|---|
| `0x004349` | `43` | `47` | Speicherdialog: `SWP_NOZORDER` (Maus klickbar) |
| `0x0052EC` | `43` | `47` | Ladedialog: `SWP_NOZORDER` (Maus klickbar) |
| `0x0B9470` | `50 52 FF 56 50` | `59 31 C0 90 90` | Reaktivierung: `SetCooperativeLevel` überspringen (schwarzes Bild) |
| `0x0BBBA0` | `A1 C4 B3` | `31 C0 C3` | Dialog: kein `FlipToGDISurface` |
| `0x0BBC2B` | `25` | `B8` | Dialog: `DDCAPS2_CANRENDERWINDOWED` melden |
| `0x0BBC50` | `A1 C8 B3 5D 00 56` | `B8 01 00 00 00 C3` | Dialog: kein Clipper an-/abhängen |

Vor dem Ändern an jeder Stelle prüfen, ob dort genau die Originalbytes stehen. Danach muss `sha1sum` den Wert `1a1df085f565ac822fce9cd421edf74fae97b911` ergeben.

Ohne Hex-Editor geht ein einzelner Patch auch im Terminal, z. B. der erste:
```bash
xxd -s 0x4349 -l 1 Indy3D.exe                                   # zeigt 43
printf '\x47' | dd of=Indy3D.exe bs=1 seek=$((0x4349)) conv=notrunc
```

### Schritt 3: Spielauflösung auf 1600×1200 setzen

Die voreingestellte Auflösung 1920×1440 bietet der Monitor nicht an. Damit stürzt das Spiel ab oder zeigt ein abgeschnittenes Bild.

**Variante A, Texteditor:** `pfx/system.reg` öffnen, vorher eine Kopie anlegen. Den Abschnitt
```
[Software\\Wow6432Node\\lucasarts entertainment company llc\\Indiana Jones and the Infernal Machine\\v1.0]
```
suchen und dort die beiden Zeilen ändern:
```
"Height"=dword:000004b0
"Width"=dword:00000640
```
Den Abschnitt gibt es erst, nachdem das Spiel einmal gestartet wurde.

**Variante B, `.reg`-Datei importieren** (`resolution-1600x1200.reg`), z. B. mit Protontricks:
```bash
protontricks -c 'wine regedit /pfad/zu/indy-proton-fix/resolution-1600x1200.reg' 904540
```

Andere Auflösungen als Hex-Wert: Breite und Höhe umrechnen, z. B. 1280×960 → `00000500` / `000003c0`. Die Auflösung muss der Monitor anbieten. 4:3-Modi passen zum Original.

### Schritt 4: Spiel über Steam starten

Weitere Einstellungen sind nicht nötig: keine Startoptionen, kein virtueller Desktop, keine DLL-Overrides.

## Hinweise

- **„Dateien auf Fehler überprüfen“** in Steam oder ein Spiel-Update setzt die EXE zurück. Danach das Skript einfach erneut ausführen.
- Die Registry nur bei beendetem Spiel ändern, sonst überschreibt Wine sie beim Beenden.
- Die Patches ändern nur das Spiel, nicht Proton. Getestet ist der fertige Fix mit GE-Proton11-11. Die Dialog-Probleme traten vorher auch mit Proton Experimental auf.
- **Nicht empfohlen:**
  - dgVoodoo2 (2.87.6) stürzt unter Proton (WoW64) beim Anlegen der Grafikoberflächen ab.
  - Der Registry-Wert `InWindow=1` führt zu „No 3D video card was found“.
  - Wines Vulkan-Renderer (`renderer=vulkan`) unterstützt die 16-Bit-Ausgabe des Spiels nicht.

## Rückgängig machen

```bash
./indy-proton-fix.sh --restore
```
Oder manuell `Resource/Indy3D.exe.orig` zurück auf `Indy3D.exe` kopieren. Alternativ in Steam „Dateien auf Fehler überprüfen“ ausführen.

## Rechtliches

Dies ist ein inoffizielles Fan-Projekt ohne Verbindung zu Lucasfilm Games, Disney oder Valve. Alle Marken gehören ihren jeweiligen Inhabern. Spieldateien sind nicht enthalten, ein legal gekauftes Spiel wird benötigt.

Die [MIT-Lizenz](LICENSE) gilt nur für das Skript und die Texte in diesem Repository, nicht für das Spiel.
