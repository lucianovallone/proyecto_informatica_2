#include "Tecla.h"

#define CANT_TECLAS 13
#define PIN_BUZZER 8
#define MAX_NOTAS 100

// Pines para los LEDs de estado
#define LED_LIBRE 9
#define LED_GRABANDO 10
#define LED_REPRODUCIENDO 11

#define ESTADO_LIBRE 0
#define ESTADO_GRABANDO 1
#define ESTADO_REPRODUCIENDO 2

byte estadoActual = ESTADO_LIBRE;

// Arreglo de objetos Tecla: {pin, frecuencia en Hz}
Tecla piano[CANT_TECLAS] = {
  Tecla(22, 262), // 0: Do (C4)
  Tecla(23, 277), // 1: Do# (C#4)
  Tecla(24, 294), // 2: Re (D4)
  Tecla(25, 311), // 3: Re# (D#4)
  Tecla(26, 330), // 4: Mi (E4)
  Tecla(27, 349), // 5: Fa (F4)
  Tecla(28, 370), // 6: Fa# (F#4)
  Tecla(29, 392), // 7: Sol (G4)
  Tecla(30, 415), // 8: Sol# (G#4)
  Tecla(31, 440), // 9: La (A4)
  Tecla(32, 466), // 10: La# (A#4)
  Tecla(33, 494), // 11: Si (B4)
  Tecla(34, 523)  // 12: Do (C5)
};

// Estructura compacta de 3 bytes por evento
struct Evento {
  int8_t nota;        // -1 para silencio, 0..12 para teclas
  uint16_t duracion;  // Tiempo en milisegundos
};

Evento melodiaRAM[MAX_NOTAS];
int totalEventos = 0;

// Variables para detectar cambios en las teclas y medir el tiempo
int teclaSonando = -1; // -1: ninguna apretada
unsigned long tiempoInicio = 0;

// Variables para Cálculo Numérico (Desplazamiento de octavas con Newton-Raphson)
const float FREC_BASE_DO4 = 261.6256; // Frecuencia exacta de Do4 (C4) en Hz
int octavaActual = 0;                 // Rango permitido: -1,12
float razonSemitono = 1.0594631;      // Razón r = 2^(1/12) calculada iterativamente
int iteracionesNR = 0;                // Cantidad de iteraciones realizadas
float frecuenciasTeoricas[CANT_TECLAS]; // Guarda los valores exactos en float antes de redondear

void tocarYGrabar();
void enviarMelodiaAPC();
void cerrarNotaEnCurso();
float calcularRazonNewtonRaphson(float r0, float tolerancia, int maxIter);
void actualizarOctava(int nuevaOctava);
void enviarTelemetriaNota(int indiceTecla);

void setup() {
  Serial.begin(9600);
  Serial.setTimeout(50); // Evita bloqueos largos al leer líneas por Serial

  pinMode(LED_LIBRE, OUTPUT);
  pinMode(LED_GRABANDO, OUTPUT);
  pinMode(LED_REPRODUCIENDO, OUTPUT);

  for (int i = 0; i < CANT_TECLAS; i++) {
    piano[i].inicializar();
  }

  actualizarOctava(0);
}

// Cierra y guarda una nota si el usuario detiene la grabación mientras mantiene una tecla apretada
void cerrarNotaEnCurso() {
  if (teclaSonando != -1) {
    noTone(PIN_BUZZER);
    unsigned long duracionNota = millis() - tiempoInicio;
    if (estadoActual == ESTADO_GRABANDO && totalEventos < MAX_NOTAS) {
      melodiaRAM[totalEventos].nota = (int8_t)teclaSonando;
      melodiaRAM[totalEventos].duracion = (uint16_t)constrain(duracionNota, 1, 65535);
      totalEventos++;
    }
    teclaSonando = -1;
    Serial.println(-1);
  }
}

