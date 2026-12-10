int[] notasTemp = new int[100];
int[] duracionesTemp = new int[100];
int cantidadEventos = 0;

// Guarda en modo append
void guardarPC() {
  byte[] viejos = loadBytes("melodias.bin");
  int offset = (viejos!=null) ? viejos.length : 0;
  
  // Cada evento ocupa 3 bytes + 3 bytes de marca de fin (-2)
  int bytesNuevos = (cantidadEventos * 3) + 3;
  byte[] todos = new byte[offset + bytesNuevos];
  
  // 1. Copiamos lo que ya existía en el archivo
  for (int i=0; i<offset; i++) {
    todos[i]=viejos[i];
  }
  
  // 2. Agregamos los eventos nuevos partiendo la duración en 2 bytes
  int pos=offset;
  for (int i=0; i<cantidadEventos; i++) {
    todos[pos++] = byte(notasTemp[i]);
    todos[pos++] = byte(duracionesTemp[i] / 256); // Parte alta
    todos[pos++] = byte(duracionesTemp[i] % 256); // Parte baja
  }
  
  // 3. Marca de fin de canción (-2)
  todos[pos++]=byte(-2);
  todos[pos++]=0;
  todos[pos++]=0;
  
  saveBytes("melodias.bin", todos);
}
