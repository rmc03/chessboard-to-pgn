# Especificación de UX y estilo visual — Chess to PGN 0.4 (mundo «Planilla»)

Documento de trabajo del rediseño. La verdad de producto está en [`PRODUCT.md`](../PRODUCT.md) y el sistema visual,
con sus valores, en [`DESIGN.md`](../DESIGN.md); aquí están las decisiones de diseño y la disposición de cada pantalla.
Plataforma: Flutter, Material 3, Android (principal) y Windows (ventana ancha).
Modo de la superficie (impeccable): **Operate** — el usuario viene a hacer una tarea; la marca vive en el detalle.

## 1. Dirección: «Planilla»

La planilla de anotar partidas: papel frío, casillas regladas, tinta de bolígrafo azul y un marcador amarillo para lo
que hay que volver a mirar. Sustituye a la dirección anterior («Plaza»: placas esmaltadas, piedra y Barlow) **a petición
del autor** (25-12-2026), que quiso un estilo visual nuevo y una interfaz más compacta.

- **Gesto propio: la hoja reglada.** Cada diagrama es una hoja: cabecera con su número y lo que hay que mirar, tablero,
  quién mueve (el cuadrado hueco o relleno que los libros ponen junto al diagrama) y una fila de casillas con nombre
  para actuar. Las reglas separan, la tinta marca lo que se puede pulsar y el marcador señala la duda.
- **Compacto es un requisito, no un adorno:** en un móvil de 412 × 915 dp el primer diagrama con todas sus acciones
  cabe en pantalla, con el tablero a todo el ancho menos 12 dp por lado.
- **Lo que se rechaza:** tarjetas con sombra, cápsulas, menús ⋮, el gris con tablero verde de las webs de ajedrez y el
  Material por defecto.
- **Direcciones descartadas** (quedan por si el autor quiere cambiar): «Informador» (blanco, negro y bermellón, diagramas
  rayados, mayúsculas condensadas: agresiva, y el rayado se lee mal en el móvil) y «Nocturno» (ciruela y latón, serifa,
  esquinas redondas: se parece a otras apps de ajedrez y el latón compite con el ámbar de duda).

## 2. Tokens

Los valores completos están en [`DESIGN.md`](../DESIGN.md) y en `app/lib/src/ui/tokens.dart` y `theme.dart`, que son los
únicos archivos con colores escritos.

| Rol | Claro | Oscuro |
|---|---|---|
| Fondo y barra superior | papel `#F4F6FB` | mesa azul noche `#0E1220` |
| Hoja de diagrama, barra de exportar, hojas inferiores | `#FFFFFF` | `#161B2E` |
| Primario (bolígrafo) | `#2440B3` | `#AEBBFF` |
| Texto / secundario | `#141A30` / `#4A5373` | `#E8EBF7` / `#ACB4D0` |
| Dudosa (marcador y marca en el tablero) | `#FFE27A` / `#D98E00` | `#4D3D07` / `#FFB93D` |
| Error | `#B3261E` | `#FF9D93` |

- **Tintas del tablero** (ajuste «Tinta»): Azul (defecto), Verde, Sepia, Rojo y Grafito. Solo cambian el tablero.
  Casillas oscuras en tono medio (L* 55–65) para que piezas blancas y negras se lean; el tablero es igual en los dos
  temas.
- **Estilos** (ajuste «Estilo»): Liso (defecto), Rayado (casillas oscuras rayadas en la tinta) e Impreso (rayado negro
  sobre blanco, como un libro).
- **Formas:** 4 dp en controles, 8 dp en contenedores; nunca cápsulas. Sin sombras.
- **Tipografía** (incluida, OFL): Literata (cabeceras y números de diagrama), Schibsted Grotesk (interfaz), Sofia Sans
  Condensed (etiquetas de la fila de acciones y nombres de campo) y JetBrains Mono (FEN y PGN).
