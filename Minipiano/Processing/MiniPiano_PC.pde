import java.io.*;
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

// Se ejecuta automáticamente cuando Arduino hace Serial.println(...)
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
  // Carga una melodía específica (0, 1, 2...) desde el archivo binario
ArrayList<int[]> cargarMelodiaBinaria(int melodiaElegida) {
  ArrayList<int[]> melodiaCargada = new ArrayList<int[]>();
  int cancionActual = 0;

  try {
    FileInputStream fis = new FileInputStream(sketchPath("melodias.bin"));
    DataInputStream dis = new DataInputStream(fis);

    // Leemos mientras queden bytes disponibles en el archivo
    while (dis.available() > 0) {
      int nota = dis.readByte();       // Lee 1 byte
      int duracion = dis.readShort();  // Lee 2 bytes

      if (nota == -2) {
        cancionActual++; // Terminó una canción, pasamos a la siguiente
      } else if (___) {  // <-- ¿Qué condición pondrías aquí?
        melodiaCargada.add(new int[]{nota, duracion});
      }
    }
    dis.close();
  } catch (IOException e) {
    println("No se pudo leer el archivo: " + e.getMessage());
  }

  return melodiaCargada;
}
}
