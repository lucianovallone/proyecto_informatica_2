import processing.serial.*;

Serial puertoArduino;
TeclaVisual[] teclas = new TeclaVisual[13];

// Estados (iguales a los del Arduino)
final int ESTADO_LIBRE = 0;
final int ESTADO_GRABANDO = 1;
final int ESTADO_REPRODUCIENDO = 2;
int estadoActual = ESTADO_LIBRE;

// Botones principales del menu
Boton btnLibre;
Boton btnGrabar;
Boton btnReproducir;

// Botones del mini-menu
Boton btnAnterior;
Boton btnSiguiente;
Boton btnVaciar;

// Botones de desplazamiento de octava
Boton btnOctMenos;
Boton btnOctMas;

// Variables de telemetría del Cálculo Numérico
int octavaActual = 0;
float razonCalculada = 1.059463;
int iteracionesNR = 4;
String ultimaNotaNombre = "-";
float ultimaFrecTeorica = 0.0;
int ultimaFrecArduino = 0;
float ultimoErrorRelativo = 0.0;

// Control de reproduccion
int indiceReproduccion = 0;
String mensajeEstado = "Listo para tocar";

void setup() {
  size(800, 565);
  puertoArduino = new Serial(this, "COM5", 9600);
  puertoArduino.bufferUntil('\n');

  inicializarTeclas();
  actualizarCatalogoMelodias();

  // Botones superiores de estado
  btnLibre= new Boton(140, 30, 150, 45, "Libre", 'L');
  btnGrabar= new Boton(325, 30, 150, 45, "Grabar", 'G');
  btnReproducir = new Boton(510, 30, 150, 45, "Reproducir", 'R');

  // Mini-menú inferior para seleccionar melodías guardadas
  btnAnterior = new Boton(140, 405, 55, 42, "<", '<');
  btnSiguiente= new Boton(505, 405, 55, 42, ">", '>');
  btnVaciar = new Boton(580, 405, 80, 42, "Vaciar", 'X');
  
  //Botones de octava
  btnOctMenos = new Boton(30, 30, 85, 45, "Oct -", '-');
  btnOctMas = new Boton(685, 30, 85, 45, "Oct +", '+');
}

void draw() {
  background(40);

  // Actualizar estado visual de los botones de modo
  btnLibre.activo= (estadoActual == ESTADO_LIBRE);
  btnGrabar.activo= (estadoActual == ESTADO_GRABANDO);
  btnReproducir.activo= (estadoActual == ESTADO_REPRODUCIENDO);

  btnLibre.dibujar();
  btnGrabar.dibujar();
  btnReproducir.dibujar();
  btnOctMenos.dibujar();
  btnOctMas.dibujar();

  // Texto de estado en pantalla
  fill(220);
  textAlign(CENTER, CENTER);
  textSize(14);
  text(mensajeEstado, width / 2, 102);

  // Pasada 1: Dibujamos teclas blancas
  for (int i=0; i<13; i++) {
    if (!teclas[i].esNegra) {
      teclas[i].dibujar();
    }
  }

  // Pasada 2: Dibujamos teclas negras por encima
  for (int i=0; i<13; i++) {
    if (teclas[i].esNegra) {
      teclas[i].dibujar();
    }
  }

  // Dibujar mini-menú inferior
  dibujarMiniMenu();
  // Dibujar panel de resultados de Cálculo Numérico
  dibujarPanelNumerico();
}

void dibujarMiniMenu() {
  btnAnterior.dibujar();
  btnSiguiente.dibujar();
  btnVaciar.dibujar();

  // Caja central del selector
  stroke(90);
  strokeWeight(1.5);
  fill(55);
  rect(205, 405, 290, 42, 8);

  fill(240);
  textAlign(CENTER, CENTER);
  textSize(14);
  if (totalMelodias == 0) {
    text("Sin melodías guardadas", 350, 426);
  } else {
    int cantEv = eventosPorMelodia[melodiaSeleccionada];
    text("Melodía " + (melodiaSeleccionada + 1) + " de " + totalMelodias + " (" + cantEv + " ev.)", 350, 426);
  }
}