- **Rejilla** 4 dp: 4, 8, 12, 16, 24, 32. Objetivos táctiles ≥ 48 dp.
- **Movimiento:** 150–250 ms, solo para cambios de estado; con «quitar animaciones», corte.

Ajustes guardados por la versión 0.3 (piedras y estilo «piedra») se convierten solos a las tintas y al estilo Liso.

## 3. Tablero y piezas

- `BoardView`: tinta, estilo, coordenadas opcionales dentro de las casillas del borde (sin franja aparte), orientación y
  un filete de 1–2 dp.
- Piezas SVG elegibles (cinco juegos); por defecto **Cburnett**. Las piezas nunca dependen de fuentes del sistema.
- **Casilla dudosa:** filete ámbar de 2 dp con borde oscuro y esquina doblada; en oscuro, además, un leve halo. Nunca
  solo por color.
- **Casilla seleccionada:** anillo azul de 3 dp (oscurecido hasta 3,2:1 sobre la tinta) con filete blanco.

## 4. Pantallas

### 4.1 Inicio / sesión (`/`)

Barra superior de 52 dp: «Chess to PGN» y **Ajustes**, con una regla gruesa debajo.

**Vacío (primera vez):** «Pasa tus diagramas a PGN», un diagrama de ejemplo dibujado con el tablero y las piezas
actuales (con su número, «2 casillas dudosas» y «Ejemplo»), tres pasos numerados (haz una captura de la página, elige la
imagen, revisa y exporta) y, fijo abajo, **Elegir captura** con «Todo se procesa en el dispositivo.» En ancho ≥ 840 dp,
el ejemplo y los pasos van lado a lado.

**Con diagramas:** grupos por captura. La cabecera de captura es una sola fila: miniatura, «CAPTURA 1», «3 diagramas»,
recortar otro tablero y quitar. Debajo, una hoja por diagrama (4.2). La sesión **acumula** capturas. Barra inferior bajo
una regla gruesa: «N diagramas» (y «N con avisos», que lleva al primero), **Guardar .pgn**, **Compartir** (Android) o
**Copiar PGN** (Windows) y **Añadir captura** (botón de 48 dp en móvil; FAB extendido desde 600 dp). Donde no caben las
etiquetas, quedan solo los iconos. Al final de la lista, **Quitar todas las capturas**.

**Leyendo:** el grupo aparece al instante con hojas-esqueleto y «Leyendo 2 de 4…» con una barra de progreso bajo la
cabecera. Nunca un indicador a pantalla completa; lo ya leído se puede usar.

**Fallos:** banda dentro del grupo de esa captura, con causa y salida: «No se encontró ningún tablero en esta captura.
Si el diagrama es pequeño, recórtalo a mano.» (**Recortar a mano** · **Quitar captura**) o «No se pudo leer esta
captura. Inténtalo de nuevo.» (**Reintentar** · **Quitar captura**).

**Ancho:** por debajo de 480 dp las hojas van de borde a borde; desde ahí van enmarcadas, centradas y con 440 dp como
máximo; ≥ 840 dp dos columnas y ≥ 1240 dp tres. En una fila, las cabeceras igualan su altura y las filas de acciones
se alinean abajo.

### 4.2 Hoja de diagrama

De arriba abajo:

1. **Cabecera** reglada en tres celdas: número (Literata, tinta), estado y **quitar**. El estado es «N casillas dudosas
   · Revisar» sobre una banda de marcador (botón), «Posición imposible» en rojo con el primer motivo (con «Cambiar
   turno» si lo arregla, y la banda de dudas debajo si las hay) o un discreto «Nada por revisar».
2. **Tablero** a todo el ancho. Mantener pulsado muestra el original de la captura (la primera vez se avisa con una línea
   bajo el primer tablero; en ventanas de varias columnas, con un aviso breve abajo). Tocar una casilla la edita.
