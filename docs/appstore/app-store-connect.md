# NotchFox: kein App Store, Texte für den Download

Stand: 23.12.2026, Branch `fix/audit`, Version 1 (Build 1), Bundle-ID `com.lasse.notchfox`.

NotchFox kommt nicht in den Mac App Store. Verteilt wird ein von Apple notarisiertes DMG über GitHub Releases. In App Store Connect musst du nichts anlegen. Die Schritte für ein Release stehen in [DISTRIBUTION.md](../DISTRIBUTION.md).

`KONTAKT-ADRESSE` ist ein Platzhalter für deine E-Mail-Adresse.

---

## 1. Warum nicht im App Store

| Grund | Beleg im Code | Folge |
|---|---|---|
| **Private Apple-Schnittstellen.** Die App lädt MediaRemote, SkyLight, DisplayServices und CoreBrightness. | `boringNotch/MediaControllers/NowPlayingController.swift:72`, `boringNotch/components/Notch/BoringNotchSkyLightWindow.swift:17`, `BoringNotchXPCHelper/BoringNotchXPCHelper.swift:49` und `:183` | Richtlinie 2.5.1 erlaubt nur öffentliche Schnittstellen. |
| **Hilfsprogramm ohne Sandbox.** Es steuert Helligkeit und Tastaturlicht und prüft die Bedienungshilfen. | `BoringNotchXPCHelper/BoringNotchXPCHelper.entitlements` (`app-sandbox` = `false`) | Im Mac App Store muss alles in der Sandbox laufen. |
| **Lizenz GPL-3.0.** Der Code stammt zum großen Teil vom Boring-Notch-Team. | `LICENSE`, `README.md` | Die Nutzungsregeln des App Stores passen nicht zur GPL. Du bräuchtest die Zustimmung aller Urheber. |

Schon der erste Punkt reicht für eine Ablehnung. Ohne MediaRemote ginge die Musiksteuerung über „Now Playing“ verloren.

**Notarisierung ist etwas anderes.** Dabei sucht Apple nur nach Schadsoftware und prüft die Signatur. Private Schnittstellen sind dort kein Hindernis.

---

## 2. Name und Kurzbeschreibung

Die Oberfläche ist auf Englisch. Der GitHub-Text ist deshalb Englisch, der deutsche Text ist für deine eigene Seite.

**Name**
```
NotchFox
```

**Kurzbeschreibung Englisch (auch für das Feld „About“ auf GitHub)**
```
File shelf and converter in your MacBook's notch. Free and open source.
```

**Kurzbeschreibung Deutsch**
```
Dateiablage und Konverter in der Notch deines MacBooks. Kostenlos und Open Source.
```

---

## 3. GitHub-Release (Englisch)

**Titel:** `NotchFox <Version>`, zum Beispiel `NotchFox 1.0`

```
NotchFox turns your MacBook's notch into a file shelf with a built-in converter.

**Shelf**
- Drag files onto the notch to park them, then drag them out where you need them
- Share files from the notch, for example with AirDrop

**Convert**
- Images: JPG, PNG, HEIC, TIFF, GIF, BMP, PDF, SVG
- SVG: JPG, PNG, HEIC, TIFF, PDF
- Video: MP4, MOV, or audio only as M4A
- Audio: M4A, WAV, AIFF
- PDF: PNG, JPG
- Everything is converted on your Mac. Nothing is uploaded.

**In the notch**
- Music controls
- Calendar and reminders
- Volume, brightness and battery display
- Camera mirror (off by default)

**Requirements**
macOS 15.6 or later, Apple silicon or Intel. Displays without a notch work too. The app is in English.

**Install**
1. Open the DMG and drag NotchFox into Applications.
2. Open NotchFox and follow the setup. Every permission is optional.

There are no automatic updates yet. Please check this page for new versions.

**License**
NotchFox is a modified version of Boring Notch by TheBoredTeam and contributors, licensed under GPL-3.0. The source code of this version is in this repository under the same tag. Third-party licenses are included in the DMG.

[Privacy policy](https://github.com/Pilzkoma/App-Legals/blob/main/NotchFox/privacy-policy-en.md) · [Support](https://github.com/Pilzkoma/App-Legals/blob/main/NotchFox/support.md)
```

