# Guía de arte: cómo cambiar los gráficos sin tocar el juego

Los gráficos actuales son provisionales. El juego pide las cosas por nombre ("eleanor", "widener", "cuarto_silla") y `arte/catalogo.json` dice qué archivo usa cada una.

## Cambiar una pieza
1. Exporta un `.glb` siguiendo las reglas de abajo.
2. Cópialo a la ruta que ya aparece en `final`, por ejemplo `arte/final/personajes/eleanor.glb`.
3. Abre el proyecto en Godot una vez para que lo importe. Listo.

Si el archivo falta, el juego usa el provisional sin error. Si quedó chico o volteado, corrígelo en el catálogo:
`"final": {"modelo": "res://arte/final/muebles/cuarto_silla.glb", "escala": 1.1, "giro": 180, "mover": [0, 0, 0]}`

Comprobado el 25 de diciembre de 2026 con un personaje, un edificio y un mueble de prueba, editando solo el catálogo (`demo/prueba_arte.tscn`). Las animaciones de "caminar", "sentarse" y "hablar" funcionaron con el personaje cambiado.

## Reglas para todo
- Formato glTF binario (`.glb`), en metros, eje Y hacia arriba.
- Origen en el centro de la base, frente hacia +Z.
- Materiales PBR: color, normal, rugosidad y metal. Sin luces ni sombras pintadas en el color.
- Sin escudos, logos ni marcas reales.
- Nada de personas reales.

| Tipo | Triángulos | Texturas |
|---|---|---|
| Personaje principal | 25,000 a 40,000 | 2048, con cabeza aparte en 2048 |
| Gente de fondo | 6,000 a 10,000 | 1024 |
| Edificio | 20,000 a 60,000 | 2048 repetibles |
| Mueble | 1,000 a 8,000 | 1024 |
| Objeto de mano | 300 a 1,500 | 512 |

## Reglas para personajes
- Siempre vestidos. La ropa va pegada al modelo.
- Usan el esqueleto del juego: `demo/gente/cuerpo_f.glb` o `cuerpo_m.glb`. Mismos nombres de huesos y misma pose de descanso. Un esqueleto distinto de Mixamo o de un generador se tiene que pasar a este antes.
- No llevan animaciones propias: usan las del juego.
- Para que hablen y parpadeen, el modelo necesita estas formas (blend shapes): `parpadeo`, `boca`, `sonrisa`, `triste`, `duda`, `sorpresa`, `e`, `u`, `mbp`, `cejas`. También sirven los nombres de ARKit. Sin ellas el personaje funciona, con la cara quieta.
- Un personaje final trae su ropa fija: no se cambia según la escena. El protagonista ("tu") conviene dejarlo para el último, porque perdería el armario y el espejo.

## Luces y cámaras
`arte/escenas.json` tiene color, fuerza de luz y lado de la cámara de cada escena interior de la historia. Falta pasar ahí las escenas del primer día y las de exterior, que siguen en el código.

## Qué pedir a un generador 3D
Cambia lo que está entre corchetes:
> Full-body game character, fully clothed, neutral A-pose, [young woman, 19, tall, short black hair, wool blazer], realistic proportions, clean topology, PBR textures, no logos, plain background.

> Game-ready prop, [wooden dorm desk chair, worn oak], real-world scale, PBR textures, no logos, centered, plain background.

> Game-ready building exterior, [neoclassical library, wide granite steps, twelve tall columns, red brick], modular, PBR textures, no signs or crests, plain background.

A un artista pídele lo mismo más: archivo fuente, esqueleto del juego y las diez formas de la cara.

## Orden recomendado

### 1. Lo que más se ve
| Pieza | Nombre en el catálogo |
|---|---|
| Eleanor: Alta, saco, seria | `personajes/eleanor` |
| Theo: Compañero de cuarto, botas, sonrisa | `personajes/theo` |
| Mateo: 15 años, capucha y pelota | `personajes/mateo` |
| Zara: Primer año, audífonos | `personajes/zara` |
| Rosario: 60, delantal, manos ocupadas | `personajes/rosario` |
| Walter: Conserje, 65, llaves | `personajes/walter` |
| Whitcomb: 80, bastón, traje | `personajes/whitcomb` |
| Julian: 20, cansado, ropa de trabajo | `personajes/julian` |
| Adrian: 21, impecable | `personajes/adrian` |

### 2. Edificios
La medida es la del bloque actual, que puede incluir escalones y jardineras. Conserva el contorno: los choques del campus usan la forma actual.

