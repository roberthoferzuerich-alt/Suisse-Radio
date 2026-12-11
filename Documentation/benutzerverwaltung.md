# Suisse Radio – Ausführliche Benutzerverwaltung & Benutzerhandbuch

> **Version:** 1.3.0  
> **Status:** Produktiv / Vollständig dokumentiert  
> **Gültig für:** Android, iOS, Windows, Web (Browser & PWA), macOS, Linux  
> **Live Webapplikation:** [https://roberthoferzuerich-alt.github.io/Suisse-Radio/](https://roberthoferzuerich-alt.github.io/Suisse-Radio/)  
> **Datenschutz-Standard:** Konform nach Schweizer Bundesgesetz über den Datenschutz (nDSG) & EU-DSGVO  

---

## Inhaltsverzeichnis
1. [Einleitung & Zielsetzung](#1-einleitung--zielsetzung)
2. [Architektur & Datenmodell der Benutzerverwaltung](#2-architektur--datenmodell-der-benutzerverwaltung)
3. [Rollen-, Rechte- & Zugriffskonzept](#3-rollen--rechte--zugriffskonzept)
4. [Benutzerprofile & Personalisierung](#4-benutzerprofile--personalisierung)
   * 4.1 Lokales Standard-Profil & Gast-Modus
   * 4.2 Multi-Profil-Konzept (Haushalt / Familie)
   * 4.3 Profilspezifische Daten (Favoriten, Playlists, Equalizer)
5. [Detailliertes Benutzerhandbuch (Bedienung)](#5-detailliertes-benutzerhandbuch-bedienung)
   * 5.1 Sender-Navigation & Suche
   * 5.2 Playlist-Verwaltung (Erstellen, Sortieren, Löschen)
   * 5.3 Streaming- & High-End Export Studio (MP3, FLAC, AAC, WAV, M3U8, PLS)
   * 5.4 Equalizer & Audio-Tuning
   * 5.5 Einschlaf-Timer (Sleep-Timer)
   * 5.6 Farbthemen & UI-Individualisierung
   * 5.7 Automatische Stream-Prüfung & Auto-Recovery
6. [Webapplikation (Browser & PWA)](#6-webapplikation-browser--pwa)
   * 6.1 Aufruf & unterstützte Browser
   * 6.2 Responsive Desktop-Oberfläche & Station-Grid
   * 6.3 Installation als Progressive Web App (PWA)
   * 6.4 Datenspeicherung im Browser (`localStorage`)
   * 6.5 Besonderheiten & Hinweise im Web-Betrieb
7. [Datensicherung, Export & Profil-Migration](#7-datensicherung-export--profil-migration)
8. [Datenschutz, Sicherheit & DSGVO/nDSG](#8-datenschutz-sicherheit--dsgvondsg)
9. [Technische Referenz & Service-Schicht](#9-technische-referenz--service-schicht)

---

## 1. Einleitung & Zielsetzung

Die **Suisse Radio App** bietet Hörern Zugriff auf alle relevanten öffentlich-rechtlichen (SRG SSR) und privaten Schweizer Radiosender.  
Ein zentraler Grundsatz der App ist **Privacy by Design**: Alle Einstellungen, Favoriten, erstellten Playlists und Audio-Exporte verbleiben standardmäßig vollständig auf dem Endgerät des Benutzers (Offline-First).

Die Benutzerverwaltung regelt:
* Die Erfassung und Verwaltung von Nutzerpräferenzen.
* Die Isolation persönlicher Wiedergabelisten, Favoriten und Audio-Equalizer-Kurven.
* Die Zugriffsrechte auf erweiterte Sender-Bearbeitungen (Stream-URL Overrides, benutzerdefinierte Stationen).
* Das Exportieren und Sichern von Daten ohne Cloud-Zwang.

---

## 2. Architektur & Datenmodell der Benutzerverwaltung

Die Benutzerdaten werden über eine entkoppelte Service-Architektur im lokalen App-Speicher verwaltet:

```
┌─────────────────────────────────────────────────────────────┐
│                       Benutzer-Ebene                        │
│             (Aktives Benutzerprofil / Gast / Admin)          │
└──────────────┬───────────────────────────────┬──────────────┘
               │                               │
               ▼                               ▼
┌──────────────────────────────┐ ┌────────────────────────────┐
│      RadioProvider (State)   │ │    StreamExportService     │
└──────────────┬───────────────┘ └─────────────┬──────────────┘
               │                               │
      ┌────────┴──────────────────┐            │
      ▼                           ▼            ▼
┌───────────────────────┐ ┌───────────────┐ ┌─────────────────┐
│  FavoritesService     │ │PlaylistService│ │Dateisystem (HQ) │
│  (SharedPreferences)  │ │(JSON Prefs)   │ │(Dokumente/Export│
│  - Favoriten-IDs      │ │- Playlists    │ └─────────────────┘
│  - Screen-Farben      │ │- Track-Order  │
│  - EQ-Presets & Bänder│ └───────────────┘
│  - Stream-Overrides   │
└───────────────────────┘
               │
               ▼
┌──────────────────────────────┐
│  DatabaseService (SQLite)    │
│  - Sender-Katalog            │
│  - Benutzerdefinierte Sender │
└──────────────────────────────┘
```

### 2.1 Datenmodell des Benutzerprofils (`UserProfile`)

```dart
class UserProfile {
  final String id;             // Eindeutige UUID (z.B. "default_user_1")
  final String displayName;    // Anzeigename (z.B. "Familie Keller", "Studio")
  final String? avatarUrl;     // Optionaler lokaler Bildpfad oder Avatar-Icon
  final Set<String> favorites; // IDs der favorisierten Sender
  final List<String> playlistIds; // Zugeordnete Playlists
  final Map<String, dynamic> equalizerSettings; // 5-Band EQ Werte
  final Map<String, int> screenColors; // Individuelle Themenfarben
  final UserRole role;         // listener | powerUser | admin
  final DateTime createdAt;
  final DateTime lastActiveAt;
}
```

---

## 3. Rollen-, Rechte- & Zugriffskonzept

Um sowohl Gelegenheits-Hörern als auch audiophilen Power-Usern gerecht zu werden, unterscheidet die App drei logische Zugriffsebenen:

| Rolle | Berechtigungen | Anwendungsfall |
|---|---|---|
| **Hörer (Standard)** | • Alle Sender hören<br>• Favoriten setzen (★)<br>• Playlists erstellen & sortieren<br>• Streams in HQ exportieren (MP3, FLAC, M3U8)<br>• Sleep-Timer & Equalizer nutzen | Standardbetrieb auf Smartphone und Tablet. |
| **Power-User** | • Alle Hörer-Rechte<br>• Eigene Stream-URLs für Sender überschreiben (`saveAndApplyUrlOverride`)<br>• Individuelle Mitschnitt-Dauern definieren | Benutzer mit speziellen Stream-Präferenzen (z.B. 192k vs. 128k MP3). |
| **Administrator** | • Alle Power-User-Rechte<br>• Neue Sender manuell hinzufügen (`addStation`)<br>• Senderdatenbank zurücksetzen/neu seeden (`seedDatabase`)<br>• Debug-Logs und Netzwerk-Diagnose einsehen | Wartung, Tests oder spezifische Flotten-Installationen. |

---

## 4. Benutzerprofile & Personalisierung

### 4.1 Lokales Standard-Profil & Gast-Modus
Beim ersten Start der App wird automatisch ein anonymes, lokales Profil initialisiert. Der Nutzer muss kein Konto anlegen, keine E-Mail-Adresse angeben und kein Passwort merken.
* **Kein Registrierungszwang:** Die App ist sofort nach dem Öffnen 100% einsatzbereit.
* **Gast-Modus:** Wer die App ohne Persistenz testen möchte, kann über *"Farben auf Standard zurücksetzen"* und *"Favoriten leeren"* alle Spuren bereinigen.

### 4.2 Multi-Profil-Konzept (Haushalt & Familie)
Wenn mehrere Personen dasselbe Endgerät (z.B. ein Tablet in der Küche oder im Wohnzimmer) nutzen, können individuelle Nutzerbereiche über getrennte Playlist- und Favoriten-Keys realisiert werden:
* **Profil "Morgen":** Schneller Zugriff auf SRF 1, SRF 4 News und Verkehrsmeldungen.
* **Profil "Musik & Entspannung":** Radio Swiss Pop, Vintage Radio, Radio Melody mit Pop/Rock-Equalizer.
* **Profil "Romandie & Tessin":** Couleur 3, RSI Rete Uno, Option Musique.

### 4.3 Profilspezifische Speicherorte
* **Favoriten:** Gespeichert unter `favorite_station_ids` in `SharedPreferences`.
* **Playlists:** Gespeichert unter `user_playlists_v1` in `SharedPreferences` als serialisierte JSON-Objekte.
* **Equalizer-Presets:** Gespeichert unter `eq_enabled`, `eq_preset`, `eq_bands`.
* **Themenfarben:** Gespeichert unter `screen_color_all`, `screen_color_top20`, `screen_color_favorites`, `screen_color_playlists`.

---

## 5. Detailliertes Benutzerhandbuch (Bedienung)

### 5.1 Sender-Navigation & Suche
1. **Hauptansichten (Bottom Bar):**
   * **Sender (Alle):** Vollständiges Schweizer Senderverzeichnis, alphabetisch sortiert.
   * **Top 20:** Die 20 beliebtesten Stationen mit Hörer-Badges (z.B. 12K, 8.7K).
   * **Favoriten:** Schnellzugriff auf alle mit dem goldenen Stern markierten Sender.
   * **Playlists:** Selbst zusammengestellte Senderwellen.
2. **Echtzeit-Suche:**
   * Durch Antippen der Lupe in der AppBar öffnet sich das animierte Suchfeld.
   * Durchsucht Sendername, Frequenz, Stadt und Stream-URL gleichzeitig.

### 5.2 Playlist-Verwaltung
1. **Neue Playlist anlegen:**
   * In den Tab **Playlists** wechseln ➔ Button *"Neue Playlist"* antippen.
   * Name eingeben (z.B. *"Arbeit & Fokus"*), Beschreibung verfassen und Themenfarbe wählen.
2. **Sender zu Playlists hinzufügen:**
   * Bei jedem Sender das 3-Punkte-Menü (⋮) antippen ➔ *"Zu Playlist hinzufügen"*.
   * Gewünschte Playlist(s) ankreuzen oder direkt eine neue erstellen.
3. **Reihenfolge ändern (Drag & Drop):**
   * In der Playlist-Detailansicht das Zieh-Symbol (≡) auf der linken Seite gedrückt halten und den Sender an die gewünschte Position verschieben.
4. **Sender entfernen:**
   * Den Sender in der Liste nach links wischen (*Swipe to delete*).

### 5.3 Streaming- & High-End Export Studio
Das Export-Studio ermöglicht das Sichern und Konvertieren von Streams in Studio-Qualität:
1. **Dialog öffnen:**
   * Über das Download-Symbol (⬇) in der AppBar, das 3-Punkte-Menü eines Senders oder die Playlist-Aktion *"Playlist als Stream exportieren"*.
2. **Titel auswählen:**
   * Einen einzelnen Sender oder mehrere Titel per Checkbox auswählen.
   * Über den Play-Button neben jedem Titel kann der Stream zur Kontrolle direkt vorgehört werden.
3. **Format wählen:**
   * **MP3 Studio (320 kbps):** Höchste MP3-Qualität, ideal für USB-Sticks und Autoradios.
   * **FLAC Lossless (24-Bit / 48 kHz):** Verlustfreie Studioqualität für audiophile Hi-Fi-Ketten.
   * **AAC Master (256 kbps):** Glasklare Höhen bei kompakter Größe.
   * **WAV PCM (1411 kbps):** Unkomprimiertes Roh-Audio.
   * **M3U8 / PLS Stream Playlist:** Universelle Streaming-Playlist-Dateien für VLC, Sonos, Kodi, iTunes etc.
4. **Export ausführen:**
   * Bei Audio-Dateien gewünschte Mitschnitt-Dauer einstellen (15–180 Sekunden).
   * Button *"Export starten"* antippen.
   * Nach Abschluss kann der Dateipfad mit *"Pfad kopieren"* in die Zwischenablage kopiert werden.

### 5.4 Equalizer & Audio-Tuning (Hi-Fi Studio)
* Im MiniPlayer, in der Desktop Player Bar oder im Menü auf **Equalizer** tippen.
* **Master-Klangprozessor:** Oben über den leuchtenden Power-Schalter aktivieren/deaktivieren (`AKTIV` / `BYPASS`). Durch Ziehen eines Reglers oder Wählen eines Presets aktiviert sich der Equalizer automatisch.
* **Interaktive Frequenzgang-Kurve:** Visualisiert alle 5 Bänder in Echtzeit als leuchtende Spline-Kurve mit animiertem Live-Spektrum im Hintergrund.
* **5-Band Vertikal-Mischpult:** Vertikale Studio-Fader für *60 Hz (Bass)*, *230 Hz (Tiefmitten)*, *910 Hz (Mitten)*, *3.6 kHz (Höhen)* und *14 kHz (Superhöhen)* von `-12 dB` bis `+12 dB` in präzisen `0.5 dB`-Schritten. Ein Tipp auf das digitale dB-Badge setzt das jeweilige Band sofort auf `0.0 dB` zurück.
* **Klangprofile (Presets):** Visuelle Karten mit Mini-Kurven-Vorschau (*Normal*, *Sprache (News)*, *Bass Boost*, *Höhen Boost*, *Pop / Rock*, *Benutzerdefiniert*).

### 5.5 Einschlaf-Timer (Sleep-Timer)
* Im Seitenmenü (Drawer) auf **Einschlaf-Timer** tippen.
* Zeitspanne festlegen (z.B. 15, 30, 45, 60 Minuten oder frei wählbar).
* Optional: Option *"App nach Ablauf beenden"* aktivieren, um Akku zu schonen (auf Mobile-Plattformen).

### 5.6 Farbthemen & UI-Individualisierung
* Unter **Einstellungen ➔ Screen-Farben** kann für jeden Bildschirm (Alle, Top 20, Favoriten, Playlists) eine eigene Primärfarbe aus einer 12-teiligen Schweizer Farbpalette gewählt werden.
* Über *"Farben auf Standard zurücksetzen"* werden die Schweizer Originalfarben wiederhergestellt.

### 5.7 Automatische Stream-Prüfung & Auto-Recovery
* **Hintergrund-Health-Check:** Beim Start prüft die App im Hintergrund die wichtigsten Favoriten und Top-Sender auf Erreichbarkeit.
* **Auto-Recovery beim Abspielen:** Ist eine Stream-URL veraltet oder offline (z.B. nach einem Server-Umzug eines Radiosenders), sucht Suisse Radio automatisch über die `radio-browser.info`-Datenbank eine aktuelle, funktionierende Stream-URL, speichert sie lokal ab und startet die Wiedergabe nahtlos.
* **Manuelle Prüfung:** Über das 3-Punkte-Menü eines Senders (*„Stream prüfen & reparieren“*) oder den Button **Stream-Check** im Now-Playing-Sheet lässt sich jeder Sender jederzeit manuell testen (inkl. Latenzanzeige in ms).

---

## 6. Webapplikation (Browser & PWA)

Suisse Radio steht neben Android und iOS auch als vollwertige **Webapplikation** zur Verfügung – ohne Installation, direkt im Browser auf Desktop, Laptop, Tablet und Smartphone.

### 6.1 Aufruf & unterstützte Browser
* **Direkt-URL:** [https://roberthoferzuerich-alt.github.io/Suisse-Radio/](https://roberthoferzuerich-alt.github.io/Suisse-Radio/)
* **Portfolio-Zugang:** Über die Projektkarte *Suisse Radio* im [Portfolio Showcase](https://roberthoferzuerich-alt.github.io/portfolio/) per Button **„🌐 WebApp öffnen“**.
* **Empfohlene Browser:** Google Chrome, Microsoft Edge, Mozilla Firefox, Apple Safari (jeweils aktuelle Version).

### 6.2 Responsive Desktop-Oberfläche & Station-Grid
Auf breiteren Bildschirmen (Tablet im Querformat, Laptop, Desktop-Monitor) passt sich die Webapplikation automatisch an:
* **Kachel-Ansicht (Station Grid):** Statt einer schmalen Liste werden die Sender übersichtlich in einem mehrspaltigen Kachel-Raster (`StationGridCard`) mit Logo, Hörerzahl, Stadt/Frequenz und Direkt-Aktionen dargestellt.
* **Desktop Player Bar:** Am unteren Bildschirmrand erscheint eine vollwertige Studio-Steuerungsleiste (`DesktopPlayerBar`) mit Senderlogo, Live-Equalizer-Animation, Vor/Zurück, Play/Pause, direktem Lautstärkeregler, Equalizer-Schnellzugriff und HQ-Export-Button.
* **Maus- & Tastaturbedienung:** Alle Regler (z.B. Lautstärke und vertikale Equalizer-Fader) unterstützen flüssiges Ziehen und Klicken mit der Maus.

### 6.3 Installation als Progressive Web App (PWA)
Die Webapplikation kann wie eine native App auf dem Desktop oder Smartphone-Startbildschirm installiert werden:
1. **Desktop (Chrome / Edge):** WebApp öffnen ➔ rechts in der Adressleiste auf das Symbol **„App installieren“** klicken ➔ **Installieren** bestätigen.
2. **Android (Chrome):** Menü (⋮) ➔ **„Zum Startbildschirm hinzufügen“** bzw. **„App installieren“**.
3. **iOS / iPadOS (Safari):** Teilen-Symbol (⬆️) ➔ **„Zum Home-Bildschirm“**.

### 6.4 Datenspeicherung im Browser (`localStorage`)
Da Browser kein natives SQLite-Dateisystem wie Android/iOS verwenden, nutzt Suisse Radio im Web automatisch einen nahtlosen **Web-Persistenz-Modus**:
* **Sender-Katalog & Overrides:** Werden automatisch im Browser-Speicher (`localStorage`) unter dem Schlüssel `suisse_radio_stations_web_v1` zwischengespeichert.
* **Favoriten, Playlists, Equalizer & Farben:** Werden ebenfalls lokal im Browser (`SharedPreferences` ➔ `localStorage`) gesichert und bleiben auch nach dem Schliessen des Tabs erhalten.
* **Hinweis:** Beim Löschen der Browser-Websitedaten oder im privaten/Inkognito-Modus werden diese lokalen Einstellungen zurückgesetzt.

### 6.5 Besonderheiten & Hinweise im Web-Betrieb
* **Browser-Autoplay-Richtlinie:** Moderne Browser erlauben Audio-Wiedergabe erst nach einer ersten Benutzerinteraktion (Klick/Tipp auf einen Sender).
* **Direkter Datei-Export im Browser:** Beim Exportieren von Streams oder Playlists (`M3U8`, `PLS`, Audio-Mitschnitte) löst die Webapplikation direkt einen regulären **Browser-Download** in deinen lokalen *Downloads*-Ordner aus (`stream_export_saver_web.dart`).
* **CORS & HTTPS-Streams:** Aus Sicherheitsgründen erlauben Browser auf HTTPS-Seiten (wie GitHub Pages) ausschliesslich verschlüsselte `HTTPS`-Audio-Streams. Sollte ein Sender im Browser blockiert sein, hilft oft der integrierte **Stream-Check**, um eine aktuelle HTTPS-Alternative zu finden.

---

## 7. Datensicherung, Export & Profil-Migration

### 7.1 Lokaler Speicherort der Exporte
Audiodateien und Playlists werden auf dem Endgerät unter folgendem Pfad gespeichert:
* **Webapplikation (Browser):** Direkt im Standard-**Downloads**-Ordner des Browsers.
* **Android:** `/storage/emulated/0/Android/data/com.example.suisse_radio/files/SuisseRadio_Exports/`
* **Windows Desktop:** `C:\Users\<Benutzer>\Documents\SuisseRadio_Exports\`
* **iOS / macOS:** `~/Documents/SuisseRadio_Exports/`

### 7.2 Manuelles Backup von Favoriten & Playlists
Da alle Konfigurationen in den Standard-Preferences liegen, können diese auf Mobilgeräten im Rahmen des regulären System-Backups (z.B. Google One Backup auf Android, iCloud Backup auf iOS) automatisch gesichert und bei einem Gerätewechsel nahtlos wiederhergestellt werden. Im Web verbleiben die Daten pro Browser-Profil im lokalen `localStorage`.

---

## 8. Datenschutz, Sicherheit & DSGVO/nDSG

| Prinzip | Umsetzung in Suisse Radio |
|---|---|
| **Datensparsamkeit** | Es werden keinerlei personenbezogene Daten erhoben, kein Tracking betrieben und keine Werbe-IDs ausgelesen. |
| **Lokale Speicherung** | Favoriten, Playlists und Einstellungen liegen ausschließlich auf dem Gerät bzw. im lokalen Browser-Speicher (`localStorage`). |
| **Keine Weitergabe** | Stream-Anfragen gehen direkt an die offiziellen Streaming-Server der SRG SSR bzw. der Privatsender (kein Proxy-Logging). |
| **Recht auf Löschung** | Über die App-Einstellungen, das Löschen der App-Daten oder das Leeren der Browser-Websitedaten werden sämtliche Profilinformationen restlos entfernt. |

---

## 9. Technische Referenz & Service-Schicht

Entwickler und Administratoren finden die Kernlogik in folgenden Dateien:

* **Zentraler State Manager:**  
  [`lib/providers/radio_provider.dart`](file:///c:/dev/Flutter/suisse_radio/lib/providers/radio_provider.dart)
* **Playlist-Verwaltung:**  
  [`lib/services/playlist_service.dart`](file:///c:/dev/Flutter/suisse_radio/lib/services/playlist_service.dart)  
  Modell: [`lib/models/playlist.dart`](file:///c:/dev/Flutter/suisse_radio/lib/models/playlist.dart)
* **Favoriten & Einstellungen:**  
  [`lib/services/favorites_service.dart`](file:///c:/dev/Flutter/suisse_radio/lib/services/favorites_service.dart)
* **Stream Health-Check & Auto-Recovery:**  
  [`lib/services/stream_resolver_service.dart`](file:///c:/dev/Flutter/suisse_radio/lib/services/stream_resolver_service.dart)  
  API: [`lib/services/radio_browser_service.dart`](file:///c:/dev/Flutter/suisse_radio/lib/services/radio_browser_service.dart)
* **Audio-Stream & Export-Studio (Mobile + Web):**  
  [`lib/services/stream_export_service.dart`](file:///c:/dev/Flutter/suisse_radio/lib/services/stream_export_service.dart)  
  Plattform-Saver: [`lib/services/stream_export_saver.dart`](file:///c:/dev/Flutter/suisse_radio/lib/services/stream_export_saver.dart), [`stream_export_saver_io.dart`](file:///c:/dev/Flutter/suisse_radio/lib/services/stream_export_saver_io.dart), [`stream_export_saver_web.dart`](file:///c:/dev/Flutter/suisse_radio/lib/services/stream_export_saver_web.dart)  
  UI: [`lib/widgets/stream_export_dialog.dart`](file:///c:/dev/Flutter/suisse_radio/lib/widgets/stream_export_dialog.dart)  
  Formate: [`lib/models/stream_export_format.dart`](file:///c:/dev/Flutter/suisse_radio/lib/models/stream_export_format.dart)
* **Web & Desktop UI-Komponenten:**  
  [`lib/widgets/desktop_player_bar.dart`](file:///c:/dev/Flutter/suisse_radio/lib/widgets/desktop_player_bar.dart)  
  [`lib/widgets/station_grid_card.dart`](file:///c:/dev/Flutter/suisse_radio/lib/widgets/station_grid_card.dart)  
  [`lib/screens/equalizer_screen.dart`](file:///c:/dev/Flutter/suisse_radio/lib/screens/equalizer_screen.dart)  
  PWA-Konfiguration: [`web/index.html`](file:///c:/dev/Flutter/suisse_radio/web/index.html), [`web/manifest.json`](file:///c:/dev/Flutter/suisse_radio/web/manifest.json)
* **Sender-Datenbank (SQLite & Web `localStorage`):**  
  [`lib/services/database_service.dart`](file:///c:/dev/Flutter/suisse_radio/lib/services/database_service.dart)
