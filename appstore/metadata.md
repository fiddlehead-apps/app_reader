# App Store Connect – Sola Reader

Texte zum Einfügen in App Store Connect. Zeichenlimits sind geprüft (Name/Untertitel 30, Werbetext 170, Keywords 100 Bytes, Beschreibung 4000).

## Allgemein

| Feld | Wert |
| --- | --- |
| Bundle-ID | `eu.fiddlehead.sola.reader` |
| SKU | `eu.fiddlehead.sola.reader` |
| Plattformen | iPhone, iPad |
| Primärsprache | Deutsch (weitere: Englisch) |
| Kategorie | Produktivität (Productivity) |
| Zweite Kategorie | Dienstprogramme (Utilities) |
| Preis | Kostenlos |
| Copyright | 2026 Christoph Schneider |
| Support-URL | https://fiddlehead.eu/sola-reader/support/ |
| Marketing-URL | https://fiddlehead.eu/sola-reader/ |
| Datenschutz-URL | https://fiddlehead.eu/sola-reader/privacy/ |
| Verschlüsselung | Im Info.plist erledigt (`ITSAppUsesNonExemptEncryption = NO`) |

## App-Datenschutz

Datenschutzangaben: „Daten werden nicht erfasst“ („Data Not Collected“). Die App schickt nichts an eigene Server und hat kein Konto. Sie liest nur den Ordner, den man auswählt. Bilder aus dem Internet, die eine Notiz einbettet, lädt die Web-Ansicht direkt vom jeweiligen Server, wie ein Browser – das ist keine Datenerfassung durch dich, steht aber in der Datenschutzerklärung.

Keine Markennamen anderer Apps (z. B. Obsidian) in Name, Untertitel, Keywords oder Beschreibung: Apple lehnt das ab (Richtlinie 2.3.7). Die Wiki-Link-Syntax `[[Notiz]]` zu nennen ist in Ordnung.

## Altersfreigabe

Alle Fragen „Nein/Keine“ → 4+. Die App zeigt nur Notizen, die die Nutzerin bzw. der Nutzer selbst auswählt; sie hat keinen Webbrowser (Web-Links öffnen sich in Safari).

## Texte, Screenshots, Prüfungshinweise

Die Texte liegen als einzelne Dateien im fastlane-Format, eine Datei pro Feld und Sprache. Sie sind die einzige Quelle: hier ändern, dann hochladen. `fastlane check` prüft die Zeichenlimits und die Screenshots (Größe, kein Alphakanal).

| Was | Datei |
| --- | --- |
| Name (30 Zeichen) | `metadata/<sprache>/name.txt` |
| Untertitel (30) | `metadata/<sprache>/subtitle.txt` |
| Werbetext (170) | `metadata/<sprache>/promotional_text.txt` |
| Keywords (100 Bytes) | `metadata/<sprache>/keywords.txt` |
| Beschreibung (4000) | `metadata/<sprache>/description.txt` |
| Support-, Marketing-, Datenschutz-URL | `metadata/<sprache>/support_url.txt`, `marketing_url.txt`, `privacy_url.txt` |
| Neu in dieser Version (ab 1.1) | `metadata/<sprache>/release_notes.txt` (anlegen) |
| Copyright, Kategorien, Rechte an Inhalten | `metadata/copyright.txt`, `primary_category.txt`, `secondary_category.txt`, `content_rights.txt` |
| Altersfreigabe (alles „Keine“/„Nein“ → 4+) | `metadata/age_rating.json` |
| Hinweise für die Prüfung | `metadata/review_information/notes.txt` |
| Kontakt für die Prüfung | `metadata/review_information/first_name.txt`, `last_name.txt`, `email_address.txt`; die Telefonnummer steht bewusst nicht im Repo (öffentlich), sondern in `ASC_REVIEW_PHONE` |

`<sprache>` ist `de-DE` (Primärsprache) oder `en-US`.

### Screenshots

In `screenshots/<sprache>/`, je Gerät in der Reihenfolge der Dateinamen. Größen: iPhone 6,9" (1320 × 2868), iPad 13" (2064 × 2752).

1. Startbildschirm
2. Ordnerbaum der Beispielnotizen
3. Notiz „Willkommen“ / „Welcome“
4. Notiz „Gartenplan“ / „Garden plan“ im Dark Mode

Entstanden im Simulator (iPhone 18 Pro Max, iPad Pro 13-inch) mit den eingebauten Beispielnotizen: Debug-Build mit dem Startargument `-debugOpen <Pfad>` (siehe `RootView.openDebugScreen`; im Release-Build nicht enthalten), Statusleiste 9:41. Der Simulator speichert PNGs mit Alphakanal, den App Store Connect ablehnt: danach `swift tools/noalpha.swift appstore/screenshots/*/*.png`.

### Hochladen mit fastlane

Einmalig: API-Schlüssel (Rolle „App Manager“) nach `~/.appstoreconnect/`, nie ins Repo; in `~/.zshrc` `ASC_KEY_ID`, `ASC_ISSUER_ID` und `ASC_REVIEW_PHONE` (siehe `fastlane/Fastfile`). Dann im Repo:

```bash
fastlane build                          # ./build.sh --testflight
fastlane metadata                       # Texte, Screenshots, Altersfreigabe, Prüfungshinweise
fastlane select_build build:<nummer>    # Build der Version zuweisen (wartet auf die Verarbeitung)
fastlane status                         # Versionen, Zustand, zugewiesener Build, letzte Uploads
```

Nichts davon reicht zur Prüfung ein. `fastlane pricing` setzt einmalig „kostenlos, alle Länder“. Nicht über die API: App anlegen, App-Datenschutz („Daten werden nicht erfasst“).

## Vor dem Einreichen

Erledigt (5.12.2026):

- [x] Bundle-ID `eu.fiddlehead.sola.reader` im Developer-Portal registriert.
- [x] Website: fiddlehead.eu/sola-reader/ mit Datenschutz- und Support-Seite ist online.

Noch zu tun:

1. **App in App Store Connect anlegen** (geht nicht über den API-Schlüssel): Apps → + → Neue App → iOS, Name „Sola Reader“, Primärsprache Deutsch, Bundle-ID `eu.fiddlehead.sola.reader`, SKU `eu.fiddlehead.sola.reader`, Zugriff: voll. Ist der Name vergeben, z. B. „Sola Reader – Markdown“ und `metadata/<sprache>/name.txt` anpassen.
2. `fastlane build`, dann `fastlane metadata`, `fastlane pricing` (kostenlos, alle Länder), dann `fastlane select_build build:<nummer, die build ausgibt>`.
3. **App-Datenschutz:** „Daten werden nicht erfasst“ → Veröffentlichen.
4. In TestFlight kurz prüfen (siehe `TestFlight/GUIDE.md`), dann „Zur Prüfung hinzufügen“.

Nach der Freigabe: App-Store-Link auf fiddlehead.eu eintragen (`appstore:` in `_data/apps.yml`, Eintrag `sola-reader`) und Release taggen.