| Pieza | Ancho × alto × fondo (m) |
|---|---|
| `edificios/widener` | 80 × 21 × 105 |
| `edificios/admisiones` | 27 × 16 × 48 |
| `edificios/memorial_church` | 67 × 67 × 49 |
| `edificios/dormitorio` | 23 × 18 × 36 |
| `edificios/memorial_hall` | 97 × 60 × 64 |
| `edificios/science_center` | 141 × 39 × 95 |
| `edificios/tribunal` | 69 × 21 × 37 |
| `edificios/ingenieria` | 55 × 22 × 79 |

### 3. Tu cuarto
| Pieza | Nombre | Ancho × fondo (m) |
|---|---|---|
| Tu cama | `muebles/cuarto_cama` | 1.02 × 2.05 |
| Escritorio | `muebles/cuarto_escritorio` | 1.3 × 0.65 |
| Armario | `muebles/cuarto_armario` | 1.16 × 0.58 |
| Silla de madera | `muebles/cuarto_silla` | 0.46 × 0.46 |
| Lámpara de mesa | `muebles/cuarto_lampara` | 0.2 × 0.2 |
| Despertador | `muebles/cuarto_reloj` | 0.12 × 0.12 |
| La maleta con la que llegaste | `muebles/cuarto_maleta` | 0.72 × 0.28 |
| Alfombra | `muebles/cuarto_alfombra` | 1.6 × 1.2 |
| Laptop | `muebles/cuarto_laptop` | 0.4 × 0.3 |
| Planta | `muebles/cuarto_planta` | 0.18 × 0.18 |
| Planta grande | `muebles/cuarto_planta_g` | 0.62 × 0.62 |
| Buró | `muebles/cuarto_buro` | 0.5 × 0.38 |
| Librero | `muebles/cuarto_librero` | 0.9 × 0.34 |
| Sillón de los sesenta | `muebles/cuarto_sillon` | 0.86 × 0.98 |
| Sillón de abuelo | `muebles/cuarto_sillon_v` | 0.78 × 0.72 |
| Puf | `muebles/cuarto_puf` | 0.6 × 0.45 |
| Mesita | `muebles/cuarto_mesita` | 0.46 × 0.4 |
| Baúl | `muebles/cuarto_cofre` | 0.76 × 0.6 |
| Estante de pared a piso | `muebles/cuarto_repisa_g` | 0.9 × 0.26 |
| Consola de juegos | `muebles/cuarto_consola` | 0.32 × 0.28 |
| Grabadora | `muebles/cuarto_radio` | 0.46 × 0.16 |
| Tetera | `muebles/cuarto_te` | 0.18 × 0.2 |
| Busto que nadie reclamó | `muebles/cuarto_busto` | 0.22 × 0.24 |
| Tablero de ajedrez | `muebles/cuarto_ajedrez_c` | 0.42 × 0.42 |
| Microscopio | `muebles/cuarto_micro` | 0.2 × 0.36 |
| Cojines | `muebles/cuarto_cojines` | 0.55 × 0.45 |
| Canasta | `muebles/cuarto_canasta` | 0.42 × 0.34 |
| Espejo antiguo | `muebles/cuarto_espejo_p` | 0.5 × 0.72 |
| Diana de dardos | `muebles/cuarto_dardos` | 0.44 × 0.44 |
| Reloj de pared | `muebles/cuarto_relojp` | 0.32 × 0.32 |
| Serie de luces | `muebles/cuarto_serie` | 1.8 × 0.3 |
| Tira de luz | `muebles/cuarto_tira` | 1.4 × 0.05 |
| Banderín | `muebles/cuarto_banderin` | 0.8 × 0.34 |
| Pizarrón de corcho | `muebles/cuarto_corcho` | 0.8 × 0.56 |

### 4. Resto de los personajes
Con nombre: `camila`, `lucia`, `jiwoo`, `amina`, `nour`, `ines`, `marsh`, `ravi`, `kai`, `daniel`.

Gente de fondo: `g1`, `g2`, `g3`, `g4`, `g5`, `g11`, `g13`, `g15`, `g6`, `g7`, `g8`, `g9`, `g10`, `g12`, `g14`, `g16`.

### 5. Calle y objetos
Calle: `farol`, `banca`, `silla0`, `silla1`, `silla2`, `silla3`, `silla4`, `carpa0`, `carpa1`.

Objetos: `john_harvard`, `escoba`, `taza`, `carpeta`, `recuerdo_cohetes`, `recuerdo_medicina`, `recuerdo_derecho`.

### 6. Muebles de interiores (76)
Ya son modelos con texturas PBR; son los últimos que hace falta cambiar.

### 7. Campus completo
`escenarios/campus` cambia todo el mapa de una vez. Es lo más caro. Los edificios sueltos dan más resultado por menos trabajo.
