# 🇨🇭 Suisse Radio – Alle Schweizer Radiosender

<p align="center">
  <img src="assets/icon/app_icon.png" width="110" height="110" alt="Suisse Radio Icon" style="border-radius: 24px;" />
</p>

<p align="center">
  <strong>Die moderne, elegante und audiophile Radio-App für die gesamte Schweiz.</strong><br>
  Live-Streaming aller Schweizer Radiosender, intelligente Playlist-Verwaltung, Hi-Fi Studio 5-Band Equalizer, Auto-Stream-Recovery, Sleep-Timer und High-End Audio-Export-Studio.<br><br>
  🌐 <strong>Live Webapplikation:</strong> <a href="https://roberthoferzuerich-alt.github.io/Suisse-Radio/">https://roberthoferzuerich-alt.github.io/Suisse-Radio/</a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/Plattformen-Android%20%7C%20iOS%20%7C%20Windows%20%7C%20Web-success" alt="Platforms" />
  <img src="https://img.shields.io/badge/Design-Material%203-6750A4" alt="Material 3" />
  <img src="https://img.shields.io/badge/Datenschutz-100%25%20nDSG%20%2F%20DSGVO-brightgreen" alt="Datenschutz" />
  <img src="https://img.shields.io/badge/Lizenz-MIT-blue.svg" alt="License" />
</p>

---

## 📻 Über das Projekt

**Suisse Radio** bündelt alle öffentlich-rechtlichen (SRF, RTS, RSI, RTR) und privaten Schweizer Radiosender in einer nativen, flüssigen und modernen Multi-Plattform-App.  
Konzipiert nach dem Grundsatz **Privacy by Design**: Vollständig werbefrei, ohne Tracking, ohne Registrierungszwang – alle persönlichen Daten und Playlists verbleiben ausschließlich lokal auf dem Endgerät.

---

## ✨ Hauptfunktionen

### 📡 1. Live-Radio Streaming der Spitzenklasse
* **Vollständiges Senderverzeichnis:** SRF 1, SRF 3, SRF Musikwelle, Radio Swiss Pop, Vintage Radio, Radio 24, Radio Pilatus, Radio Melody, Energy Zürich, Couleur 3, RSI Rete Uno u.v.m.
* **Top 20 Sender:** Beliebteste Schweizer Stationen mit Hörer-Statistiken auf einen Blick.
* **Hintergrundwiedergabe:** Nahtloses Weiterhören bei gesperrtem Bildschirm oder in anderen Apps mit Android AudioService & Sperrbildschirm-Steuerung.
* **Echtzeit-Volltextsuche:** Schnelles Finden nach Sendername, Stadt, Region oder Frequenz.

### 📑 2. Eigene Playlists & Sortierung
* **Persönliche Radiowellen:** Erstelle individuelle Playlists (z.B. *"Morgen-News"*, *"Fokus & Arbeit"*, *"Pop & Charts"*).
* **Drag & Drop Reordering:** Senderreihenfolge per einfachem Ziehen (`ReorderableListView`) individuell anordnen.
* **Playlist-Verwaltung:** Umbenennen, Farbthema anpassen und Swipe-to-Delete zum Entfernen von Sendern.
* **Zufallswiedergabe (Shuffle):** Mischt die Playlist-Sender für abwechslungsreiches Hören.

### 🎙️ 3. Audio Streaming & Export Studio (High-End)
Einzelne oder mehrere Musikstücke / Sender direkt aus der App exportieren:
* 🎵 **MP3 Studio HQ (320 kbps CBR):** Maximale MP3-Klangtreue für alle Abspielgeräte und Autoradios.
* 💎 **FLAC Lossless (24-Bit / 48 kHz):** 100% verlustfreie Studioqualität für audiophile Hi-Fi-Ketten.
* ⚡ **AAC Master Audio (256 kbps):** Glasklare Höhen bei optimierter Dateigröße.
* 🎼 **WAV PCM (1411 kbps):** Unkomprimiertes Studio-Master-Audio.
* 📡 **M3U8 & PLS Stream-Playlists:** Universelle Playlists mit Extended UTF-8 Tags (`#EXTINF`, Bitrate, Logo-URIs, Stream-Direktlinks) für VLC, Sonos, Bluesound, Kodi und Netzwerk-Streamer.
* **Integrierter Audio-Preview:** Vorhören jedes Titels direkt im Export-Dialog.

### 🎨 4. Modernes Design & Micro-Interactions
* **Schwebender MiniPlayer:** Elegantes Floating-Dock mit Vor/Zurück-Steuerung (⏮️ / ⏭️) und Play/Pause.
* **Live Equalizer-Wellen:** Animierte Audiobalken auf dem Senderlogo während der Wiedergabe.
* **Now Playing Sheet:** Wischbare Großansicht mit großem Stationslogo, Farbschein (*Drop Glow*), Lautstärkeregler und Schnelltools.
* **Personalisierbare Themenfarben:** Wähle aus 12 Schweizer Farbtönen (z.B. Schweizer Blau, Royal Violett, Schweizer Rot, Smaragdgrün).

