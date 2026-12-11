import processing.serial.*;

Serial puertoArduino;
TeclaVisual[] teclas = new TeclaVisual[13];

// Estados (iguales a los del Arduino)
final int ESTADO_LIBRE = 0;
final int ESTADO_GRABANDO = 1;
final int ESTADO_REPRODUCIENDO = 2;
int estadoActual = ESTADO_LIBRE;

void setup() {
  size(800, 450);
  // Conectamos al primer puerto disponible (luego ajustamos el índice si hace falta)
  puertoArduino = new Serial(this, Serial.list()[0], 9600);
  puertoArduino.bufferUntil('\n'); // Espera hasta recibir el salto de línea de Serial.println()
  
  inicializarTeclas(); // Crea los 13 objetos TeclaVisual
}

void draw(){
  background(40); // Fondo gris oscuro
  
  // Pasada 1: Dibujamos solo las teclas blancas
  for (int i = 0; i < 13; i++) {
    if (!teclas[i].esNegra) {
      teclas[i].dibujar();
    }
  }
  
  // Pasada 2: Dibujamos las teclas negras por encima
  for (int i = 0; i < 13; i++) {
    if (teclas[i].esNegra) {
      teclas[i].dibujar();
    }
  }
}

void inicializarTeclas() {
  // Posición y medidas base del piano en pantalla
  float xBase = 80;
  float yBase = 150;
  float anchoBlanca = 80;
  float altoBlanca = 240;
  float anchoNegra = 48;
  float altoNegra = 145;

  // Índices cromáticos: 0=Do, 1=Do#, 2=Re, 3=Re#, 4=Mi, 5=Fa, 6=Fa#, 7=Sol, 8=Sol#, 9=La, 10=La#, 11=Si, 12=Do2
  teclas[0]  = new TeclaVisual(xBase + anchoBlanca * 0, yBase, anchoBlanca, altoBlanca, false, "Do");
  teclas[1]  = new TeclaVisual(xBase + anchoBlanca * 1 - anchoNegra/2, yBase, anchoNegra, altoNegra, true, "Do#");
  teclas[2]  = new TeclaVisual(xBase + anchoBlanca * 1, yBase, anchoBlanca, altoBlanca, false, "Re");
  teclas[3]  = new TeclaVisual(xBase + anchoBlanca * 2 - anchoNegra/2, yBase, anchoNegra, altoNegra, true, "Re#");
  teclas[4]  = new TeclaVisual(xBase + anchoBlanca * 2, yBase, anchoBlanca, altoBlanca, false, "Mi");
  teclas[5]  = new TeclaVisual(xBase + anchoBlanca * 3, yBase, anchoBlanca, altoBlanca, false, "Fa");
  teclas[6]  = new TeclaVisual(xBase + anchoBlanca * 4 - anchoNegra/2, yBase, anchoNegra, altoNegra, true, "Fa#");
  teclas[7]  = new TeclaVisual(xBase + anchoBlanca * 4, yBase, anchoBlanca, altoBlanca, false, "Sol");
  teclas[8]  = new TeclaVisual(xBase + anchoBlanca * 5 - anchoNegra/2, yBase, anchoNegra, altoNegra, true, "Sol#");
  teclas[9]  = new TeclaVisual(xBase + anchoBlanca * 5, yBase, anchoBlanca, altoBlanca, false, "La");
  teclas[10] = new TeclaVisual(xBase + anchoBlanca * 6 - anchoNegra/2, yBase, anchoNegra, altoNegra, true, "La#");
  teclas[11] = new TeclaVisual(xBase + anchoBlanca * 6, yBase, anchoBlanca, altoBlanca, false, "Si");
  teclas[12] = new TeclaVisual(xBase + anchoBlanca * 7, yBase, anchoBlanca, altoBlanca, false, "Do");
}
//Se ejecuta automaticamente cuando arduino hace un serialprint
void serialEvent(Serial p) {
  String dato = p.readStringUntil('\n');
  if (dato != null) {
    int numTecla = int(trim(dato)); // Convierte el texto recibido a número entero
    
    // Apagamos todas las teclas primero
    for (int i = 0; i < 13; i++) {
      teclas[i].activa = false;
    }
    
    // Si llegó entre 0 y 12, encendemos esa tecla en pantalla
    if (numTecla >= 0 && numTecla < 13) {
      teclas[numTecla].activa = true;
    }
  }

}
