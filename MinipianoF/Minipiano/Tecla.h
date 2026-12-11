#ifndef TECLA_H
#define TECLA_H

#include <Arduino.h>

class Tecla {
private:
  byte pin;                // Pin del Arduino Mega donde va el pulsador
  unsigned int frecuencia; // Frecuencia en Hz (ej: Do = 262 Hz)

public:
  Tecla(byte p, unsigned int frec); // Constructor
  void inicializar();// Configura el pinMode
  bool estaPresionada();// Lee si el boton esta apretado
  unsigned int obtenerFrecuencia(); // Devuelve la nota para el buzzer
  void cambiarFrecuencia(unsigned int nuevaFrec);
};

#endif