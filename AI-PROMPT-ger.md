# KI-Prompt: Indiana Jones and the Infernal Machine unter Linux/Proton reparieren

Den folgenden Text vollständig in eine KI kopieren, z. B. Claude Code im Terminal oder einen Chatbot.

---

Hilf mir, das Spiel **Indiana Jones and the Infernal Machine** (Steam, App-ID 904540) unter **Linux mit Proton** zu reparieren. Antworte auf Deutsch.

## Symptome
- Der Laden-/Speichern-Dialog (im Launcher und im Spiel) zeigt die Spielstände, ist aber mit der Maus nicht bedienbar. Bedienung geht nur mit Tab und Pfeiltasten.
- Nach dem Schließen eines Dialogs (Speichern, Laden, „Game Statistics“) bleibt das Bild schwarz, das Spiel läuft aber weiter und reagiert auf Eingaben.
- Quicksave/Quickload (F5/F8) funktionieren.
- Eventuell: Bild abgeschnitten oder Absturz beim Start, weil die eingestellte Auflösung (oft 1920×1440) vom Monitor nicht angeboten wird.

## Bekannte Ursachen (bereits analysiert)
1. **Maus im Dateidialog:** Der Dialog-Hook in `Resource/Indy3D.exe` ruft `SetWindowPos(hwnd, HWND_TOPMOST, 0,0,0,0, 0x43)` auf. Windows ignoriert das, Wine legt damit ein Kind-Fenster über den Dialog, das alle Klicks abfängt (Wine-Bug 50968). Lösung: Flag `SWP_NOZORDER` setzen (`0x43` → `0x47`).
2. **Schwarzes Bild:** Wird das Spielfenster nach einem Dialog wieder aktiv, ruft die Wiederherstellungsroutine erneut `IDirectDraw::SetCooperativeLevel(hwnd, 0x11)` auf, obwohl das Spiel den exklusiven Modus nie verlassen hat. Wines DirectDraw verwirft dabei seine Swapchain, das Spiel rendert danach ins Leere. Lösung: diesen Aufruf überspringen.
3. Drei weitere Patches im Dialog-Code (kein `FlipToGDISurface`, kein Clipper, `DDCAPS2_CANRENDERWINDOWED` melden) sind Teil des getesteten Pakets.

## Der Patch
Datei: `<Spielordner>/Resource/Indy3D.exe`
Standard-Spielordner: `~/.local/share/Steam/steamapps/common/Indiana Jones and the Infernal Machine`

- SHA1 der **unveränderten** Steam-Version: `0e44449756d07923aa113d8a85891964cc49321b`
- SHA1 **nach** allen Patches: `1a1df085f565ac822fce9cd421edf74fae97b911`

| Dateioffset | Originalbytes | Neue Bytes | Zweck |
|---|---|---|---|
| `0x004349` | `43` | `47` | Speicherdialog: SWP_NOZORDER |
| `0x0052EC` | `43` | `47` | Ladedialog: SWP_NOZORDER |
| `0x0B9470` | `50 52 FF 56 50` | `59 31 C0 90 90` | SetCooperativeLevel bei Reaktivierung überspringen (`pop ecx; xor eax,eax; nop; nop`) |
| `0x0BBBA0` | `A1 C4 B3` | `31 C0 C3` | Dialog: kein FlipToGDISurface |
| `0x0BBC2B` | `25` | `B8` | Dialog: DDCAPS2_CANRENDERWINDOWED melden (`and` → `mov eax,0x80000`) |
| `0x0BBC50` | `A1 C8 B3 5D 00 56` | `B8 01 00 00 00 C3` | Dialog: kein Clipper an-/abhängen |

**Spielauflösung** auf einen Modus setzen, den der Monitor anbietet, z. B. 1600×1200 (4:3). Sie steht im Proton-Prefix (`~/.local/share/Steam/steamapps/compatdata/904540/pfx/system.reg`) im Abschnitt
`[Software\\Wow6432Node\\lucasarts entertainment company llc\\Indiana Jones and the Infernal Machine\\v1.0]`
als `"Width"=dword:00000640` und `"Height"=dword:000004b0`. Den Abschnitt gibt es erst nach dem ersten Spielstart.

Ein virtueller Wine-Desktop, dgVoodoo2, Startoptionen oder DLL-Overrides sind **nicht** nötig. Bekannte Sackgassen: dgVoodoo2 2.87.6 stürzt unter Proton (WoW64) ab. Der Registry-Wert `InWindow=1` führt zu „No 3D video card was found“. `renderer=vulkan` in wined3d unterstützt die 16-Bit-Ausgabe des Spiels nicht.

## So sollst du vorgehen
1. **Sicherheit zuerst:** Nichts ändern, solange das Spiel, der Launcher oder `wineserver` für dieses Prefix laufen. Prüfe das (`ps -eo args | grep -iE 'wineserver|indy3d|jones3d'`). Wine schreibt die Registry beim Beenden zurück.
2. Spielordner und Prefix finden. Wenn das Spiel in einer anderen Steam-Bibliothek liegt, nach dem Pfad fragen bzw. `libraryfolders.vdf` auswerten. Das Prefix liegt in derselben Bibliothek unter `steamapps/compatdata/904540/pfx`.
3. SHA1 von `Resource/Indy3D.exe` prüfen.
   - Bei `0e44449756d0…`: Weiter.
   - Bei `1a1df085f565…`: Ist bereits gepatcht. Nur die Auflösung prüfen.
   - Bei einem anderen Wert: **Abbrechen**, nichts patchen, mir den Wert nennen.
4. Sicherung anlegen: `cp Indy3D.exe Indy3D.exe.orig`. Nicht überschreiben, falls schon vorhanden.
5. Vor jedem Patch die Originalbytes an der Stelle prüfen (z. B. `xxd -s OFFSET -l N`). Weicht etwas ab: abbrechen. Dann patchen, z. B. `printf '\x47' | dd of=Indy3D.exe bs=1 seek=$((0x4349)) conv=notrunc`.
6. Danach muss die SHA1 `1a1df085f565ac822fce9cd421edf74fae97b911` sein.
7. `system.reg` sichern, dann im genannten Abschnitt `Width`/`Height` setzen. Nur diese zwei Zeilen ändern.
8. Mir sagen, dass ich das Spiel über Steam starten und Speichern, Laden und „Game Statistics“ testen soll.

Wenn du selbst keine Befehle ausführen kannst, führe mich Schritt für Schritt durch die Befehle. Ich gebe sie dann ein und schicke dir die Ausgabe. Gib immer nur einen Schritt auf einmal vor und warte auf meine Rückmeldung.

**Rückgängig machen:** `Indy3D.exe.orig` zurück auf `Indy3D.exe` kopieren, oder in Steam „Dateien auf Fehler überprüfen“. Ein Steam-Update oder eine Dateiprüfung setzt den Patch ebenfalls zurück, dann muss er erneut angewendet werden.
