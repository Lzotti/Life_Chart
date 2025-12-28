import 'dart:math'; // Libreria matematica standard (sin, cos, pi, sqrt...)
import 'dart:ui';   // Contiene primitive grafiche di basso livello come 'Offset'.

/// CLASSE DI LOGICA MATEMATICA
/// Questa classe non ha stato (non ha variabili che cambiano nel tempo).
/// Contiene solo funzioni pure (statiche) per calcolare la geometria.
///
/// In C++: Sarebbe un 'namespace GraphLogic' o una struct con metodi 'static'.
/// In Python: Sarebbe una classe con soli metodi '@staticmethod'.
class GraphLogic {
  
  // --- COSTANTI ---
  
  // 'static const': Costante a tempo di compilazione.
  // Definisce l'altezza dell'onda (l'ampiezza massima dal centro).
  // In C++: static constexpr double amplitude = 100.0;
  static const double amplitude = 100.0;
  
  // --- FUNZIONI PURE ---

  /// Calcola la coordinata Y del grafico basandosi sulla X.
  /// Implementa l'equazione dell'onda: y = A * sin(wx + q)
  ///
  /// Parametri:
  /// - screenX: La posizione orizzontale del pixel (es. 500px).
  /// - width: La larghezza totale dello schermo.
  /// - height: L'altezza totale dello schermo.
  static double calculateY(double screenX, double width, double height) {
    // Calcoliamo il centro verticale dello schermo.
    final centerY = height / 2;

    // 1. NORMALIZZAZIONE (Mapping)
    // Convertiamo la coordinata pixel assoluta (es. 500 su 1000) in un valore da 0.0 a 1.0.
    // Questo rende la logica indipendente dalla risoluzione del dispositivo.
    // In Computer Graphics (OpenGL/DirectX/Vulkan) si lavora quasi sempre con coordinate normalizzate.
    double normalizedX = screenX / width;

    // 2. FREQUENZA (Cicli)
    // Definiamo quante "onde" complete vogliamo vedere nello schermo.
    // 4.0 significa che vedremo 4 picchi e 4 valli.
    double cycles = 4.0; 
    
    // 3. CALCOLO ANGOLO (Radianti)
    // La funzione sin() accetta radianti.
    // 2 * pi è un giro completo (360 gradi).
    // Moltiplichiamo la % dello schermo per 2pi * cicli.
    double angle = normalizedX * (2 * pi) * cycles;

    // 4. CALCOLO SENO
    // mathY oscillerà tra -100 e +100 (perché amplitude è 100).
    double mathY = amplitude * sin(angle);

    // 5. CONVERSIONE A SPAZIO SCHERMO (Screen Space)
    // In Computer Graphics 2D, l'origine (0,0) è solitamente in ALTO a sinistra.
    // Quindi:
    // - Y positivo va verso il basso.
    // - Y negativo va verso l'alto.
    // Per questo sottraiamo mathY da centerY invece di aggiungerlo (o viceversa a seconda del sistema).
    return centerY - mathY;
  }

  /// RILEVAMENTO COLLISIONI (Hit Testing)
  /// Verifica se un punto toccato (touchPoint) è abbastanza vicino a un punto del grafico.
  ///
  /// Parametri:
  /// - Offset: Una classe di Flutter che rappresenta un vettore 2D (x, y).
  ///   In C++ (Qt) sarebbe QPointF, in Unity Vector2.
  static bool isNearGraph(Offset touchPoint, Offset graphPoint, double threshold) {
    
    // CALCOLO DISTANZA EUCLIDEA
    // La classe Offset ha l'operatore '-' sovaccaricato (Operator Overloading).
    // (touchPoint - graphPoint) restituisce un nuovo vettore differenza.
    // .distance calcola la magnitudine (ipotenusa) del vettore: sqrt(dx*dx + dy*dy).
    //
    // In C++: return std::abs(touchPoint - graphPoint) <= threshold;
    double distance = (touchPoint - graphPoint).distance;
    
    return distance <= threshold;
  }
}