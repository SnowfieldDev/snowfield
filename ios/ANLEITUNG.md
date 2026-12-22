# SNOWFIELD als iPhone-App (IPA)

## 1. Dateien ins GitHub-Repository hochladen
In dein Spiel-Repository (das mit `index.html` für GitHub Pages):

- Ordner **`ios/`** komplett hochladen
- Datei **`.github/workflows/ios-ipa.yml`** anlegen
  (Tipp im Browser: *Add file → Create new file*, als Namen `.github/workflows/ios-ipa.yml` eintippen und den Inhalt einfügen)

## 2. App bauen lassen
GitHub → **Actions** → **iOS-App (IPA) bauen** → **Run workflow**.
Nach ca. 5–10 Minuten unten bei **Artifacts** → **Snowfield-IPA** herunterladen (ZIP entpacken → `Snowfield.ipa`).

Bei jeder Änderung an `index.html` baut GitHub automatisch eine neue IPA mit der neuesten Spielversion.

## 3. Aufs iPhone installieren
Die IPA ist nicht signiert (das geht nur mit Apple-Konto). Installieren mit:

- **Sideloadly** (Windows/Mac): iPhone per Kabel anschließen, `Snowfield.ipa` hineinziehen, Apple-ID eingeben, Start.
- oder **AltStore**.

Danach am iPhone: *Einstellungen → Allgemein → VPN & Geräteverwaltung* → deiner Apple-ID vertrauen.
Ab iOS 16: *Einstellungen → Datenschutz & Sicherheit → Entwicklermodus* einschalten.

Mit einer kostenlosen Apple-ID läuft die App **7 Tage**, dann einfach erneut mit Sideloadly installieren (Spielstand bleibt).

## Hinweise
- Bundle-ID ändern: in `ios/CMakeLists.txt` bei `APP_BUNDLE_ID`.
- App-Symbol: `ios/Assets.xcassets/AppIcon.appiconset/icon-1024.png` (1024×1024) ersetzen.
- Fehlersuche: iPhone per Kabel an einen Mac, Safari → Entwickler → iPhone → Snowfield.