### 🎛️ 5. Audio-Tuning & Komfort
* **5-Band Equalizer:** Mit Presets für *Normal*, *Sprache (News)*, *Bass Boost*, *Höhen Boost*, *Pop / Rock* und frei anpassbaren Frequenzbändern (-12 dB bis +12 dB).
* **Einschlaf-Timer (Sleep-Timer):** Sanftes Abschalten nach gewünschter Minutenzahl mit optionalem automatischen App-Beenden.

---

## 🛠️ Technologie-Stack

| Bereich | Technologie / Paket |
|---|---|
| **Framework** | [Flutter](https://flutter.dev) (Dart 3.x) mit Material Design 3 |
| **Audio Playback** | [`just_audio`](https://pub.dev/packages/just_audio), [`just_audio_background`](https://pub.dev/packages/just_audio_background), [`audio_service`](https://pub.dev/packages/audio_service) |
| **State Management** | [`provider`](https://pub.dev/packages/provider) (ChangeNotifier) |
| **Datenbank & Persistenz** | [`sqflite`](https://pub.dev/packages/sqflite), [`shared_preferences`](https://pub.dev/packages/shared_preferences) |
| **Netzwerk & Bilder** | [`http`](https://pub.dev/packages/http), [`cached_network_image`](https://pub.dev/packages/cached_network_image) |
| **Typografie** | [`google_fonts`](https://pub.dev/packages/google_fonts) (Inter) |
| **Dateipfade** | [`path_provider`](https://pub.dev/packages/path_provider), [`path`](https://pub.dev/packages/path) |

---

## 📁 Projektstruktur

```
suisse_radio/
├── lib/
│   ├── data/                 # Vordefinierte Liste aller Schweizer Radiosender
│   ├── models/               # RadioStation, Playlist, StreamExportFormat
│   ├── providers/            # RadioProvider (Zentrales State Management)
│   ├── screens/              # HomeScreen, StationScreens, PlaylistScreens, Equalizer, Settings
│   ├── services/             # AudioPlayerService, PlaylistService, DatabaseService, ExportService
│   ├── theme/                # AppTheme, Farben, M3-Styling
│   ├── widgets/              # MiniPlayer, NowPlayingSheet, StationListTile, StreamExportDialog, Drawer
│   └── main.dart             # App-Einstiegspunkt & Hintergrund-Init
├── assets/
│   ├── md/                   # Nativ gerenderte Markdown-Dokumentationen
│   └── icon/                 # App-Icons
├── Documentation/            # Ausführliche technische Dokumentation & Benutzerverwaltung
│   ├── benutzerverwaltung.md # Ausführliches Handbuch, Rollen, Playlists & nDSG-Konformität
│   └── implementation_plan.md# Architektur & Implementierungsplan
└── test/                     # Unit- & Widget-Tests (Coverage für Playlists, Export & UI)
```

---

## 🚀 Installation & Schnellstart

### Voraussetzungen
* [Flutter SDK](https://docs.flutter.dev/get-started/install) (Version >= 3.24.0)
* Android Studio / Xcode / VS Code
* Git

### 1. Repository klonen
```bash
git clone https://github.com/roberthoferzuerich-alt/Suisse-Radio.git
cd Suisse-Radio
```

### 2. Abhängigkeiten installieren
```bash
flutter pub get
```

### 3. Tests ausführen
```bash
flutter test
```

### 4. App starten
```bash
# Auf angeschlossenem Android-Gerät / Emulator
flutter run

# Für Windows Desktop
flutter run -d windows

# Für Web
flutter run -d chrome
```

---

## 📖 Dokumentation

Detaillierte Anleitungen und technische Spezifikationen befinden sich im Ordner [`/Documentation`](file:///c:/dev/Flutter/suisse_radio/Documentation):
* 📘 **[Benutzerverwaltung & Handbuch](Documentation/benutzerverwaltung.md):** Ausführliche Anleitung zu Playlists, Rollenkonzept, Export-Formaten, Datenschutz (nDSG / DSGVO) und Speicherpfaden.
* 📐 **[Architektur & Implementierungsplan](Documentation/implementation_plan.md):** Datenfluss und Modulübersicht.

---

## 🔒 Datenschutz & Sicherheit

Die App respektiert die Privatsphäre ihrer Nutzer konsequent:
* **Kein Tracking:** Keine Analysedienste, Werbenetzwerke oder Tracking-Frameworks.
* **Keine Registrierung:** Keine Erfassung von E-Mail-Adressen, Passwörtern oder Profilen in externen Datenbanken.
* **Lokale Datenhaltung:** Playlists, Favoriten und EQ-Kurven werden ausschließlich lokal auf dem Endgerät gespeichert.

---

## 📄 Lizenz

Dieses Projekt steht unter der [MIT-Lizenz](LICENSE).  
Alle Radiologos, Sendernamen und Audio-Streams sind geistiges Eigentum der jeweiligen Rundfunkanstalten (SRG SSR und private Schweizer Radioanbieter).
