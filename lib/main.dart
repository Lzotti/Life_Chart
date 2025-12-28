import 'dart:async'; // Per il Timer. In C++ useremmo std::chrono o un thread separato.
import 'package:flutter/material.dart'; // Il framework UI (il nostro "Qt" o "GTK").
import 'package:firebase_core/firebase_core.dart'; // Libreria Core di Google Firebase.
import 'firebase_options.dart'; // Configurazione generata automaticamente.

// Import dei nostri moduli locali
import 'chart_painter.dart';
import 'graph_logic.dart';
import 'user_model.dart';
import 'user_editor.dart';
import 'preferences_service.dart';
import 'firestore_service.dart';

/// MAIN: L'Entry Point dell'applicazione.
/// L'esecuzione parte da qui.
///
/// 'async': Indica che questa funzione può eseguire operazioni che richiedono tempo
/// (come inizializzare il database) senza bloccare l'interfaccia.
/// È simile alle coroutine di Python ('async def') o alle Promises di JS.
void main() async {
  // 1. Inizializzazione Motore
  // In Flutter, dobbiamo assicurarci che il binding con la grafica nativa (Android/iOS)
  // sia pronto prima di lanciare codice asincrono nel main.
  WidgetsFlutterBinding.ensureInitialized(); 

  // 2. Setup Database
  // 'await': Mette in pausa l'esecuzione di QUESTA funzione finché l'operazione non finisce.
  // Non blocca il thread principale, ma sospende l'esecuzione in modo "non-bloccante".
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // 3. Lancio UI
  // runApp prende il "Widget Radice" e lo attacca allo schermo.
  // Da qui in poi, Flutter prende il controllo del Loop di Rendering (il "Game Loop").
  runApp(const LifeChartApp());
}

/// WIDGET STATELESS (Senza Memoria)
/// Rappresenta una configurazione statica. Una volta disegnato, non cambia mai.
/// È utile per contenitori, layout o la radice dell'app.
class LifeChartApp extends StatelessWidget {
  // 'const': Costruttore costante compile-time (ottimizzazione forte in Dart).
  // 'super.key': Passa la chiave al costruttore della classe padre (simile a super() in Python).
  const LifeChartApp({super.key});

  // build(): Questo metodo viene chiamato dal framework quando deve disegnare.
  // Non disegna pixel direttamente, ma restituisce un "albero di widget" (descrizione dell'UI).
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Life Chart',
      // Definiamo il tema globale (colori, font).
      theme: ThemeData(brightness: Brightness.dark, primarySwatch: Colors.teal),
      // 'home': La prima schermata che viene mostrata.
      home: const ChartScreen(),
    );
  }
}

/// WIDGET STATEFUL (Con Memoria)
/// Questo widget è diviso in due classi:
/// 1. La configurazione (ChartScreen) che è immutabile.
/// 2. Lo stato (_ChartScreenState) che persiste nel tempo e contiene i dati variabili.
class ChartScreen extends StatefulWidget {
  const ChartScreen({super.key});

  // Crea l'oggetto State collegato.
  // È come istanziare la classe che contiene la logica vera e propria.
  @override
  State<ChartScreen> createState() => _ChartScreenState();
}

/// LO STATO
/// Qui risiede tutta la logica dinamica.
/// Le variabili qui dentro sopravvivono ai ridisegni dei frame.
class _ChartScreenState extends State<ChartScreen> {
  
  // --- VARIABILI DI STATO ---
  
  // Modello dati dell'utente locale.
  // 'User' è la nostra classe custom (definita in user_model.dart).
  User currentUser = User(
    id: 'temp_id',       // ID temporaneo, verrà sovrascritto dal caricamento
    name: '',            // Nome vuoto indica che dobbiamo chiedere "Chi sei?"
    color: Colors.tealAccent, 
    normalizedX: null,   // null = Fuori dal grafico (come nullptr in C++ o None in Python)
  );

  // Flag per gestire l'interazione touch (Drag & Drop)
  bool _isDragging = false; 

  // Istanziamo i servizi.
  // 'final' è simile a 'const' in C++ per i puntatori:
  // l'oggetto puntato può cambiare stato interiore, ma il puntatore '_prefs' non può essere riassegnato.
  final _prefs = PreferencesService(); // Gestore salvataggio locale (File)
  final _cloud = FirestoreService();   // Gestore salvataggio remoto (Cloud)

  // Timer per il "Debounce" (spiegato dopo nella funzione _updatePosition).
  // Il '?' indica che la variabile può essere null.
  Timer? _debounce;

  // --- CICLO DI VITA (LIFECYCLE) ---

