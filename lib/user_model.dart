import 'package:flutter/material.dart'; // Importiamo Material solo per usare la classe 'Color'.

/// CLASSE MODELLO (Data Entity)
/// Questa classe definisce cos'è un "Utente" nel nostro sistema.
/// Non contiene logica di business complessa o UI, solo dati e metodi di conversione.
///
/// In C++: Sarebbe una `struct` o un POJO (Plain Old Java Object).
/// In Python: Sarebbe una `class` con `__init__` e attributi.
class User {
  
  // --- CAMPI (Member Variables) ---
  
  String id;         // Identificativo univoco (UUID generato o ID Firebase)
  String name;       // Nome visualizzato a schermo
  
  // 'Color' è un oggetto specifico di Flutter.
  // In memoria è salvato come un intero ARGB a 32 bit.
  Color color;       
  
  // TIPO NULLABLE (double?)
  // Il '?' alla fine del tipo indica che questa variabile può contenere un numero
  // OPPURE può essere 'null'.
  //
  // In C++ (moderno): std::optional<double>
  // In C++ (vecchio): double* (puntatore che può essere nullptr)
  // In Python: float | None
  double? normalizedX; 

  // --- COSTRUTTORE ---
  
  // Le parentesi graffe {} indicano "Named Parameters" (Parametri Nominali).
  // In Dart (e Python) è comune chiamare le funzioni specificando i nomi degli argomenti.
  // Esempio uso: User(id: "123", name: "Leo", ...);
  //
  // 'required': Il compilatore ti obbliga a passare questo valore.
  // 'this.x': "Zucchero sintattico" per assegnare direttamente il parametro al campo della classe.
  User({
    required this.id,
    required this.name,
    required this.color,
    this.normalizedX, // Opzionale (non required), di default sarà null.
  });

  // --- SERIALIZZAZIONE (To Map / JSON) ---

  // Converte l'istanza della classe in una Mappa (Dizionario chiave-valore).
  // Firebase (e le API Web in generale) non capiscono gli oggetti Dart, parlano solo JSON.
  //
  // In Python: def to_dict(self): return {'name': self.name, ...}
  // In C++: Sarebbe una conversione verso std::map<std::string, std::variant> o JSON object.
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      
      // Firebase non supporta oggetti 'Color' complessi.
      // Salviamo il valore intero "grezzo" (es. 0xFF0000FF per blu).
      'color': color.value, 
      
      'normalizedX': normalizedX,
      
      // Aggiungiamo un timestamp (Unix Epoch in ms) per gestire la sincronizzazione.
      'last_update': DateTime.now().millisecondsSinceEpoch,
    };
  }

  // --- DESERIALIZZAZIONE (From Map / JSON) ---

  // FACTORY CONSTRUCTOR
  // 'factory' è una parola chiave speciale. 
  // Mentre un costruttore normale crea sempre una NUOVA istanza, un factory agisce come
  // una funzione statica che restituisce un'istanza.
  //
  // In C++: Sarebbe un metodo statico: static User fromMap(...) { ... }
  // In Python: Sarebbe un @classmethod: def from_map(cls, map): ...
  factory User.fromMap(String id, Map<String, dynamic> map) {
    return User(
      id: id,
      
      // OPERATORE '??' (Null Coalescing Operator)
      // Leggilo come: "Prova a prendere map['name']. Se è null, usa 'Sconosciuto'".
      //
      // In Python: map.get('name', 'Sconosciuto')
      // In C++: (map.count("name")) ? map["name"] : "Sconosciuto";
      name: map['name'] ?? 'Sconosciuto',
      
      // Ricostruiamo l'oggetto Color partendo dall'intero salvato.
      // Se manca il colore (??), usiamo il bianco (0xFFFFFFFF) come fallback di sicurezza.
      color: Color(map['color'] ?? 0xFFFFFFFF), 
      
      normalizedX: map['normalizedX'], // Questo accetta null, quindi non serve il ??
    );
  }
}