void dibujarPanelNumerico() {
  // Recuadro inferior para mostrar resultados del método numérico
  stroke(90);
  strokeWeight(1.5);
  fill(32);
  rect(80, 462, 640, 82, 8);

  // Determinar etiqueta de rango musical según octava k
  String rangoNotas = "Do4 - Do5";
  if (octavaActual == -1) rangoNotas = "Do3 - Do4";
  else if (octavaActual == 1) rangoNotas = "Do5 - Do6";
  else if (octavaActual == 2) rangoNotas = "Do6 - Do7";

  // Línea 1: Resultados de Newton-Raphson
  fill(100, 210, 255);
  textAlign(CENTER, CENTER);
  textSize(14);
  String infoNR = "Octava: k = " + octavaActual + " (" + rangoNotas + ")   |   "
                + "Razón r = " + nf(razonCalculada, 1, 6) + "   |   "
                + "Iteraciones N-R: " + iteracionesNR;
  text(infoNR, width / 2, 486);

  // Línea 2: Comparación frecuencia teórica vs frecuencia aplicada en buzzer
  fill(230);
  textSize(13);
  String infoFreq;
  if (ultimaNotaNombre.equals("-")) {
    infoFreq = "Tocá una tecla para medir frecuencia teórica vs. buzzer Arduino";
  } else {
    infoFreq = "Nota: " + ultimaNotaNombre
             + "   |   Frec. Teórica: " + nf(ultimaFrecTeorica, 1, 2) + " Hz"
             + "   |   Arduino: " + ultimaFrecArduino + " Hz"
             + "   |   Error rel.: " + nf(ultimoErrorRelativo, 1, 2) + "%";
  }
  text(infoFreq, width / 2, 518);
}

void mousePressed() {
  //Botones de estado
  if (btnLibre.fuePresionado()) {
    if (estadoActual == ESTADO_GRABANDO) {
      mensajeEstado = "Recibiendo grabación desde Arduino...";
    } else {
      mensajeEstado = "Modo Libre";
    }
    estadoActual = ESTADO_LIBRE;
    apagarTodasLasTeclas();
    puertoArduino.write("L\n");
  }
  else if (btnGrabar.fuePresionado()) {
    estadoActual = ESTADO_GRABANDO;
    cantidadEventos = 0;
    apagarTodasLasTeclas();
    mensajeEstado = "Grabando... Tocá en el Arduino y luego pulsá Libre para guardar";
    puertoArduino.write("G\n");
  }
  else if (btnReproducir.fuePresionado()) {
    if (cargarMelodia(melodiaSeleccionada)) {
      estadoActual = ESTADO_REPRODUCIENDO;
      indiceReproduccion = 0;
      apagarTodasLasTeclas();
      mensajeEstado = "Reproduciendo Melodia " + (melodiaSeleccionada + 1) + "...";
      puertoArduino.write("R\n");
      enviarSiguienteEvento();
    } else {
      mensajeEstado = "No hay melodias guardadas para reproducir";
    }
  }

  //controles del mini-menu (solo activos cuando no esta reproduciendo)
  if (estadoActual != ESTADO_REPRODUCIENDO) {
    if (btnAnterior.fuePresionado() && totalMelodias > 0) {
      melodiaSeleccionada = (melodiaSeleccionada - 1 + totalMelodias) % totalMelodias;
      mensajeEstado = "Seleccionada Melodía " + (melodiaSeleccionada + 1);
    }
    else if (btnSiguiente.fuePresionado() && totalMelodias > 0) {
      melodiaSeleccionada = (melodiaSeleccionada + 1) % totalMelodias;
      mensajeEstado = "Seleccionada Melodía " + (melodiaSeleccionada + 1);
    }
    else if (btnVaciar.fuePresionado()) {
      vaciarMelodias();
      mensajeEstado = "Historial de melodías borrado";
    }
  }
  if (estadoActual != ESTADO_REPRODUCIENDO) {
    if (btnOctMenos.fuePresionado() && octavaActual > -1) {
      octavaActual--;
      puertoArduino.write("O," + octavaActual + "\n");
      mensajeEstado = "Octava cambiada a k = " + octavaActual;
    }
    else if (btnOctMas.fuePresionado() && octavaActual < 2) {
      octavaActual++;
      puertoArduino.write("O," + octavaActual + "\n");
      mensajeEstado = "Octava cambiada a k = " + octavaActual;
    }
  }
}

void enviarSiguienteEvento() {
  if (estadoActual != ESTADO_REPRODUCIENDO) return;

  if (indiceReproduccion < cantidadEventos) {
    String trama = notasTemp[indiceReproduccion] + "," + duracionesTemp[indiceReproduccion] + "\n";
    puertoArduino.write(trama);
  } else {
    estadoActual = ESTADO_LIBRE;
    apagarTodasLasTeclas();
    mensajeEstado = "Reproducción finalizada";
    puertoArduino.write("L\n");
  }
}

void apagarTodasLasTeclas() {
  for (int i = 0; i < 13; i++) {
    teclas[i].activa = false;
  }
}

