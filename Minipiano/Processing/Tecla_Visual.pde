// Clase que representa cada tecla del minipiano en la interfaz gráfica
class TeclaVisual {
  float x, y, ancho, alto;
  boolean esNegra; // true = semitono (tecla negra), false = tono (tecla blanca)
  boolean activa;  // true cuando se está tocando en Arduino o reproduciendo
  color colorPresionado;
  String nombreNota;

  // Constructor: inicializa posición, dimensiones, tipo de tecla y etiqueta
  TeclaVisual(float x, float y, float ancho, float alto, boolean esNegra, String nombreNota) {
    this.x = x;
    this.y = y;
    this.ancho = ancho;
    this.alto = alto;
    this.esNegra = esNegra;
    this.nombreNota = nombreNota;
    this.activa = false;
    this.colorPresionado = color(0, 180, 255); // Celeste brillante al activarse
  }

  // Dibuja el rectángulo de la tecla en pantalla según su estado actual
  void dibujar() {
    stroke(0);
    strokeWeight(2);
    
    if (activa) {
      fill(colorPresionado);
    } else if (esNegra) {
      fill(30);  // Gris muy oscuro para semitonos
    } else {
      fill(255); // Blanco para tonos naturales
    }
    
    rect(x, y, ancho, alto, 0, 0, 6, 6); // Bordes inferiores redondeados
  }
}
