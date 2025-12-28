import 'package:flutter/material.dart';
import 'graph_logic.dart';
import 'user_model.dart';

/// CUSTOM PAINTER
/// Questa classe è il nostro "Motore di Rendering".
/// In C++ (Qt) sarebbe l'equivalente di sovrascrivere `paintEvent(QPaintEvent*)`
/// e usare un `QPainter`.
/// In Python (PyGame) sarebbe il ciclo di disegno sul `Surface`.
///
/// CustomPainter lavora a basso livello direttamente sulla GPU (tramite Skia).
class LifeChartPainter extends CustomPainter {

  // Dati in input per il disegno.
  // Sono 'final' perché il Painter viene ricreato ogni volta che i dati cambiano.
  final User user;         // L'utente locale (disegnato sopra tutti)
  final List<User> others; // Lista degli altri utenti (dal cloud)

  // Costruttore con parametri nominali.
  // 'const []' è un'ottimizzazione Dart: crea una lista vuota immutabile a compile-time.
  LifeChartPainter({
    required this.user, 
    this.others = const []
  });

  // METODO PAINT: Il cuore del rendering.
  // Viene chiamato dal framework ogni volta che il sistema grafico è pronto (es. 60fps).
  // canvas: La tela su cui disegnare (simile al Context di HTML5 o QPainter).
  // size: Le dimensioni esatte (width, height) disponibili in questo momento.
  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final centerY = size.height / 2;      

    // 1. Configurazione dei "Pennelli" (Paint objects)
    // L'operatore '..' (Cascade Operator) è molto comodo in Dart.
    // In C++ dovresti fare:
    //    Paint p; p.setColor(...); p.setStrokeWidth(...);
    // In Dart '..' esegue il metodo e restituisce l'oggetto stesso, permettendo il concatenamento.
    final axisPaint = Paint()
      ..color = Colors.grey.withOpacity(0.5)
      ..strokeWidth = 1.0;
    
    // 2. Disegno degli Assi (Linee semplici)
    // Offset(x, y) è un semplice vettore 2D (struct Point).
    canvas.drawLine(Offset(centerX, 0), Offset(centerX, size.height), axisPaint);
    canvas.drawLine(Offset(0, centerY), Offset(size.width, centerY), axisPaint);

    // 3. Preparazione della Curva (Path)
    // Un Path è un oggetto vettoriale complesso (curve Bezier, linee, etc).
    final path = Path();
    final curvePaint = Paint()
      ..color = Colors.blueAccent
      ..style = PaintingStyle.stroke // Solo contorno (fil di ferro), niente riempimento
      ..strokeWidth = 3.0;

    // Algoritmo di disegno della sinusoide
    // Ottimizzazione: Incrementiamo x di 2 pixel alla volta.
    // Disegnare ogni singolo pixel (x++) sarebbe sprecato e più lento.
    bool isFirst = true;
    for (double x = 0; x <= size.width; x += 2) {
      // Usiamo la nostra classe statica matematica per calcolare la Y
      double y = GraphLogic.calculateY(x, size.width, size.height);
      
      if (isFirst) {
        path.moveTo(x, y); // Alza la penna e vai al punto di inizio
        isFirst = false;
      } else {
        path.lineTo(x, y); // Traccia una linea fino al nuovo punto
      }
    }
    // Disegna tutto il percorso in un colpo solo (molto efficiente per la GPU)
    canvas.drawPath(path, curvePaint);

    // --- 4. DISEGNO GLI ALTRI UTENTI ---
    // Iteriamo sulla lista (come 'for u in others:' in Python o 'for(auto& u : others)' in C++)
    for (var otherUser in others) {
      // Controllo ID: Non disegno me stesso "dal cloud" per evitare l'effetto fantasma/doppione.
      if (otherUser.id == user.id) continue;
      
      // Safety check: Se il dato è corrotto o incompleto (null), saltiamo.
      if (otherUser.normalizedX == null) continue;

      // Chiamata alla funzione helper privata
      _paintUser(canvas, size, otherUser, isMe: false);
    }

    // --- 5. DISEGNO ME STESSO ---
    // Mi disegno per ultimo (Painter's Algorithm) così appaio "sopra" gli altri (z-index più alto).
    if (user.normalizedX != null) {
      _paintUser(canvas, size, user, isMe: true);
    }
  }

  // HELPER FUNCTION (Privata, inizia con underscore)
  // Serve per evitare codice duplicato ("DRY Principle").
  // {required bool isMe}: Parametro nominale obbligatorio per chiarezza.
  void _paintUser(Canvas canvas, Size size, User u, {required bool isMe}) {
      // Conversione da coordinate normalizzate (0.0 - 1.0) a pixel schermo
      double px = u.normalizedX! * size.width;
      double py = GraphLogic.calculateY(px, size.width, size.height);
      final pos = Offset(px, py);

      // Logica condizionale ternaria (uguale a C/C++)
      // Gli altri sono trasparenti (0.6 opacity)
      final paintColor = isMe ? u.color : u.color.withOpacity(0.6);
      
      final userPaint = Paint()..color = paintColor..style = PaintingStyle.fill;
      
      // Disegno il pallino
      canvas.drawCircle(pos, 10.0, userPaint);
      
      if (isMe) {
        // Aggiungo un "outline" bianco solo per il mio utente per distinguerlo
        canvas.drawCircle(pos, 3.0, Paint()..color = Colors.white); 
      }

      // --- RENDERING DEL TESTO ---
      // Nota per chi viene da Python/Matplotlib:
      // Scrivere testo su un Canvas di basso livello è verboso.
      // Non basta fare 'drawText'. Bisogna:
      // 1. Definire lo stile (TextSpan)
      // 2. Creare un "pittore di testo" (TextPainter)
      // 3. Calcolare il layout (dimensioni) -> .layout()
      // 4. Dipingere -> .paint()
      
      final textSpan = TextSpan(
        text: u.name,
        style: TextStyle(
          color: isMe ? Colors.white : Colors.white70, 
          fontSize: 12, 
          fontWeight: isMe ? FontWeight.bold : FontWeight.normal
        ),
      );
      
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr, // Left-to-Right
      );
      
      // Calcola quanto spazio occupa il testo (obbligatorio prima di disegnare)
      textPainter.layout(minWidth: 0, maxWidth: size.width);
      
      // Disegna il testo centrato sopra il pallino (offsetting manuale)
      textPainter.paint(canvas, Offset(pos.dx - (textPainter.width / 2), pos.dy - 25));
  }

  // METODO SHOULD REPAINT
  // Ottimizzazione Grafica.
  // Flutter chiede: "I dati sono cambiati? Devo sprecare cicli CPU/GPU per ridisegnare?"
  // Ritorna true = Ridisegna. Ritorna false = Usa l'immagine cacheata del frame precedente.
  @override
  bool shouldRepaint(covariant LifeChartPainter oldDelegate) {
    // Qui stiamo dicendo: "Ridisegna se mi sono mosso IO o se ho cambiato nome".
    // NOTA: Per il multiplayer perfetto, dovremmo controllare anche se 'others' è cambiato.
    // Dato che 'others' arriva da uno stream continuo, spesso si ritorna semplicemente 'true'.
    return oldDelegate.user.normalizedX != user.normalizedX ||
           oldDelegate.user.name != user.name ||
           true; // <-- Hack temporaneo: forziamo il ridisegno sempre per vedere gli altri muoversi fluidi.
  }
}