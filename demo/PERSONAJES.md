# Contrato de personajes

Cualquier modelo que cumpla esto entra al juego cambiando solo su archivo; la historia, las escenas y los retos no se tocan. `Persona.validar()` lo revisa al cargar y escribe en la consola lo que falte.

## Archivo
- `demo/personajes/<id>.glb` y una ficha en `demo/datos/personajes.json` con el mismo `<id>`.
- Mira hacia +Z, Y hacia arriba, en metros, con los pies en y = 0.

## Esqueleto (obligatorio)
Un `Skeleton3D` con estos huesos, con los nombres del esqueleto de Unreal (los usan MakeHuman "game engine", MetaHuman y la mayoría de los paquetes de animación):

| Hueso | Para qué se usa |
|---|---|
| `head` | La cabeza voltea hacia quien habla; la cámara de diálogo apunta ahí |
| `neck_01` | Base del cuello |
| `hand_l`, `hand_r` | Objetos en la mano (escoba, bici, charola) |

## Animaciones
En un `AnimationPlayer` del mismo archivo. Solo `Quieto` es obligatoria; si falta otra, el personaje se queda quieto en vez de romper la escena y aparece un aviso.

| Animación | Quién la usa |
|---|---|
| `Quieto` | Todos |
| `Caminar`, `Trotar`, `Timido`, `Pedalear`, `Tomar` | Jugador |
| `Hablar`, `Saludar`, `Sentado`, `SentadoHablar` | Personajes con diálogo |
| `Agacharse` | Ji-woo (la bici) |

## Gestos de la cara (formas)
Opcionales para la gente de fondo; obligatorios `parpadeo` y `boca` para quien habla. Sirven los nombres del juego o los de ARKit (MetaHuman, Ready Player Me), en cualquier malla:

| Gesto | Nombres que acepta |
|---|---|
| parpadeo | `parpadeo`, `eyeBlinkLeft`, `eyeBlinkRight` |
| boca | `boca`, `jawOpen` |
| sonrisa | `sonrisa`, `mouthSmileLeft`, `mouthSmileRight` |
| triste | `triste`, `mouthFrownLeft`, `mouthFrownRight`, `browInnerUp` |
| duda | `duda`, `browDownLeft`, `mouthPressLeft` |
| sorpresa | `sorpresa`, `eyeWideLeft`, `eyeWideRight`, `browInnerUp` |

La lista está en `Persona.FORMAS`; para otro programa de modelado basta agregar sus nombres ahí.

## Materiales
- Modelos de MakeHuman: materiales llamados `piel`, `ropa`, `pelo`, `zapato`, `ojo`, `ceja`. El juego les pone la textura y el color que dice la ficha (por eso un mismo modelo sirve para varias personas).
- Modelos realistas que traen sus propios materiales: poner `"materiales_propios": true` en su ficha y el juego los deja como vienen.

## Para pasar un personaje a realista
a. Exportar el modelo nuevo como `.glb` con el esqueleto de arriba (MetaHuman ya lo trae).
b. Pasarle las animaciones (retarget en Blender al mismo esqueleto) con los nombres de la tabla.
c. Reemplazar `demo/personajes/<id>.glb`, poner `"materiales_propios": true` y correr el juego: la consola dice qué falta.
