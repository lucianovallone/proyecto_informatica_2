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

void tocarYGrabar();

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

NotaGrabada melodia[MAX_NOTAS];
int indiceNota = 0;

// Usamos estos tipos de datos para aprovehar al maximo el uso de nuestra memoria RAM
struct Evento {
  int8_t nota;        // 1 byte (-1 para silencio, 0..12 para teclas)
  uint16_t duracion;  // 2 bytes (tiempo en milisegundos)
};

Evento melodiaRAM[100]; // Capacidad para 100 notas o silencios
int totalEventos = 0;   // Empieza en 0 porque todavía no grabamos nada

// Variables para detectar cambios en las teclas y medir el tiempo
int teclaSonando = -1; // -1: ninguna apretada
unsigned long tiempoInicio = 0;

void setup() {
  Serial.begin(9600); 
  pinMode(LED_LIBRE, OUTPUT);
  pinMode(LED_GRABANDO, OUTPUT);
  pinMode(LED_REPRODUCIENDO, OUTPUT);
  for (int i = 0; i < CANT_TECLAS; i++) {
    piano[i].inicializar(); // Inicializa la tecla en la posición i (de 0 a 12)
  }
}

// Lee los pulsadores, controla el buzzer, guarda silencios/notas y avisa a Processing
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
    // Si estamos grabando y ya se tocó al menos una nota antes, guardamos el silencio previo
    if (estadoActual == ESTADO_GRABANDO && indiceNota > 0 && indiceNota < MAX_NOTAS) {
      unsigned int duracionSilencio = millis() - tiempoInicio;
      melodia[indiceNota].numeroTecla = 255; // 255 = código para representar silencio
      melodia[indiceNota].duracion = duracionSilencio;
      indiceNota++;
    }

    tone(PIN_BUZZER, piano[teclaDetectada].obtenerFrecuencia());
    tiempoInicio = millis(); // Reiniciamos el reloj para medir cuánto dura esta nota
    teclaSonando = teclaDetectada;
    Serial.println(teclaSonando); // Avisa a Processing en vivo qué tecla pintar (0 al 12)
  }

  // 2. SE SOLTÓ LA TECLA QUE ESTABA SONANDO
  if (teclaDetectada == -1 && teclaSonando != -1) {
    noTone(PIN_BUZZER);
    unsigned int duracionNota = millis() - tiempoInicio;
    tiempoInicio = millis(); // Reiniciamos el reloj para empezar a medir el silencio que inicia ahora
    Serial.println(-1);      // Avisa a Processing que apague la tecla en pantalla

    // Si estamos en modo GRABANDO, guardamos la nota que acaba de terminar
    if (estadoActual == ESTADO_GRABANDO && indiceNota < MAX_NOTAS) {
      melodia[indiceNota].numeroTecla = teclaSonando;
      melodia[indiceNota].duracion = duracionNota;
      indiceNota++;
    }
    teclaSonando = -1;
  }
}

void enviarMelodiaAPC() {
  for (int i=0; i<totalEventos; i++) {
    Serial.print(melodiaRAM[i].nota);
    Serial.print(",");
    Serial.println(melodiaRAM[i].duracion);
  }
  Serial.println("FIN"); // Avisa a Processing que ya llegaron todas las notas
  totalEventos = 0;      // Reinicia el contador para la próxima grabación
}

// Bucle principal con recepción de comandos y máquina de estados
void loop() {
  // 1. Escuchar si Processing envió una orden de cambio de estado
  if (Serial.available() > 0) {
    char comando = Serial.read();

    if (comando == 'L') {
      estadoActual = ESTADO_LIBRE;
      noTone(PIN_BUZZER); // Por seguridad, apagamos cualquier sonido previo
    } 
    else if (comando == 'G') {
      estadoActual = ESTADO_GRABANDO;
      indiceNota = 0;     // Reiniciamos el contador para grabar desde cero
      noTone(PIN_BUZZER);
    } 
    else if (comando == 'R') {
      estadoActual = ESTADO_REPRODUCIENDO;
      noTone(PIN_BUZZER);
    }
    if (comando == 'L' && estadoActual == ESTADO_GRABANDO) {
      enviarMelodiaAPC();          // 1. Mandamos todo lo grabado a la PC
      estadoActual = ESTADO_LIBRE; // 2. Cambiamos de estado
    }
  }


  // 2. Ejecutar el estado actual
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
      if (Serial.available() > 0) {
        int notaRecibida = Serial.parseInt();
        int duracionRecibida = Serial.parseInt();
        if (notaRecibida==-1) {
          noTone(PIN_BUZZER);          // Apaga el sonido (silencio)
          delay(duracionRecibida);    // Espera el tiempo de la pausa
        } else {
          tone(PIN_BUZZER, piano[notaRecibida].obtenerFrecuencia()); // Suena la nota
          delay(duracionRecibida);                    // Espera la duración de la nota
          noTone(PIN_BUZZER);                          // Corta el sonido al terminar
        }
      }
      break;
  }
}