// Lee los pulsadores, controla el buzzer, guarda notas/silencios y avisa a Processing
void tocarYGrabar() {
  int teclaDetectada = -1;

  for (int i = 0; i < CANT_TECLAS; i++) {
    if (piano[i].estaPresionada()) {
      teclaDetectada = i;
      break;
    }
  }

  // 1. SE PRESIONÓ UNA TECLA NUEVA
  if (teclaDetectada != -1 && teclaDetectada != teclaSonando) {
    if (teclaSonando != -1) {
      // Cambio directo de una tecla a otra sin soltar: guardamos la anterior
      unsigned long duracionAnterior = millis() - tiempoInicio;
      if (estadoActual == ESTADO_GRABANDO && totalEventos < MAX_NOTAS) {
        melodiaRAM[totalEventos].nota = (int8_t)teclaSonando;
        melodiaRAM[totalEventos].duracion = (uint16_t)constrain(duracionAnterior, 1, 65535);
        totalEventos++;
      }
    } else if (estadoActual == ESTADO_GRABANDO && totalEventos > 0 && totalEventos < MAX_NOTAS) {
      // Veníamos de un silencio después de haber tocado al menos una nota
      unsigned long duracionSilencio = millis() - tiempoInicio;
      melodiaRAM[totalEventos].nota = -1;
      melodiaRAM[totalEventos].duracion = (uint16_t)constrain(duracionSilencio, 1, 65535);
      totalEventos++;
    }

    tone(PIN_BUZZER, piano[teclaDetectada].obtenerFrecuencia());
    tiempoInicio = millis();
    teclaSonando = teclaDetectada;
    Serial.println(teclaSonando);
    enviarTelemetriaNota(teclaSonando); // Envía frecuencia teorica vs aplicada a Processing
  }

  // 2. SE SOLTÓ LA TECLA QUE ESTABA SONANDO
  if (teclaDetectada == -1 && teclaSonando != -1) {
    noTone(PIN_BUZZER);
    unsigned long duracionNota = millis() - tiempoInicio;
    tiempoInicio = millis();
    Serial.println(-1);

    if (estadoActual == ESTADO_GRABANDO && totalEventos < MAX_NOTAS) {
      melodiaRAM[totalEventos].nota = (int8_t)teclaSonando;
      melodiaRAM[totalEventos].duracion = (uint16_t)constrain(duracionNota, 1, 65535);
      totalEventos++;
    }
    teclaSonando = -1;
  }
}

void enviarMelodiaAPC() {
  for (int i = 0; i < totalEventos; i++) {
    Serial.print(melodiaRAM[i].nota);
    Serial.print(",");
    Serial.println(melodiaRAM[i].duracion);
  }
  Serial.println("FIN");
  totalEventos = 0;
}

/*
 * ============================================================================
 * TRABAJO PRÁCTICO N.º 9 - CÁLCULO NUMÉRICO (INFORMÁTICA II)
 * ============================================================================
 * 1. PROBLEMA A RESOLVER:
 *    El minipiano dispone de 13 pulsadores físicos (una octava cromática), lo
 *    que limita su rango sonoro a una única octava fija (Do4 a Do5). Para
 *    ampliar el instrumento mediante desplazamiento dinámico de octavas (k)
 *    sin almacenar tablas extensas en RAM ni depender de funciones pesadas de
 *    librería como pow(), se necesita calcular con precisión la razón de
 *    frecuencia entre semitonos consecutivos en el sistema de temperamento
 *    igual: r = 2^(1/12).
 *
 * 2. MÉTODO SELECCIONADO Y FUNDAMENTO TEÓRICO:
 *    Se implementa el Método de Newton-Raphson para hallar la raíz positiva de
 *    la ecuación no lineal:
 *        g(r) = r^12 - 2 = 0
 *    Cuya derivada analítica es:
 *        g'(r) = 12 * r^11
 *    La fórmula de recurrencia iterativa resulta:
 *        r_{i+1} = r_i - (r_i^12 - 2) / (12 * r_i^11)
 *    Partiendo de una semilla inicial r_0 = 1.05, el método posee convergencia
 *    cuadrática y alcanza la precisión de punto flotante de 32 bits del
 *    Arduino (tolerancia = 1e-6) en apenas 4 iteraciones. Luego, la frecuencia
 *    de cada tecla n (0..12) en la octava k se obtiene mediante:
 *        f(n, k) = (f_0 * 2^k) * r^n
 *
 * 3. CONCLUSIONES:
 *    - Newton-Raphson resuelve el cálculo de raíces de orden superior con un
 *      costo computacional mínimo en microcontroladores de 8 bits, ejecutándose
 *      únicamente cuando el usuario solicita un cambio de octava.
 *    - La comparación entre la frecuencia teórica (float) y la frecuencia
 *      entera aplicada al buzzer mediante tone() permite visualizar y cuantificar
 *      el error de discretización propio del hardware.
 * ============================================================================
 */
float calcularRazonNewtonRaphson(float r0, float tolerancia, int maxIter) {
  float r = r0;
  iteracionesNR = 0;

  for (int i = 0; i < maxIter; i++) {
    iteracionesNR++;

    // Calculamos r^11 mediante multiplicaciones sucesivas (sin usar pow)
    float r11 = 1.0;
    for (int j = 0; j < 11; j++) {
      r11 *= r;
    }
    float r12 = r11 * r;

    float g = r12 - 2.0;      // Función g(r) = r^12 - 2
    float dg = 12.0 * r11;    // Derivada g'(r) = 12 * r^11

    if (dg == 0.0) break;     // Protección contra división por cero

    float rSiguiente = r - (g / dg);

    // Criterio de parada por error absoluto entre iteraciones
    if (fabs(rSiguiente - r) < tolerancia) {
      r = rSiguiente;
      break;
    }
    r = rSiguiente;
  }

  return r;
}

