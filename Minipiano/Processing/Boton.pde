class Boton {
  float x, y, ancho, alto;
  String etiqueta;
  char comando;
  boolean activo;

  // Constructor
  Boton(float x, float y, float ancho, float alto, String etiqueta, char comando) {
    this.x = x;
    this.y = y;
    this.ancho = ancho;
    this.alto = alto;
    this.etiqueta = etiqueta;
    this.comando = comando;
    this.activo = false;
  }

  // Dibuja el rectángulo y el texto centrado
  void dibujar() {
    if (activo) {
      fill(50, 200, 100); // Verde si el modo está activo
    } else {
      fill(200);          // Gris si está inactivo
    }
    rect(x, y, ancho, alto, 8);
    
    fill(0);
    textAlign(CENTER, CENTER);
    text(etiqueta, x + ancho / 2, y + alto / 2);
  }

  // Devuelve true si el puntero del mouse está dentro del botón
  boolean fuePresionado() {
    return (mouseX > x && mouseX < x + ancho && mouseY > y && mouseY < y + alto);
  }
}
