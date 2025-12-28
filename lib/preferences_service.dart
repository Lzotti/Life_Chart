import 'package:flutter/material.dart';
// SharedPreferences: Libreria standard per salvare coppie chiave-valore su disco (iOS NSUserDefaults / Android SharedPreferences).
// Non è un database (SQL), è solo per piccoli setting.
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart'; // Libreria per generare ID univoci globali (GUID)
import 'user_model.dart';

/// SERVIZIO DI STORAGE LOCALE
/// Questa classe gestisce il salvataggio dei dati sul dispositivo fisico.
/// Serve a mantenere l'identità dell'utente (ID, Nome, Colore) tra un riavvio e l'altro dell'app.
class PreferencesService {
  
  // --- COSTANTI (Chiavi) ---
  // Definiamo le chiavi come costanti private per evitare "magic strings" e typo.
  // 'static const': La variabile appartiene alla classe, non all'istanza, ed è immutabile.
  // L'underscore '_' all'inizio del nome rende la variabile PRIVATA per questo file (come 'private' in C++).
  static const String _keyName = 'user_name';
  static const String _keyColor = 'user_color';
  static const String _keyPosX = 'user_pos_x';
  static const String _keyId = 'user_id'; 

  /// SALVATAGGIO (Serialization)
  /// Accetta un oggetto User e salva i suoi campi singolarmente.
  /// 
  /// Future<void>: Funzione asincrona che non ritorna dati.
  /// In C++ useremmo std::future<void> o una callback.
  Future<void> saveUser(User user) async {
    // SharedPreferences.getInstance(): Pattern Singleton.
    // Carica il file delle preferenze dal disco in memoria in modo asincrono.
    final prefs = await SharedPreferences.getInstance();

    // Scrittura su disco (chiave, valore).
    // await: Aspettiamo che la scrittura sia confermata (o almeno accodata).
    await prefs.setString(_keyId, user.id);
    await prefs.setString(_keyName, user.name);
    
    // Colore: Non possiamo salvare un oggetto Color, salviamo il suo valore intero (ARGB a 32 bit).
    await prefs.setInt(_keyColor, user.color.value);
    
    // Posizione X:
    // Controllo se è null (l'utente non è sul grafico).
    if (user.normalizedX != null) {
      // Il '!' (Bang Operator) forza il compilatore a trattare la variabile come NON-null.
      // È come dereferenziare un puntatore in C++ (*ptr) quando sei sicuro che non sia nullptr.
      // Se fosse null, l'app crashebbe qui. Ma il controllo 'if' sopra ci protegge.
      await prefs.setDouble(_keyPosX, user.normalizedX!);
    } else {
      // Se l'utente non è sul grafico, rimuoviamo la chiave per pulizia.
      await prefs.remove(_keyPosX);
    }
  }

  /// CARICAMENTO (Deserialization)
  /// Legge dal disco e ricostruisce l'oggetto User.
  /// Ritorna un 'User?' (Nullable User), perché potremmo non avere dati o errori.
  Future<User?> loadUser() async {
    final prefs = await SharedPreferences.getInstance();

    // 1. GESTIONE ID UNIVOCO (Logica importante!)
    // Proviamo a leggere l'ID salvato.
    String? id = prefs.getString(_keyId);
    
    // Se id è null, significa che è la PRIMA VOLTA ASSOLUTA che apriamo l'app su questo telefono.
    if (id == null) {
      // Generiamo un UUID v4 (es. "123e4567-e89b-12d3-a456-426614174000").
      // const Uuid(): Costruttore costante per ottimizzazione.
      var uuid = const Uuid();
      id = uuid.v4(); 
      
      // Lo salviamo SUBITO. Da ora in poi questo telefono avrà sempre questo ID.
      // Questo è fondamentale per essere riconosciuti dagli altri nel multiplayer.
      await prefs.setString(_keyId, id);
    }

    // 2. Controllo Nome
    final name = prefs.getString(_keyName);
    
    // Se il nome è null, l'utente ha l'ID ma non ha mai completato il profilo.
    if (name == null) {
        // Ritorniamo un utente "provvisorio".
        // Il main.dart vedrà che il nome è vuoto e mostrerà il Dialog "Benvenuto".
        return User(
            id: id, // Usiamo l'ID appena generato/caricato
            name: '', // Nome vuoto -> Trigger per il setup
            color: Colors.tealAccent, // Colore default
            normalizedX: null
        );
    }

    // 3. Caricamento dati opzionali
    // '??': Null-coalescing operator.
    // Se getInt ritorna null (chiave non trovata), usa il valore a destra (il colore teal).
    // In Python: value = prefs.get('color') or default_color
    final colorInt = prefs.getInt(_keyColor) ?? Colors.tealAccent.value;
    
    // getDouble ritorna double? (nullable), quindi se non c'è ritorna null. Corretto.
    final posX = prefs.getDouble(_keyPosX);

    // Ricostruzione dell'oggetto completo
    return User(
      id: id, 
      name: name,
      color: Color(colorInt), // Riconvertiamo l'int in oggetto Color
      normalizedX: posX,
    );
  }
}