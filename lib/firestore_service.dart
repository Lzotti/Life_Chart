import 'package:cloud_firestore/cloud_firestore.dart';
import 'user_model.dart';

/// CLASSE DI SERVIZIO (Data Access Layer)
/// Questa classe incapsula tutta la logica di comunicazione con il database.
/// Il resto dell'app non deve sapere che usiamo Firebase, JSON o HTTP.
///
/// In C++: Pattern DAO (Data Access Object) o un NetworkManager.
/// In Python: Un modulo che usa 'requests' o un driver SQL (es. SQLAlchemy).
class FirestoreService {
  
  // SINGLETON & ISTANZA
  // FirebaseFirestore.instance è un Singleton gestito dalla libreria.
  // Mantiene una singola connessione socket aperta coi server di Google.
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Costante statica per evitare typo nel nome della tabella ("collection").
  static const String collectionName = 'users';

  // --- SCRITTURA DATI (Async / Future) ---

  /// Invia i dati dell'utente al cloud.
  /// 
  /// Ritorna 'Future<void>'.
  /// In Python: async def save_user(...) -> None
  /// In C++: std::future<void>
  /// Significa: "Ti prometto che lo farò, ma ci vorrà del tempo. Non bloccare la UI intanto."
  Future<void> saveUserToCloud(User user) async {
    try {
      // 1. _db.collection: Seleziona la cartella "users".
      // 2. .doc(user.id): Seleziona il file con quel preciso ID.
      // 3. .set(...): Scrive i dati.
      //
      // SetOptions(merge: true) è FONDAMENTALE.
      // Funziona come un "UPSERT" in SQL:
      // - Se il documento non esiste, lo crea.
      // - Se esiste, aggiorna SOLO i campi che gli passo, lasciando invariati gli altri.
      // Senza 'merge: true', sovrascriverebbe tutto cancellando eventuali campi extra.
      await _db.collection(collectionName).doc(user.id).set(
        user.toMap(), // Serializziamo l'oggetto in JSON/Map
        SetOptions(merge: true)
      );
    } catch (e) {
      // Gestione errori (es. niente internet, permessi negati)
      print("Errore durante il salvataggio cloud: $e");
    }
  }

  // --- LETTURA DATI (Stream / Reactive) ---

  /// Apre un canale di ascolto in tempo reale.
  ///
  /// COSA È UNO STREAM?
  /// Immagina un tubo dell'acqua. Non chiedi l'acqua una volta sola (come in una GET HTTP).
  /// Tu apri il rubinetto e l'acqua (i dati) esce ogni volta che c'è pressione.
  ///
  /// In C++ (Qt): Signals & Slots. Il DB emette un segnale "dataChanged" e noi reagiamo.
  /// In Python: Generatori asincroni (yield) o librerie come RxPy.
  Stream<List<User>> getUsersStream() {
    
    // 1. Definizione della Query
    return _db.collection(collectionName)
      // Ordiniamo per 'last_update' discendente (i più recenti per primi).
      // Questo aiuta a gestire la priorità di disegno o liste.
      .orderBy('last_update', descending: true) 
      
      // 2. .snapshots() -> IL CUORE PULSANTE
      // Questa funzione trasforma la query in uno Stream.
      // Da questo momento, Firebase ci notificherà ogni singolo cambiamento (insert, update, delete).
      .snapshots()
      
      // 3. .map() -> TRASFORMAZIONE DATI (Functional Programming)
      // Ogni volta che arriva un nuovo "snapshot" (una foto del DB in quel momento),
      // lo trasformiamo in una lista di oggetti User puliti.
      .map((snapshot) {
        
        // snapshot.docs è una lista di documenti JSON grezzi.
        // Li iteriamo uno a uno.
        return snapshot.docs.map((doc) {
          
          // Factory Method: Convertiamo il JSON grezzo in un oggetto User tipizzato.
          // doc.id è la chiave primaria del documento.
          // doc.data() è il contenuto JSON.
          return User.fromMap(doc.id, doc.data());
          
        }).toList(); // Convertiamo l'iterabile risultante in una List standard (std::vector).
      });
  }
}