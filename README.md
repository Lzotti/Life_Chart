# Life Chart 📈

**Life Chart** è un esperimento sociale in tempo reale.
L'applicazione visualizza un grafico sinusoidale condiviso dove ogni utente è rappresentato da un punto.
- La posizione verticale (Y) è calcolata matematicamente.
- La posizione orizzontale (X) è controllata dall'utente.
- Tutti i movimenti sono sincronizzati in tempo reale con tutti gli altri utenti connessi.

---

## 🛠 Tech Stack (Per chi viene da C++/Python)

Se non avete mai usato Flutter, ecco una mappa rapida per orientarvi:

* **Dart:** Il linguaggio. Immaginatelo come un C++ con Garbage Collection o un Java più moderno. È fortemente tipizzato.
* **Flutter:** Il framework UI. Invece di usare XML/HTML, l'interfaccia è costruita via codice (Widget Tree).
    * *Analogia:* È simile a usare **Qt (QML)** ma con sintassi Dart.
* **Gestione Dipendenze:** Tutto è definito in `pubspec.yaml`.
    * *Analogia:* È il vostro `requirements.txt` (Python) o `CMakeLists.txt` (C++).

### Librerie Principali
* `firebase_core` & `cloud_firestore`: Database NoSQL realtime (il "backend" serverless).
* `shared_preferences`: Salvataggio locale su disco (per mantenere l'ID utente).
* `uuid`: Generazione ID univoci.

---

## 🚀 Guida all'Installazione (Setup Rapido)

Seguite questi passaggi per configurare l'ambiente di sviluppo sul vostro PC.

### 1. Prerequisiti
* Installare [Flutter SDK](https://docs.flutter.dev/get-started/install).
* Editor consigliato: **VS Code** (con estensione "Flutter") o Android Studio.

### 2. Clonare e Installare Dipendenze
Aprite il terminale nella cartella dove volete scaricare il progetto:

```bash
git clone [https://github.com/TUO_USERNAME/life_chart.git](https://github.com/TUO_USERNAME/life_chart.git)
cd life_chart

# Scarica tutte le librerie dal pubspec.yaml (come pip install)
flutter pub get

### 3. Configurazione Database (IMPORTANTE ⚠️)
Il file con le chiavi segrete per collegarsi al database **NON è incluso** su GitHub per sicurezza.
Senza questo file, l'app crasherà all'avvio.

1. Fatevi mandare da **@Leo** il file `google-services.json`.
2. Incollatelo esattamente in questa cartella:
   `android/app/google-services.json`

### 4. Avviare in Debug Mode
Collegate il telefono (con Debug USB attivo) o avviate un emulatore.

```bash
flutter run

---

## 📦 Generare l'APK (Release)
Se volete creare il file installabile da inviare su WhatsApp:

1. Aprite il terminale nel progetto.
2. Lanciate il comando di build ottimizzato:
   ```bash
   flutter build apk --split-per-abi --release

Il file si troverà in build/app/outputs/flutter-apk/ e sarà probabilmente app-arm64-v8a-release.apk

---

## 🗺 Struttura del Codice (`/lib`)
Ho commentato quasi tutto il codice per spiegarvi le logiche:

* **`main.dart`**: L'entry point. Gestisce la finestra, il loop principale e l'input touch.
* **`chart_painter.dart`**: Il motore di rendering. Disegna pixel, linee e cerchi sul Canvas (simile a OpenGL/Canvas HTML5).
* **`firestore_service.dart`**: Gestisce i "tubi" (Streams) di dati in entrata/uscita da Google.
* **`graph_logic.dart`**: Matematica pura (Seno, Coseno, Collisioni).
* **`user_model.dart`**: La struttura dati (Class/Struct) dell'utente.