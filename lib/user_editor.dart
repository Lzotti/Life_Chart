import 'package:flutter/material.dart';
import 'user_model.dart';

// --- DEFINIZIONE DI TIPI (Typedef) ---
// In C++ useremmo: typedef void (*OnSaveCallback)(String, Color); oppure std::function
// In Python (Type Hinting): Callable[[str, Color], None]
// Definiamo un "alias" per una funzione che accetta (String, Color) e ritorna void.
typedef OnSaveCallback = void Function(String name, Color color);

/// WIDGET EDITOR
/// Questo è un componente riutilizzabile per modificare un profilo.
/// È Stateful perché deve gestire il testo mentre lo scrivi e il colore selezionato.
class UserEditor extends StatefulWidget {
  // Parametri passati dal "padre" (ChartScreen).
  // Sono 'final' perché la configurazione del Widget è immutabile.
  final User initialUser; 
  final OnSaveCallback onSave; // Il "puntatore a funzione" da eseguire alla fine

  const UserEditor({
    super.key, 
    required this.initialUser, 
    required this.onSave
  });

  @override
  State<UserEditor> createState() => _UserEditorState();
}

/// STATO DELL'EDITOR
/// Qui risiede la logica mutabile (variabili che cambiano).
class _UserEditorState extends State<UserEditor> {
  
  // --- GESTIONE INPUT ---
  
  // TextEditingController: È un oggetto che "ascolta" e controlla un campo di testo.
  // 'late': Parola chiave Dart. Promettiamo al compilatore che inizializzeremo questa variabile
  // prima di usarla (in initState). Simile a dichiarare un puntatore in C++ e inizializzarlo nel costruttore.
  late TextEditingController _nameController;
  
  Color _selectedColor = Colors.white; // Valore di default

  // Lista fissa di colori (come un const array in C++ o una lista in Python)
  final List<Color> _presetColors = [
    Colors.tealAccent,
    Colors.blueAccent,
    Colors.redAccent,
    Colors.orangeAccent,
    Colors.purpleAccent,
    Colors.greenAccent,
  ];

  // --- CICLO DI VITA (LIFECYCLE) ---

  // Costruttore logico. Chiamato appena il Widget viene inserito nell'albero.
  @override
  void initState() {
    super.initState();
    
    // Accesso ai dati del Widget padre tramite la proprietà magica 'widget'.
    // Inizializziamo il controller con il testo attuale dell'utente.
    _nameController = TextEditingController(text: widget.initialUser.name);
    _selectedColor = widget.initialUser.color;
  }

  // Distruttore. Chiamato quando il Widget viene rimosso definitivamente.
  // FONDAMENTALE per chi viene da C++: Qui si libera la memoria manuale.
  @override
  void dispose() {
    // I controller rimangono in ascolto sulla tastiera nativa.
    // Se non chiamiamo dispose(), creiamo un Memory Leak.
    _nameController.dispose();
    super.dispose();
  }

  // --- RENDERING ---
  
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      // Column: Layout verticale (come VBox in Qt o un div flex-column in HTML).
      child: Column(
        mainAxisSize: MainAxisSize.min, // Occupa solo l'altezza necessaria (wrap_content)
        crossAxisAlignment: CrossAxisAlignment.start, // Allinea a sinistra
        children: [
          const Text(
            "Chi sei?", 
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)
          ),
          const SizedBox(height: 20), // Spaziatore vuoto
          
          // CAMPO DI TESTO
          TextField(
            controller: _nameController, // Colleghiamo il controller alla View
            decoration: const InputDecoration(
              labelText: "Il tuo nome",
              border: OutlineInputBorder(), // Bordo carino
            ),
            style: const TextStyle(color: Colors.white),
            // Nota: Non serve un onChanged per salvare il testo in una variabile,
            // perché il controller lo tiene già in memoria per noi.
          ),
          
          const SizedBox(height: 20),
          const Text("Scegli il tuo colore:", style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 10),

          // SELETTORE COLORI (Generazione dinamica UI)
          // Wrap: Come una Row, ma va a capo se finisce lo spazio.
          Wrap(
            spacing: 10, // Spazio orizzontale tra i figli
            children: _presetColors.map((color) {
              // --- PROGRAMMAZIONE FUNZIONALE ---
              // .map() trasforma ogni colore in un Widget.
              // È simile alle List Comprehension di Python: [Widget(c) for c in colors]
              
              bool isSelected = _selectedColor == color;
              
              // GestureDetector: Rende cliccabile il pallino colorato
              return GestureDetector(
                onTap: () {
                  // Aggiorniamo lo stato per cambiare il bordo bianco
                  setState(() {
                    _selectedColor = color;
                  });
                },
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    // Logica condizionale per il bordo:
                    // Se selezionato, bordo bianco di 3px. Altrimenti nulla.
                    border: isSelected ? Border.all(color: Colors.white, width: 3) : null,
                  ),
                ),
              );
            }).toList(), // .map ritorna un Iterable "pigro", .toList() lo esegue.
          ),

          const SizedBox(height: 30),

          // PULSANTE SALVA
          SizedBox(
            width: double.infinity, // Larghezza massima (fill_parent)
            child: ElevatedButton(
              onPressed: () {
                // Callback!
                // Eseguiamo la funzione passata dal padre (main.dart).
                // Passiamo i dati attuali del controller e del colore.
                widget.onSave(_nameController.text, _selectedColor);
              },
              child: const Text("Salva Profilo"),
            ),
          ),
        ],
      ),
    );
  }
}