#include "Tecla.h"

Tecla::Tecla(byte pin, unsigned int frecuencia) {
  this->pin = pin;
  this->frecuencia = frecuencia;
}

void Tecla::inicializar() {
  pinMode(this->pin, INPUT_PULLUP);
}

bool Tecla::estaPresionada() {
  return (digitalRead(this->pin) == LOW);
}

unsigned int Tecla::obtenerFrecuencia() {
  return this->frecuencia;
}

// Funcion para calculo numerico
void Tecla::cambiarFrecuencia(unsigned int nuevaFrec) {
	this->frecuencia = nuevaFrec;
}