3. **Quién mueve:** segmentado **Mueven blancas | Mueven negras**, cada uno con su cuadrado. Si un jaque fuerza el
   turno, se fija y una línea con candado lo explica.
4. **Enroques:** una línea con chips solo para los posibles (cada uno con el cuadrado de su bando), activos por defecto.
5. **Jugadas y texto** (cuando hay algo): una fila reglada con el nombre del capítulo (o el texto) y «6 jugadas, todas
   legales.» o la primera que no lo es (cuenta como aviso al exportar).
6. **Fila de acciones**, casillas con icono y nombre: **Original** · **Voltear** · **Recorte** · **Jugadas** · **PGN**
   (compartir o copiar; en Windows también **FEN**) · **Lichess** (rellena: la principal). Si las etiquetas no caben,
   dos filas. En Android, **Copiar FEN** está en la hoja de compartir, con la línea FEN.

**Editar una casilla:** hoja inferior «Casilla e4» con lo que se leyó junto al recorte original, dos filas de seis
piezas, **Vacía** y, si era dudosa, **Está bien**. «Revisar» encadena las dudosas en la misma hoja («Dudosa 2 de 3»).

**Jugadas y texto:** hoja inferior con **Nombre del capítulo**, **Texto del libro** y **Jugadas**; se guarda al escribir
y las jugadas se comprueban contra el tablero en cada cambio.

**Quitar** un diagrama o una captura no pide confirmación: aviso con **Deshacer**.

### 4.3 Recortar a mano

Pantalla completa con la captura sobre fondo oscuro. Pellizcar o rueda para ampliar, botones de zoom, rectángulo con
cuatro esquinas de 48 dp y bordes arrastrables, rejilla 8×8 dentro del rectángulo y **lupa** al arrastrar. Barra inferior
de una regla gruesa: ayuda corta, **Restablecer** y **Leer este tablero** (el único botón relleno).

### 4.4 Ajustes

Vista previa del tablero fija arriba (en ancho ≥ 840 dp, en su propia columna). Secciones:

- **Apariencia:** Tema (Sistema / Claro / Oscuro) y **Tinta del tablero** (cinco muestras con nombre).
- **Tablero:** **Estilo** (Liso / Rayado / Impreso), Coordenadas y **Piezas** (rejilla de vistas previas con autor).
- **Acerca de:** versión, **Buscar actualizaciones**, «Todo se procesa en el dispositivo», licencias (piezas, fuentes
  y paquetes). Buscar actualizaciones es lo único que usa la red, y solo al pulsarlo; si hay una versión nueva, el
  botón pasa a ser **Descargar la versión X** y abre su página en el navegador.

Los ajustes se guardan (`shared_preferences`) y se aplican en vivo.

## 5. Textos

Español, tuteo, frases cortas. Los botones nombran la acción («Guardar .pgn», «Leer este tablero»). Los errores dicen
qué pasó y cómo seguir. Sin exclamaciones ni jerga de visión artificial. «Diagrama», «casilla dudosa», «captura»,
«recorte».

## 6. Accesibilidad

Contraste AA (4,5:1 texto, 3:1 texto grande y gráficos) en los dos temas, comprobado por pruebas. `Semantics` en tablero
(«e4, caballo blanco, dudosa»), en la fila de acciones (un nodo por casilla, con la acción entera como nombre), en las
muestras de tinta y en los juegos de piezas. Foco visible y orden lógico con teclado en Windows. Todo funciona a tamaño
de fuente 1,3× sin recortes. Objetivos táctiles de 48 dp.

## 7. Verificación

Arnés de capturas (`flutter test` con fuentes reales) que genera PNG de cada pantalla y estado en claro y oscuro a tamaño
de móvil (412×915 dp, también a 1,3×) y de ventana (1280×800 dp). `test/ui/compactness_test.dart` comprueba que el primer
diagrama con sus acciones cabe en el móvil. Ningún cambio de UI se da por bueno sin mirar las capturas.
