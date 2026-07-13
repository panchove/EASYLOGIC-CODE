# 🛰️ Plataforma y Lenguaje — Galileosky / EasyLogic

Referencia sobre el entorno de ejecución y el lenguaje de los scripts `*.gcl` de este
repositorio.

## 1. ¿Qué es Galileosky?

Galileosky es un fabricante de **controladores telemáticos** (p. ej. la línea SmartTank)
para monitoreo de combustible y flotas. Los scripts de este repo corren sobre el
**motor de scripting EasyLogic** integrado en el firmware del controlador.

## 2. El lenguaje NO es C

A pesar de tener extensión `.gcl` (una convención de este repo; ver §2.1), cada archivo es
un script **GSS (Global Scripting System)**
escrito en el lenguaje **"C-Like" de EasyLogic**, un DSL derivado de **Pawn / Small**
(también conocido como *Base Logic*). No es C compilable con `gcc`/`clang`.

### Diferencias clave con C estándar

- **Sin preprocesador ni headers:** no hay `#include`, no hay `.h`, no hay linker. Cada
  `*.gcl` es un **programa independiente** que se carga y ejecuta por separado.
- **Sin libc:** no existen `printf`, `malloc`, `stdio.h`, etc. La salida se hace con
  `Diagnostics(fmt, ...)` y `DiagnosticsHex(buf, len)`.
- **Tipado propio:** todo valor es una "celda" de 32 bits. No hay `uint8_t`/`int16_t`.
- **Arreglos `{}` vs `[]`:**
  - `new buf{256}` → arreglo de **bytes empaquetados** (índice `buf{i}`).
  - `new arr[8]` → arreglo de **celdas de 32 bits** (índice `arr[i]`).
  - Mezclarlos corrompe datos.
- **Palabras clave Pawn:** `new`, `const`, `forward` (declaración adelantada),
  punto de entrada `main()` o `tmain()` (inconsistente entre archivos).
- **API nativa del firmware (built-ins):** `PortInit`/`PortWrite`/`PortRead`,
  `GetVar`/`SetVar`, `TagWriteArray`/`TagWriteValue`, `CRC16`, `SavePoint`,
  `CANInit`/`CANSend`/`CANReceive`, `SocketOpen`/`SocketSend`/`SocketRecv`,
  `FileWrite`/`FileRead`, `Delay`, `GetIMEI`, etc.

### 2.1 Extensión `.gcl` (convención del repo)

Los scripts usan la extensión **`.gcl`** ("Galileosky C-Like"). Es solo una **convención
de este repositorio** para diferenciarlos de C real y permitir resaltado de sintaxis
propio (ver la extensión de VSCode en [`clike-vscode/`](../clike-vscode/)). **No afecta el
despliegue**: EasyLogic no importa archivos; el código se carga por **copy-paste** en el IDE
del fabricante, así que la extensión es irrelevante para el dispositivo.

### 2.2 Librerías estándar disponibles (`#include`)

Aunque en este repo **no se usan `#include`** (cada script es autocontenido; ver §2), el
lenguaje soporta librerías estándar de Pawn **desde firmware 44.3 / Configurator 5.1.05**:

| Librería   | Directiva              | Disponibilidad                          |
|------------|------------------------|-----------------------------------------|
| **Core**   | `#include <core>`      | General                                 |
| **Float**  | `#include <float>`     | Solo 7X (fw ≥44.3) y modelo 10          |
| **Fixed**  | `#include <fixed>`     | Solo 7X (fw ≥44.3) y modelo 10          |
| **Rational** | `#include <rational>` | Solo 7X (fw ≥44.3) y modelo 10         |
| **String** | `#include <string>`    | Solo 7X (fw ≥44.3) y modelo 10          |

También se pueden incluir archivos por ruta relativa
(`#include "..\..\_libs\string\string.h"`) y usar `#define`. **Recomendación:** mantener
los scripts autocontenidos (sin `#include`) por compatibilidad con firmwares anteriores a
44.3 y porque el despliegue es por copy-paste de un único archivo.

## 3. Compilación y despliegue

- Los scripts se compilan con el **IDE del fabricante (EasyLogic)**, que produce un
  binario **`.gss`** que se carga en el controlador.
- **No hay Makefile, CMake ni CI** en este repo; el build es manual.
- Los `.gss` **no están versionados** en el repositorio.

## 4. Pitfalls frecuentes (Pawn / Base Logic)

Documentados en [`PRD-KEYS-SYNC.md` §5.1](./PRD-KEYS-SYNC.md) y resumidos aquí:

| Problema                                    | Causa                                  | Solución                                        |
|---------------------------------------------|----------------------------------------|-------------------------------------------------|
| Crash `exec=4, ret=0`                       | `new` dentro de `for` → stack overflow | Declarar TODAS las vars al inicio de la función |
| `Initialization data exceeds declared size` | No contar el null terminator           | Buffer +1                                       |
| `%02X` no funciona en `Diagnostics`         | El formateador no soporta hex          | Conversión manual con tabla `hex_chars`         |
| `UTC_TIME` no existe                        | Variable incorrecta                    | Usar `UNIX_TIME`                                |
| Función no encontrada                       | Orden de declaración                   | Definir funciones ANTES de `main()`             |

## 5. Referencias en este repo

- `AGENTS.md` — reglas de convención para agentes de IA.
- `docs/PRD-KEYS-SYNC.md` — PRD de sincronización de llaves iButton (ejemplo real de uso).
- `common/descriptor.py`, `common/descriptor.sql` — referencias offline del descriptor universal.
- `docs/LIBRERIAS-CLIKE.md` — funciones de las librerías estándar (`#include` core/float/fixed/rational/string).