// Recalcula las 13 teclas para la octava k (-1, 0, +1, +2) y reporta a Processing
void actualizarOctava(int nuevaOctava) {
  octavaActual = constrain(nuevaOctava, -1, 2);

  // 1. Calculamos r = 2^(1/12) por Newton-Raphson
  razonSemitono = calcularRazonNewtonRaphson(1.05, 1e-6, 20);

  // 2. Calculamos el factor de octava 2^k iterativamente
  float factorOctava = 1.0;
  if (octavaActual > 0) {
    for (int k = 0; k < octavaActual; k++) factorOctava *= 2.0;
  } else if (octavaActual < 0) {
    for (int k = 0; k < -octavaActual; k++) factorOctava /= 2.0;
  }

  // 3. Generamos f(n, k) = (f0 * 2^k) * r^n para cada una de las 13 teclas
  float frecNota = FREC_BASE_DO4 * factorOctava;
  for (int i = 0; i < CANT_TECLAS; i++) {
    frecuenciasTeoricas[i] = frecNota;
    unsigned int frecEntera = (unsigned int)(frecNota + 0.5); // Redondeo al entero más cercano
    piano[i].cambiarFrecuencia(frecEntera);
    frecNota *= razonSemitono; // Avanzamos un semitono multiplicando por r
  }

  // 4. Enviamos reporte numérico a Processing: CALC,octava,r,iteraciones
  Serial.print("CALC,");
  Serial.print(octavaActual);
  Serial.print(",");
  Serial.print(razonSemitono, 6);
  Serial.print(",");
  Serial.println(iteracionesNR);
}

// Envía la frecuencia teórica y la aplicada por el buzzer para calcular el error relativo
void enviarTelemetriaNota(int indiceTecla) {
  if (indiceTecla >= 0 && indiceTecla < CANT_TECLAS) {
    Serial.print("FREQ,");
    Serial.print(indiceTecla);
    Serial.print(",");
    Serial.print(frecuenciasTeoricas[indiceTecla], 2);
    Serial.print(",");
    Serial.println(piano[indiceTecla].obtenerFrecuencia());
  }
}

void loop() {
  // 1. Escuchar mensajes desde Processing
  if (Serial.available() > 0) {
    String linea = Serial.readStringUntil('\n');
    linea.trim();

    if (linea == "L") {
      if (estadoActual == ESTADO_GRABANDO) {
        cerrarNotaEnCurso();
        enviarMelodiaAPC();
      }
      estadoActual = ESTADO_LIBRE;
      teclaSonando = -1;
      noTone(PIN_BUZZER);
    }
    else if (linea == "G") {
      estadoActual = ESTADO_GRABANDO;
      totalEventos = 0;
      teclaSonando = -1;
      noTone(PIN_BUZZER);
    }
    else if (linea == "R") {
      estadoActual = ESTADO_REPRODUCIENDO;
      teclaSonando = -1;
      noTone(PIN_BUZZER);
    }
    else if (linea.startsWith("O,")) {
      int nuevaOct = linea.substring(2).toInt();
      actualizarOctava(nuevaOct);
    }
    else if (estadoActual == ESTADO_REPRODUCIENDO) {
      int coma = linea.indexOf(',');
      if (coma > 0) {
        int notaRecibida = linea.substring(0, coma).toInt();
        unsigned int duracionRecibida = (unsigned int)linea.substring(coma + 1).toInt();

        // Avisa a Processing qué tecla iluminar o apagar en pantalla
        Serial.println(notaRecibida);
        enviarTelemetriaNota(notaRecibida);
        if (notaRecibida == -1) {
          noTone(PIN_BUZZER);
          delay(duracionRecibida);
        } else if (notaRecibida >= 0 && notaRecibida < CANT_TECLAS) {
          tone(PIN_BUZZER, piano[notaRecibida].obtenerFrecuencia());
          delay(duracionRecibida);
          noTone(PIN_BUZZER);
        }

        // Confirma a Processing que terminó la nota para recibir la siguiente
        Serial.println("OK");
      }
    }
  }

  // 2. Ejecutar lógica del estado actual
  switch (estadoActual) {
    case ESTADO_LIBRE:
      digitalWrite(LED_LIBRE, HIGH);
      digitalWrite(LED_GRABANDO, LOW);
      digitalWrite(LED_REPRODUCIENDO, LOW);
      tocarYGrabar();
      break;

    case ESTADO_GRABANDO:
      digitalWrite(LED_LIBRE, LOW);
      digitalWrite(LED_GRABANDO, HIGH);
      digitalWrite(LED_REPRODUCIENDO, LOW);
      tocarYGrabar();
      break;

    case ESTADO_REPRODUCIENDO:
      digitalWrite(LED_LIBRE, LOW);
      digitalWrite(LED_GRABANDO, LOW);
      digitalWrite(LED_REPRODUCIENDO, HIGH);
      break;
  }
}