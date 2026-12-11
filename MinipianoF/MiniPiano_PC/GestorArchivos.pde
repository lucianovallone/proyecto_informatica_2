int[] notasTemp = new int[100];
int[] duracionesTemp = new int[100];
int cantidadEventos = 0;

// Catálogo para el mini-menú de selección
int totalMelodias = 0;
int melodiaSeleccionada = 0;
int[] eventosPorMelodia = new int[50];

// Guarda la grabación actual al final de melodias.bin (modo append)
void guardarPC() {
  if (cantidadEventos == 0) return;

  byte[] viejos = loadBytes("melodias.bin");
  int offset = (viejos != null) ? viejos.length : 0;

  // Cada evento ocupa 3 bytes + 3 bytes de marca de fin (-2)
  int bytesNuevos = (cantidadEventos * 3) + 3;
  byte[] todos = new byte[offset + bytesNuevos];

  for (int i = 0; i < offset; i++) {
    todos[i] = viejos[i];
  }

  int pos = offset;
  for (int i = 0; i < cantidadEventos; i++) {
    todos[pos++] = byte(notasTemp[i]);
    todos[pos++] = byte((duracionesTemp[i] >> 8) & 0xFF);
    todos[pos++] = byte(duracionesTemp[i] & 0xFF);
  }

  // Marca de fin de canción (-2)
  todos[pos++] = byte(-2);
  todos[pos++] = 0;
  todos[pos++] = 0;

  saveBytes("melodias.bin", todos);

  // Actualiza el catálogo y deja seleccionada la melodía recién grabada
  actualizarCatalogoMelodias();
  if (totalMelodias > 0) {
    melodiaSeleccionada = totalMelodias - 1;
  }
}

// Escanea melodias.bin para saber cuántas canciones hay y cuántos eventos tiene cada una
void actualizarCatalogoMelodias() {
  byte[] datos = loadBytes("melodias.bin");
  totalMelodias = 0;

  if (datos == null || datos.length < 3) {
    melodiaSeleccionada = 0;
    return;
  }

  int eventosActuales = 0;
  for (int i = 0; i + 2 < datos.length; i += 3) {
    int nota = datos[i]; // Mantiene signo (-1 silencio, -2 fin de canción)
    if (nota == -2) {
      if (totalMelodias < eventosPorMelodia.length) {
        eventosPorMelodia[totalMelodias] = eventosActuales;
        totalMelodias++;
      }
      eventosActuales = 0;
    } else {
      eventosActuales++;
    }
  }

  if (melodiaSeleccionada >= totalMelodias) {
    melodiaSeleccionada = max(0, totalMelodias - 1);
  }
  println("Melodías detectadas en melodias.bin: " + totalMelodias);
}

// Carga en notasTemp y duracionesTemp la melodía elegida en el mini-menú (0 .. totalMelodias-1)
boolean cargarMelodia(int indiceObjetivo) {
  byte[] datos = loadBytes("melodias.bin");
  if (datos == null || datos.length < 3 || indiceObjetivo < 0 || indiceObjetivo >= totalMelodias) {
    cantidadEventos = 0;
    return false;
  }

  int melodiaActual = 0;
  int count = 0;

  for (int i = 0; i + 2 < datos.length; i += 3) {
    int nota = datos[i];
    int duracion = ((datos[i + 1] & 0xFF) << 8) | (datos[i + 2] & 0xFF);

    if (nota == -2) {
      if (melodiaActual == indiceObjetivo) {
        cantidadEventos = count;
        return (cantidadEventos > 0);
      }
      melodiaActual++;
      count = 0;
    } else if (melodiaActual == indiceObjetivo && count < 100) {
      notasTemp[count] = nota;
      duracionesTemp[count] = duracion;
      count++;
    }
  }

  cantidadEventos = 0;
  return false;
}

// Borra el historial de grabaciones en melodias.bin
void vaciarMelodias() {
  saveBytes("melodias.bin", new byte[0]);
  totalMelodias = 0;
  melodiaSeleccionada = 0;
  cantidadEventos = 0;
}
