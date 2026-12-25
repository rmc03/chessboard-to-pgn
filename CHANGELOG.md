# Cambios

El flujo de release copia en las notas de cada versión la sección `## <versión>` de este archivo.

## 0.4.0

Comprobado con pruebas automáticas y capturas de pantalla generadas; no se ha probado en un dispositivo físico.

- **Estilo nuevo, «Planilla»**: papel frío, tinta azul de bolígrafo y marcador amarillo para lo dudoso, esquinas
  rectas, tipografía Literata y Schibsted Grotesk, icono nuevo. Los ajustes de tablero anteriores se conservan
  («piedra» pasa a ser «tinta»).
- **Más compacta**: en un móvil caben el diagrama entero y todas sus acciones en una pantalla (antes no cabían), con el
  tablero a todo el ancho.
- **Acciones con nombre** bajo cada diagrama (Original, Voltear, Recorte, Jugadas, PGN y Lichess), y quitar en la
  cabecera. El FEN se copia desde la hoja de compartir (en Windows sigue siendo un botón).
- **Estilos de tablero**: Liso, Rayado e Impreso, con cinco tintas.
- **Jugadas y texto por diagrama**: nombre del capítulo, texto del libro y la solución tal como está impresa (R D T A C,
  inglés o figuritas), con variantes y comentarios. Cada jugada se comprueba contra el tablero y el `.pgn` sale en inglés,
  listo para importar en un Estudio de Lichess.
- **Casillas tapadas**: en diagramas en blanco y negro, lo que queda bajo un botón o un contador de color se marca como
  dudoso en lugar de leerse como si nada.
- **Modelo nuevo (v5)**: lee mejor libros impresos y muchos más diseños de piezas, y se equivoca sin avisar mucho menos
  (99 casillas frente a 667 en 1.800 diagramas sintéticos de prueba).
- **Capturas ampliadas** o de móviles con más resolución: la cuadrícula ya no se descuadra.
- **Buscar actualizaciones** en Ajustes → Acerca de: dice si hay una versión más nueva y abre su descarga. Es lo único
  que usa internet, y solo al pulsar el botón.

## 0.3.0

Todo está comprobado con pruebas automáticas y capturas de pantalla generadas; no se ha probado en un dispositivo físico.

- **Estilo nuevo, «Plaza»**: tableros de piedra con marco de granito, cinco piedras a elegir, cabecera y botones en verde de banco
  de parque, placas esmaltadas para los números de diagrama, tipografía Barlow, tema claro y oscuro e iconos nuevos.
- **Cinco juegos de piezas** a elegir.
- **Varias capturas en una sesión**, con el avance de cada tablero mientras se lee.
- **Compara cada diagrama con el recorte original**: Leído / Original, mantén pulsado el tablero para ver el original, y
  también dentro del editor de casilla.
- **Revisa las casillas dudosas una a una**.
- **Posiciones imposibles explicadas**, con el motivo.
- **Turno y enroques** por separado para cada diagrama.
- **Analizar en Lichess** desde cada diagrama.
- **Guardar .pgn, compartir y copiar**, con avisos antes de exportar si hay dudas o problemas.
- **Deshacer en lugar de confirmaciones**, y sin menús ocultos: las acciones están a la vista.
- **Recorte a mano** con zoom, lupa y cuadrícula; los botones de zoom se ven también cuando no se pueden usar.
- **Pantalla de Ajustes**: tema, piedra, estilo, coordenadas y piezas.
- **Windows**: atajos de teclado Ctrl+O (elegir captura) y Ctrl+S (guardar .pgn).
- **Peones blancos y negros distintos en Android** (de la 0.2.1): las piezas se dibujan con imágenes incluidas en la app, no
  con la fuente del sistema, que mostraba todos los peones como el mismo emoji oscuro.

## 0.2.0

- **Recortar a mano**: si un diagrama no se detecta o se lee mal, encierra el tablero con un rectángulo (esquinas
  arrastrables); basta con un recorte aproximado, el programa se ajusta solo a la cuadrícula. Cada diagrama tiene
  además **Ajustar recorte** para repetir su lectura.
- **Compartir** (Android) como texto o como archivo `.pgn`, y **Guardar .pgn** con el diálogo del sistema (Android y
  Windows). Menú ⋮ en cada diagrama: copiar FEN o PGN, compartir y ajustar recorte.
- **Lecturas erróneas corregidas en recortes ajustados.** Con una imagen recortada justo en el borde del tablero (o
  cortando un poco las casillas del borde), la cuadrícula quedaba desplazada hasta media casilla y aparecían
  "tableros" falsos; eso producía piezas mal leídas, incluido el color cambiado. Ahora la cuadrícula se ajusta igual
  con o sin margen.
- **Más tableros encontrados en capturas alejadas** (página con zoom pequeño).
- **Lectura 3–4 veces más rápida** (cálculo vectorial SIMD en el clasificador).
