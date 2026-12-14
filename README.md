# Skerryvolt

Hjälp K-7 att tända fyrarna i skärgården. Spring över broarna, hitta gnistor och jaga fyra prismor på varje bana. Håll Tab mitt i ett hopp för att se var du landar från sidan.

[Spela Skerryvolt i webbläsaren](https://skerryvolt.aiolle.se/)

Titta efter de svävande energikapslarna. Hoppa upp mot den lysande kärnan för att få en bonus. När skalet har slutit sig och ljuset slocknat är kapseln tom.

![K-7 på väg genom skärgården](preview/run.png)

Jag byggde Skerryvolt för att visa vad som går att göra med Astra. Min favorit är att byta perspektiv i farten. I förstaperson ser jag vart jag är på väg. Från sidan ser jag precis hur nära kanten jag var när jag hoppade.

![Ett hopp från sidan](preview/retro.png)

## Provspela

Välj Play. Använd WASD och musen, Skift för sprint, mellanslag för hopp, E för dockor och F för puls när du har fått en pulscell. Tryck P för paus. På mobil spelar du i liggande läge med pekstyrning. Spelmenyerna är på engelska.

Efter nedladdning av källkoden kan du öppna [spelguiden](source/Spelguide.html) lokalt i webbläsaren. Bilderna hämtas från mappen `preview`.

Efter export kan du starta `windows/Skerryvolt.exe`. Sparfilen ligger i `%APPDATA%\AIOlle\Skerryvolt\skerryvolt.cfg`. För lokal webbtestning efter export, kör följande i projektmappen och öppna [spelet på datorn](http://127.0.0.1:8127/). Stäng servern med Ctrl+C.

```powershell
python -m http.server 8127 --bind 127.0.0.1 --directory web
```

## Redigera och bygga

Öppna [game/project.godot](game/project.godot) i Godot 4.8 och tryck F5. [Blender-filen](source/Skerryvolt.blend) innehåller det redigerbara modellbiblioteket. Alla spelresurser för att köra i editorn ingår.

Byggskriptet för Windows utgår från en mapp `../work/godot` bredvid projektet med Godot 4.8, dess konsolprogram `Godot_v4.8-stable_win64_console.exe` och de uppackade exportmallarna `windows_release_x86_64.exe` och `web_nothreads_release.zip`. För en annan installation, ange `-Godot` med sökvägen till konsolprogrammet och justera mallarnas sökvägar i [exportinställningarna](game/export_presets.cfg).

Kör i PowerShell från mappen Skerryvolt. Det första kommandot kör bara tester. Det andra kör tester och bygger lokala filer. Det tredje kontrollerar byggresultatet med Python 3.11 eller senare.

```powershell
.\tools\Build.ps1 -TestOnly
.\tools\Build.ps1
python tools/review.py
```

Webbtesten i [tools/browser-test.cjs](tools/browser-test.cjs) kör mot en tillfällig lokal adress. De använder Node, Chrome och playwright-core. Ange vid behov sökvägar i miljövariablerna CHROME och PLAYWRIGHT. Flaggan `--levels` testar banval, `--touch` simulerar en pekskärm och `--live` testar den publicerade webbsidan. [tools/check-guide.cjs](tools/check-guide.cjs) kontrollerar bildgalleriet i två storlekar.

### Resurser

- [tools/identity.gd](tools/identity.gd) ritar ordmärket och genererar ikonerna. [game/src/cels.gd](game/src/cels.gd) ritar pixelgrafiken.
- [tools/models.py](tools/models.py) återskapar både GLB- och Blender-filerna i Blender 5.2 och skriver över manuella modelländringar. [tools/characters.py](tools/characters.py) bygger K-7 och maskinerna, [tools/props.py](tools/props.py) banmiljön och [tools/expedition.py](tools/expedition.py) öarnas landmärken.
- Ljudet ligger i `game/sounds`. Syntar och partitur ligger i `tools`. [tools/foley.py](tools/foley.py) genererar ljudeffekter med NumPy.
- [LICENSE](LICENSE) gäller projektets egen programkod. Godots licensinformation följer med båda exporterna.

Den lokala granskningen och testloggarna ligger utanför själva spelpaketen. Byggskriptet har inget publiceringssteg.