---

## 4. Eigene Download-Seite (Deutsch)

```
Dateien ablegen und umwandeln, direkt in der Notch.

NotchFox macht aus der Notch deines MacBooks eine Ablage mit eingebautem Konverter. Zieh eine Datei nach oben, leg sie ab oder lass sie auf ein Format fallen. Das Ergebnis liegt neben dem Original.

ABLAGE
• Dateien kurz parken und später weiterziehen
• Direkt aus der Notch teilen, zum Beispiel per AirDrop

KONVERTER
• Bilder: JPG, PNG, HEIC, TIFF, GIF, BMP, PDF, SVG
• SVG: JPG, PNG, HEIC, TIFF, PDF
• Videos: MP4, MOV oder nur der Ton als M4A
• Audio: M4A, WAV, AIFF
• PDF: PNG, JPG
• Alles läuft auf deinem Mac, nichts wird hochgeladen

AUSSERDEM IN DER NOTCH
• Musiksteuerung
• Kalender und Erinnerungen
• Anzeige für Lautstärke, Helligkeit und Akku
• Kamera als Spiegel (anfangs ausgeschaltet)

Kostenlos, ohne Konto, ohne Werbung und ohne Tracking. Die Oberfläche ist auf Englisch.

NotchFox basiert auf dem Open-Source-Projekt Boring Notch und steht unter der GPL-3.0.
```

**Links auf der Seite**
- Download: `https://github.com/Pilzkoma/NotchFox/releases`
- Quellcode: `https://github.com/Pilzkoma/NotchFox`
- Datenschutz: `https://github.com/Pilzkoma/App-Legals/blob/main/NotchFox/privacy-policy.md`
- Support: `https://github.com/Pilzkoma/App-Legals/blob/main/NotchFox/support.md`

---

## 5. Systemanforderungen

- macOS 15.6 oder neuer
- Mac mit Apple-Chip oder Intel
- Notch nicht nötig: Auf anderen Bildschirmen zeigt die App eine eigene Fläche
- Internet nur für Albumcover und Songtexte

---

## 6. Berechtigungen

Alle sind freiwillig. Ohne sie fehlt nur die jeweilige Funktion.

| Berechtigung | Wofür | Ohne Freigabe |
|---|---|---|
| Ordner (einmal auswählen) | Ergebnisse neben dem Original speichern | Ergebnis liegt als temporäre Datei in der Ablage |
| Bedienungshilfen | Lautstärke und Helligkeit in der Notch zeigen | macOS zeigt seine eigene Anzeige |
| Kalender | Termine anzeigen | keine Termine |
| Erinnerungen | Erinnerungen anzeigen | keine Erinnerungen |
| Kamera | Spiegel | kein Spiegel |
| Automation | Musik und Spotify steuern | diese Apps lassen sich nicht direkt steuern |

---

## Checkliste vor dem Release

- [ ] Version gesetzt. Im Projekt steht gerade `1` (Build `1`), die Änderung ist noch nicht committet. `1.0` ist besser lesbar
- [ ] Build-Nummer höher als in jeder Version, die schon jemand installiert hat. Vorher stand dort `262`
- [ ] App mit Developer ID signiert, DMG notarisiert (`scripts/release.sh`)
- [ ] Stand committet, getaggt und gepusht, **bevor** du das DMG teilst (Pflicht nach GPL)
- [ ] `LICENSE` und `THIRD_PARTY_LICENSES` liegen im DMG
- [ ] Auf einem zweiten Mac geladen und ohne Warnung geöffnet
- [ ] `privacy-policy.md` und `support.md` sind online
- [ ] Sparkle ist noch aus (`boringNotch/boringNotchApp.swift:26`). Schaltest du es ein, streiche den Satz „no automatic updates yet“ im Release und auf der Support-Seite
