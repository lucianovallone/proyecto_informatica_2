

// Guarda una lista de eventos (nota y duración) al final del archivo binario
void guardarMelodiaBinaria(ArrayList<int[]> melodiaGrabada) {
  try {
    // El parámetro 'true' activa el modo append (no sobrescribe el archivo)
    FileOutputStream fos = new FileOutputStream(sketchPath("melodias.bin"), true);
    DataOutputStream dos = new DataOutputStream(fos);

    for (int[] evento : melodiaGrabada) {
      dos.writeByte(evento[0]);  // 1 byte: tecla (0..12) o silencio (-1)
      dos.writeShort(evento[1]); // 2 bytes: duración en ms
    }

    // Marca de fin de canción (3 bytes) para saber dónde corta esta melodía
    dos.writeByte(-2);
    dos.writeShort(0);

    dos.close();
    println("Melodía guardada con éxito en melodias.bin");
  } catch (IOException e) {
    println("Error al escribir el archivo binario: " + e.getMessage());
  }
}