void actualizarTeclaVisual(int numTecla) {
  apagarTodasLasTeclas();
  if (numTecla >= 0 && numTecla < 13) {
    teclas[numTecla].activa = true;
  }
}

void inicializarTeclas() {
  float xBase = 80;
  float yBase = 135;
  float anchoBlanca = 80;
  float altoBlanca = 240;
  float anchoNegra = 48;
  float altoNegra = 145;

  teclas[0] = new TeclaVisual(xBase + anchoBlanca * 0, yBase, anchoBlanca, altoBlanca, false, "Do");
  teclas[1] = new TeclaVisual(xBase + anchoBlanca * 1 - anchoNegra/2, yBase, anchoNegra, altoNegra, true, "Do#");
  teclas[2] = new TeclaVisual(xBase + anchoBlanca * 1, yBase, anchoBlanca, altoBlanca, false, "Re");
  teclas[3] = new TeclaVisual(xBase + anchoBlanca * 2 - anchoNegra/2, yBase, anchoNegra, altoNegra, true, "Re#");
  teclas[4] = new TeclaVisual(xBase + anchoBlanca * 2, yBase, anchoBlanca, altoBlanca, false, "Mi");
  teclas[5] = new TeclaVisual(xBase + anchoBlanca * 3, yBase, anchoBlanca, altoBlanca, false, "Fa");
  teclas[6] = new TeclaVisual(xBase + anchoBlanca * 4 - anchoNegra/2, yBase, anchoNegra, altoNegra, true, "Fa#");
  teclas[7] = new TeclaVisual(xBase + anchoBlanca * 4, yBase, anchoBlanca, altoBlanca, false, "Sol");
  teclas[8] = new TeclaVisual(xBase + anchoBlanca * 5 - anchoNegra/2, yBase, anchoNegra, altoNegra, true, "Sol#");
  teclas[9] = new TeclaVisual(xBase + anchoBlanca * 5, yBase, anchoBlanca, altoBlanca, false, "La");
  teclas[10] = new TeclaVisual(xBase + anchoBlanca * 6 - anchoNegra/2, yBase, anchoNegra, altoNegra, true, "La#");
  teclas[11] = new TeclaVisual(xBase + anchoBlanca * 6, yBase, anchoBlanca, altoBlanca, false, "Si");
  teclas[12] = new TeclaVisual(xBase + anchoBlanca * 7, yBase, anchoBlanca, altoBlanca, false, "Do");
}

void serialEvent(Serial p) {
  String dato = p.readStringUntil('\n');
  if (dato == null) return;
  dato = trim(dato);
  if (dato.length() == 0) return;

  if (dato.equals("FIN")) {
    guardarPC();
    mensajeEstado = "Guardada como Melodía " + totalMelodias;
    cantidadEventos = 0;
  }
  else if (dato.equals("OK")) {
    if (estadoActual == ESTADO_REPRODUCIENDO) {
      indiceReproduccion++;
      enviarSiguienteEvento();
    }
  }
  // Reporte de cálculo Newton-Raphson: CALC,octava,razon,iteraciones
  else if (dato.startsWith("CALC,")) {
    String[] partes = split(dato, ',');
    if (partes.length == 4) {
      octavaActual = int(trim(partes[1]));
      razonCalculada = float(trim(partes[2]));
      iteracionesNR = int(trim(partes[3]));
    }
  }
  // Telemetría de frecuencias al tocar o reproducir: FREQ,indice,teorica,arduino
  else if (dato.startsWith("FREQ,")) {
    String[] partes = split(dato, ',');
    if (partes.length == 4) {
      int idx = int(trim(partes[1]));
      ultimaFrecTeorica = float(trim(partes[2]));
      ultimaFrecArduino = int(trim(partes[3]));
      if (idx >= 0 && idx < 13) {
        ultimaNotaNombre = teclas[idx].nombreNota;
      }
      if (ultimaFrecTeorica > 0) {
        ultimoErrorRelativo = abs(ultimaFrecTeorica - ultimaFrecArduino) / ultimaFrecTeorica * 100.0;
      }
    }
  }
  else if (dato.indexOf(',') != -1) {
    String[] partes = split(dato, ',');
    if (partes.length == 2 && cantidadEventos < 100) {
      notasTemp[cantidadEventos] = int(trim(partes[0]));
      duracionesTemp[cantidadEventos] = int(trim(partes[1]));
      cantidadEventos++;
    }
  }
  else {
    int numTecla = int(dato);
    actualizarTeclaVisual(numTecla);
  }
}
