# 📚 Librerías estándar de C-Like (EasyLogic / Pawn)

Funciones documentadas en `docs/clike-scripting.txt` (manual del lenguaje). Se activan con
`#include` y están disponibles **desde firmware 44.3 / Configurator 5.1.05**.

> ⚠️ **Disponibilidad por hardware:** `core` es general; `float`, `fixed`, `rational` y
> `string` solo en **7X (fw ≥ 44.3)** y **modelo 10**. En este repo los scripts son
> autocontenidos y **no usan `#include`** (ver `docs/PLATAFORMA.md` §2.2).

---

## Core — `#include <core>`

General (todos los dispositivos con soporte de librerías).

| Función                 | Descripción                                                                |
|-------------------------|----------------------------------------------------------------------------|
| `heapspace()`           | Espacio libre (bytes) en la sección stack/heap del script.                 |
| `funcidx(const name[])` | Índice de una función `public` (o que empieza por `@`); `-1` si no existe. |
| `numargs()`             | Número de argumentos recibidos por la función (útil con nº variable).      |
| `getarg(...)`           | Obtiene el valor de un argumento recibido por referencia.                  |
| `setarg(...)`           | Cambia el valor de un argumento recibido por referencia.                   |
| `tolower(c)`            | Convierte un carácter a minúscula.                                         |
| `toupper(c)`            | Convierte un carácter a mayúscula.                                         |
| `swapchars(v)`          | Reordena los bytes de una celda en orden inverso.                          |
| `max(a, b)`             | Devuelve el mayor de dos números.                                          |
| `clamp(v, min, max)`    | Lleva un número al rango `[min, max]`.                                     |

---

## Float — `#include <float>`

Solo 7X (fw ≥ 44.3) y modelo 10.

| Función               | Descripción                                                          |
|-----------------------|----------------------------------------------------------------------|
| `float(i)`            | Convierte entero a valor en coma flotante.                           |
| `floatVar(name)`      | Convierte una variable global EasyLogic `float` para usarla en Pawn. |
| `strfloat(const s[])` | Convierte string a `Float`.                                          |
| `floatmul(a, b)`      | Multiplicación.                                                      |
| `floatdiv(a, b)`      | División.                                                            |
| `floatadd(a, b)`      | Suma.                                                                |
| `floatsub(a, b)`      | Resta.                                                               |
| `floatfract(f)`       | Parte fraccionaria.                                                  |
| `floatround(f, mode)` | Redondeo.                                                            |
| `floatcmp(a, b)`      | Comparación.                                                         |
| `floatpower(f, e)`    | Potencia.                                                            |
| `floatsqroot(f)`      | Raíz cuadrada.                                                       |
| `floatlog(f, base)`   | Logaritmo.                                                           |
| `floatsin(f, mode)`   | Seno de un ángulo.                                                   |
| `floatcos(f, mode)`   | Coseno de un ángulo.                                                 |
| `floattan(f, mode)`   | Tangente de un ángulo.                                               |
| `floatabs(f)`         | Valor absoluto.                                                      |

---

## Fixed — `#include <fixed>`

Solo 7X (fw ≥ 44.3) y modelo 10 (aritmética de punto fijo, 3 decimales).

| Función               | Descripción                                      |
|-----------------------|--------------------------------------------------|
| `strfixed(const s[])` | Convierte string a variable `Fixed`.             |
| `fmul(a, b)`          | Multiplicación.                                  |
| `fdiv(a, b)`          | División.                                        |
| `ffract(f)`           | Parte fraccionaria (resto de división por 1000). |
| `fround(f, mode)`     | Redondeo.                                        |
| `fpower(f, e)`        | Potencia.                                        |
| `fsqroot(f)`          | Raíz cuadrada.                                   |
| `fabs(f)`             | Valor absoluto.                                  |

---

## Rational — `#include <rational>`

Solo 7X (fw ≥ 44.3) y modelo 10. El manual no lista funciones adicionales aparte de la
introducción; reutiliza las operaciones de `core`/`float`.

---

## String — `#include <string>`

Solo 7X (fw ≥ 44.3) y modelo 10.

| Función                                   | Descripción                                        |
|-------------------------------------------|----------------------------------------------------|
| `strpack(dest[], const src[])`            | Empaqueta una cadena (4 chars/celda).              |
| `strunpack(dest[], const src[])`          | Desempaqueta una cadena.                           |
| `ispacked(const s[])`                     | `true` si la cadena está empaquetada.              |
| `strcopy(dest[], const src[])`            | Copia una cadena.                                  |
| `strcat(dest[], const src[])`             | Concatena dos cadenas.                             |
| `strmid(dest[], const src[], start, len)` | Extrae parte de una cadena.                        |
| `strins(dest[], const src[], pos)`        | Inserta subcadena en una posición.                 |
| `strdel(dest[], start, len)`              | Elimina parte de una cadena.                       |
| `strcmp(const a[], const b[])`            | Compara dos cadenas.                               |
| `strfind(const s[], const sub[])`         | Primera ocurrencia de una subcadena.               |
| `strval(const s[])`                       | Lee un entero desde una cadena.                    |
| `valstr(dest[], value)`                   | Convierte entero a cadena.                         |
| `uudecode(dest{}, const src[])`           | Decodifica texto UUE a binario (arreglo de bytes). |
| `uuencode(dest[], const src{}, len)`      | Codifica binario a texto UUE.                      |
| `memcpy(dest[], src[], len)`              | Copia datos de un arreglo a otro.                  |
| `strequal(const a[], const b[])`          | Compara variables/valores de cadena.               |

---

## Referencia

- Manual completo: `docs/clike-scripting.txt` (secciones Core L2372, Float L2670, Fixed
  L3146, Rational L3388, String L3410).
- Convenciones del repo: `docs/PLATAFORMA.md` §2.2.