  // initState(): Chiamato UNA sola volta quando il widget viene creato.
  // È il posto giusto per inizializzazioni (simile al costruttore, ma collegato all'albero UI).
  @override
  void initState() {
    super.initState();
    _loadData(); // Avviamo il caricamento asincrono dei dati
  }

  // dispose(): Chiamato quando il widget viene distrutto (es. cambio pagina).
  // Simile al Distruttore (~Class) in C++. Fondamentale per pulire risorse (Timer, Stream).
  @override
  void dispose() {
    _debounce?.cancel(); // Se il timer esiste, lo fermiamo.
    super.dispose();
  }

  // --- LOGICA ASINCRONA ---

  // Carica i dati salvati sul telefono.
  // Restituisce un 'Future<void>', cioè una promessa che l'operazione finirà.
  Future<void> _loadData() async {
    // await: aspettiamo che il disco risponda.
    User? savedUser = await _prefs.loadUser();

    // Logica di controllo: Abbiamo un utente valido salvato?
    if (savedUser != null && savedUser.name.isNotEmpty) {
      // CASO A: Utente esistente.
      // setState(): COMANDO DI FLUTTER.
      // Dice al framework: "Ho cambiato dei dati, per favore ridisegna l'interfaccia (chiama build())".
      // Senza setState, le variabili cambiano ma lo schermo non si aggiorna.
      setState(() {
        currentUser = savedUser;
      });
    } else {
      // CASO B: Nuovo utente (o incompleto).
      if (savedUser != null) {
          setState(() { currentUser = savedUser; }); // Recuperiamo almeno l'ID generato
      }

      // TRUCCO: addPostFrameCallback.
      // Non possiamo aprire un Dialog MENTRE Flutter sta disegnando (build).
      // Questa funzione mette in coda l'azione "mostra dialog" per eseguirla
      // subito dopo che il primo frame è stato renderizzato.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showWelcomeDialog();
      });
    }
  }

  // --- INTERFACCIA UTENTE (Dialog) ---

  void _showWelcomeDialog() {
    showDialog(
      context: context, // Il contesto serve a Flutter per sapere "dove" disegnare il dialog nell'albero.
      barrierDismissible: false, // L'utente NON può chiudere cliccando fuori (deve compilare).
      builder: (context) {
        // PopScope: Intercetta il tasto "Indietro" di Android.
        return PopScope(
          canPop: false, // Blocca l'uscita.
          child: Dialog(
            backgroundColor: Colors.grey[900],
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              // UserEditor è un nostro widget custom.
              child: UserEditor(
                initialUser: currentUser,
                // Callback (Closure/Lambda): Cosa fare quando l'utente preme Salva.
                onSave: _handleProfileUpdate,
              ),
            ),
          ),
        );
      },
    );
  }

  // Funzione helper chiamata quando si salva il profilo
  void _handleProfileUpdate(String newName, Color newColor) {
    setState(() {
      currentUser.name = newName;
      currentUser.color = newColor;
    });
    
    _prefs.saveUser(currentUser); // Persistenza su disco
    _cloud.saveUserToCloud(currentUser); // Persistenza su Cloud (importante aggiornare anche lì)
    
    Navigator.of(context).pop(); // Chiude il dialog
  }

  // --- CORE LOGIC (Movimento) ---

  // Aggiorna la posizione X dell'utente.
  void _updatePosition(double localX, double width) {
    // .clamp: Matematica di base, assicura che X sia tra 0.0 e width.
    double clampedX = localX.clamp(0.0, width);
    
    // Aggiornamento LOCALE (immediato, per fluidità a 60fps)
    setState(() {
      // Normalizziamo: convertiamo i pixel (es. 500px) in percentuale (es. 0.5)
      // così funziona su schermi di qualsiasi dimensione.
      currentUser.normalizedX = clampedX / width;
    });
    
    // Salvataggio su disco (sicurezza)
    _prefs.saveUser(currentUser);

    // --- LOGICA DEBOUNCE (Salvataggio Cloud Ottimizzato) ---
    // Problema: _updatePosition viene chiamata 60 volte al secondo mentre trascini.
    // Non vogliamo fare 60 chiamate al server (costoso e lento).
    
    // Soluzione: Ogni volta che questa funzione viene chiamata, ANNULLIAMO il timer precedente.
    // sintassi '?.': se _debounce è null, non fa nulla. Se esiste, chiama cancel().
    if (_debounce?.isActive ?? false) _debounce!.cancel();

    // Creiamo un NUOVO timer che partirà tra 500ms.
    // Se l'utente muove ancora il dito prima di 500ms, questo timer verrà ucciso dalla riga sopra.
    // Risultato: La chiamata al server parte solo quando l'utente si ferma per mezzo secondo.
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _cloud.saveUserToCloud(currentUser); 
    });
  }

  // --- GESTIONE TOUCH (Input System) ---
  
  // PanStart: L'utente ha appoggiato il dito e iniziato a muovere.
  void _onPanStart(DragStartDetails details, double width, double height) {
    Offset touchPos = details.localPosition; // Coordinate X,Y del tocco locale al widget

    // Calcoliamo dove si trova la linea del grafico in quel punto X.
    double graphY = GraphLogic.calculateY(touchPos.dx, width, height);
    Offset graphPos = Offset(touchPos.dx, graphY);

    // Hit Testing: Controlliamo se il dito è vicino alla linea (entro 120 pixel).
    bool isClose = GraphLogic.isNearGraph(touchPos, graphPos, 120.0);

    if (isClose) {
      _isDragging = true; // "Agganciato"
      _updatePosition(touchPos.dx, width);
    } else {
      _isDragging = false; // Tocco ignorato
    }
  }

  // PanUpdate: L'utente sta trascinando il dito.
  void _onPanUpdate(DragUpdateDetails details, double width) {
    if (!_isDragging) return; // Se non abbiamo agganciato all'inizio, usciamo.

    // Aggiorniamo la posizione.
    _updatePosition(details.localPosition.dx, width);
  }

  // PanEnd: L'utente ha alzato il dito.
  void _onPanEnd(DragEndDetails details) {
    _isDragging = false;
  }

  // TapUp: Click singolo (senza trascinamento).
  void _onTapUp(TapUpDetails details, double width, double height) {
    Offset touchPos = details.localPosition;
    double graphY = GraphLogic.calculateY(touchPos.dx, width, height);
    Offset graphPos = Offset(touchPos.dx, graphY);

    // Anche per il click controlliamo la distanza.
    if (GraphLogic.isNearGraph(touchPos, graphPos, 120.0)) {
       _updatePosition(touchPos.dx, width);
    }
  }

  // --- RENDERING (La "View") ---

  // Questo metodo costruisce l'albero dei widget ogni volta che chiamiamo setState.
  @override
  Widget build(BuildContext context) {
    // Scaffold: La struttura base di una pagina Android (AppBar, Drawer, Body).
    return Scaffold(
      appBar: AppBar(title: const Text("Life Chart")),

      // Drawer: Il menu laterale a scomparsa.
      drawer: Drawer(
        backgroundColor: Colors.grey[900],
        child: SafeArea(
          // Riutilizziamo il nostro widget UserEditor.
          child: UserEditor(
            initialUser: currentUser,
            onSave: _handleProfileUpdate,
          ),
        ),
      ),

      // Body: Il contenuto principale.
      body: Container(
        color: Colors.black,
        // LayoutBuilder: Ci fornisce le dimensioni ESATTE (constraints) disponibili per disegnare.
        // Utile perché non conosciamo a priori la grandezza dello schermo.
        child: LayoutBuilder(
          builder: (context, constraints) {
            double w = constraints.maxWidth;
            double h = constraints.maxHeight;

            // GestureDetector: Widget invisibile che cattura input (tap, drag, scale).
            return GestureDetector(
              // HitTestBehavior.opaque: FONDAMENTALE.
              // Dice a Flutter: "Cattura i tocchi anche se tocchi lo sfondo nero vuoto".
              // Senza questo, i tocchi verrebbero catturati solo se clicchi esattamente sopra un pixel colorato.
              behavior: HitTestBehavior.opaque, 
              
              // Colleghiamo le nostre funzioni agli eventi.
              onPanStart: (details) => _onPanStart(details, w, h),
              onPanUpdate: (details) => _onPanUpdate(details, w),
              onPanEnd: (details) => _onPanEnd(details),
              onTapUp: (details) => _onTapUp(details, w, h),
              
              // StreamBuilder: IL CUORE DEL MULTIPLAYER.
              // Ascolta uno "Stream" (flusso continuo di dati, come un WebSocket o una pipe).
              // Ogni volta che Firebase manda nuovi dati, il 'builder' viene rieseguito automaticamente.
              child: StreamBuilder<List<User>>(
                stream: _cloud.getUsersStream(), // Il "tubo" da ascoltare
                builder: (context, snapshot) {
                  // snapshot.data contiene i dati arrivati dal server.
                  // '?? []' significa: se è null (sto ancora caricando), usa una lista vuota.
                  final otherUsers = snapshot.data ?? [];

                  // CustomPaint: Widget che ci permette di disegnare a basso livello (Canvas).
                  return CustomPaint(
                    size: Size(w, h),
                    painter: LifeChartPainter(
                      user: currentUser, // Passiamo noi stessi (disegnati subito, zero lag)
                      others: otherUsers, // Passiamo gli altri (disegnati quando arrivano dal cloud)
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );    
  }
}