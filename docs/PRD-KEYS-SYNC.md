# 📋 PRD — Sincronización de Llaves iButton (ATS/Layrz → Galileosky)

**Fuente de verdad:** `keysync/test_keysync.gcl` (script completo, 301 líneas).
**Plataforma:** Galileosky (SmartTank) — lenguaje C-like / EasyLogic (ver `docs/clike-scripting.txt`).
**Servidor:** ATS/Layrz en `galileosky.ats.layrz.dev:20505` (TCP).
**Estado:** Implementado. Pendiente de validación en dispositivo real.

> Este documento se genera a partir del código fuente. Donde el comportamiento del
> firmware no es verificable desde el repo, se marca como **PENDIENTE**.

---

## 1. 🎯 OBJETIVO

Sincronizar de forma **remota y automática** la lista de llaves iButton autorizadas
en un controlador Galileosky, reemplazando completamente la lista anterior cuando
ATS/Layrz cambia los permisos de un activo.

- El servidor ATS empuja las llaves paginadas vía socket TCP.
- El dispositivo las vuelca a `/keys_received.txt` (MicroSD) y las carga con los
  comandos nativos `AddKey`/`DelKey`/`KeyCount`/`KEYSIZE` (MicroSD).
- Se limpia la **flash interna** antes de cargar (requisito del PRD original: evitar
  "llaves fantasma", ya que el dispositivo valida iButton contra flash y MicroSD a la vez).

---

## 2. 🏗️ ARQUITECTURA

| Componente                                  | Rol                                                            |
|---------------------------------------------|----------------------------------------------------------------|
| ATS/Layrz                                   | Autoridad de permisos; sirve llaves paginadas por socket TCP   |
| Galileosky (script)                         | Cliente: login, recepción, persistencia local, carga de llaves |
| MicroSD (`/keys_received.txt` + `keys.bin`) | Almacenamiento de las llaves activas (`AddKey`/`DelKey`)       |
| Flash interna                               | Limpiada a vacío (`DELKEYINT`) para evitar llaves fantasma     |

**Tamaño de llave:** `const KEY_SIZE = 4` (iButton de 4 bytes / 8 hex).

---

## 3. 🔁 FLUJO GENERAL (`main`)

1. **Captura de contexto de comando:** `gConnId = GetVar(CONNECTION_ID)`,
   `gCmdNum = GetVar(COMMAND_NUMBER)`. El script se invoca como respuesta a un comando
   FLESPI/plataforma.
2. **ACK inmediato:** `SendAnswer(gConnId, gCmdNum, "ACK: SYNC_START", …)` para evitar
   timeout en FLESPI antes de la operación de red.
3. **Login:** `GetIMEI(imei,16)` → trama `IMEI(15) + ';' + CRC16-X25(hex,4) + '\n'`.
4. **Conexión:** `SocketOpen("galileosky.ats.layrz.dev", 20505, 15000, 0, 0)`.
   Si `res != 1` → `Diagnostics("! Error: Socket inalcanzable")`.
5. **Bucle de sincronización** (`while loop_sync`): recibe respuestas, parsea, acumula en
   archivo, envía ACK por bloque, repite mientras `has_next != 0`.
6. **Cierre y carga:** `SocketClose()`; si `total_received > 0` → `SyncKeysToMicroSD(fileName)`.

### Diagrama de estados

```mermaid
flowchart TD
    A[Comando FLESPI] --> B[ACK inmediato]
    B --> C[Login: IMEI + ';' + CRC16-X25]
    C --> D{Socket abierto?}
    D -- no --> Z[Error: Socket inalcanzable]
    D -- si --> E[RECV respuesta]
    E --> F[Parsear bloque]
    F --> G[FileWrite /keys_received.txt]
    G --> H[ACK OK;CRC]
    H --> I{has_next?}
    I -- si --> E
    I -- no --> J[SocketClose]
    J --> K{total_received > 0?}
    K -- si --> L[SyncKeysToMicroSD]
    K -- no --> M[Aviso: sin llaves]
```

---

## 4. 🌐 PROTOCOLO DE RED

### 4.1 Login (hacia servidor)

```
<IMEI 15 bytes> ; <CRC16-X25 en 4 hex ASCII> <0x0A>
```

- CRC calculado sobre los 16 bytes previos al CRC (`IMEI + ';'`).
- Ejemplo de trama enviada: `123456789012345;3F2A\n`.

### 4.2 CRC16-X25 (`CalculeCRC16_X25`)

Implementación propia (no se usa el built-in, ver §8):

- Polinomio `0x1021`, init `0xFFFF`.
- Reflejo de entrada y salida vía `reverse_16bits`.
- XOR final `0xFFFF`.
- Se adjunta como **4 caracteres hex ASCII** con `AppendHexCRC` (ver bug corregido §8.1).

### 4.3 Respuesta paginada (desde servidor)

El buffer `resp{1024}` se recibe con `SocketRecv(resp, 1023, bRcvd, 10000)`.
Se localiza el **último `';'` (59)**. El bloque se tokeniza por `';'` hasta ahí:

```
N ; id1 ; id2 ; … ; idN ; has_next
```

- `token_count == 0` → `block_cards = AsciiToInt(token)` (cantidad de tarjetas del bloque).
- `1 ≤ token_count ≤ block_cards` → la tarjeta se escribe al archivo como `token + "\r\n" (13,10)`.
- `token_count > block_cards` → `has_next = AsciiToInt(token)`.

Condición de avance: `status > 0 && bRcvd > 5` y `last_semicolon != -1`.
Si no hay más datos o error → `loop_sync = 0`. `Delay(10)` entre iteraciones.

### 4.4 ACK por bloque (hacia servidor)

```
"OK;" <CRC16-X25("OK;") hex 4> <0x0A>
```

Se envía tras procesar cada bloque. `has_next == 0` termina el bucle.

---

## 5. 📄 ARCHIVO `/keys_received.txt`

- Escrito en **modo append** (`FileWrite(..., -1)`), una línea por llave:
  `<id>\r\n` (13,10).
- Cada bloque recibido lo limpia previamente con `FileDelete(fileName)` (L54, tras
  conexión exitosa) → reemplazo completo de la lista.
- Leído línea a línea en FASE 2 por `ReadLineFromSD` (maneja `\r\n` y `\n`).

---

## 6. 🔑 GESTIÓN DE LLAVES — `SyncKeysToMicroSD(file)`

Invocada con `fileName` (`/keys_received.txt`). Tres fases + auditoría:

### FASE 0 — Flash interna vacía (anti "llaves fantasma")

`ClearFlashKeys()`:

```
KEYCOUNT → n
for i = n downto 1: DELKEYINT i   (Delay 50)
```

### FASE 1 — Configurar y limpiar MicroSD

```
KEYSIZE 4
ClearMicroSDKeys():
   KeyCount → n
   for i = n downto 1: DelKey i   (Delay 50)
```

### FASE 2 — Cargar llaves nuevas

```
mientras file_pos < FileSize(file):
   read = ReadLineFromSD(file, current_key_file, file_pos)
   si read>0 y StrLen(current_key_file)>=2:
      AddKey <line>      (RunCommand, Delay 100)
   file_pos += read
```

### FASE 3 — Auditoría

```
KeyCount → total_real
Diagnostics("… Llaves activas (MicroSD): %d", total_real)
```

**Comandos nativos utilizados:** `KEYCOUNT`, `DELKEYINT`, `KEYSIZE`, `KeyCount`,
`DelKey`, `AddKey`.

---

## 7. 🛠️ UTILIDADES (funciones del script)

| Función | Propósito |
|---------|-----------|
| `StrLen(s{})` | Longitud de cadena terminada en 0 |
| `RunCommand(cmd{}, reply_buf{}, max_len)` | `ExecCommand` + `Delay(350)` + `GetBinaryDataFromCommand` |
| `ReadLineFromSD(file{}, buffer{}, start_pos)` | Lee una línea (hasta `\r`/`\n`), devuelve bytes leídos |
| `ExtractIDFromResponse(src{}, dest{})` | Extrae texto tras `':'` — **definida pero NO usada** (ver §8.3) |
| `ParseIntFromResponse(buffer{})` | Primer entero decimal de la respuesta |
| `AppendStrings(dest{}, s1{}, s2{})` | Concatena dos cadenas |
| `AppendInt(dest{}, s1{}, val)` | Concatena texto + entero decimal |
| `AsciiToInt(buffer{}, len)` | ASCII decimal → entero (por longitud) |
| `AppendHexCRC(buffer{}, start_pos, crc)` | Escribe 4 hex ASCII del CRC |
| `CalculeCRC16_X25(data{}, len)` | CRC16-X25 (poly 0x1021) |
| `reverse_16bits(x)` | Reflejo de 16 bits |

---

## 8. 🐛 HALLAZGOS / ISSUES

### 8.1 🔴 CRC hexadecimal nulo — **CORREGIDO**

`AppendHexCRC` declaraba `new hex_t[] = "0123456789ABCDEF"` (arreglo de **celdas**).
Por el formato big-endian del lenguaje, `hex_t{índice}` lee el byte **alto** de la celda
(`0x00`), no el carácter. Resultado: el CRC se escribía como 4 bytes nulos.
**Corregido** a `new hex_t{17} = "0123456789ABCDEF"` (arreglo de bytes empaquetados).

### 8.2 🟢 Buffers de comando/respuesta/llaves migrados a `[]` + `<string>`

Las APIs nativas del manual se documentan con `[]` (celdas). En una primera revisión se
consideró que el script funcionaba con `{}` (empaquetado) y que convertir rompería la
compilación. Tras validar el manual y reescribir las utilidades de cadena, se **migraron**
los buffers que fluyen por comandos/respuestas/llaves a `[]`, alineándose con los contratos
documentados y permitiendo usar la librería estándar `<string>`:

| Buffer | Declaración | API | Tipo |
|--------|-------------|-----|------|
| `global_res`, `cmd_size`, `cmd_del`, `f_add` | `[]` | ExecCommand / GetBinaryDataFromCommand | ✅ celda |
| `token`, `current_key_file`, `b`, `next_b` | `[]` | File* / str* | ✅ celda |
| `ackMsg`, `dummyData` | `[]` | SendAnswer | ✅ celda |
| `fileName` | `[]` | FileSize/FileRead/FileWrite (filename) | ✅ celda |
| `msg`, `ack`, `resp`, `imei` | `{}` | Socket* (streams de bytes crudos) | ✅ empaquetado |

Funciones reescritas con `<string>` (ver `docs/LIBRERIAS-CLIKE.md`):

- `AppendStrings` → `strcopy` + `strcat`
- `AppendInt` → `strcopy` + `valstr` + `strcat`
- `AsciiToInt` / `ParseIntFromResponse` → `strval`
- `ExtractIDFromResponse` → `strfind` + `strmid` (código muerto, mantenida por completitud)

Los buffers de **stream de bytes crudos** (`msg`, `ack`, `resp`, `imei`) se dejaron en `{}`
porque se construyen byte a byte para el protocolo de red; su layout en memoria es idéntico
al de un `[]` de inicialización cero (un byte por posición), por lo que `buf{i}` sigue siendo
correcto. Verificable en dispositivo como confirmación final.

**Diferencia conceptual `{}` vs `[]`** (ver `docs/PLATAFORMA.md` §2 para el detalle y el
ejemplo `oBuf[1]=0x5028100` → bytes `05 02 81 00`):
- `new buf{256}` → arreglo de **bytes empaquetados**; se indexa `buf{i}` (byte i); 256 bytes = 64 celdas.
- `new arr[8]` → arreglo de **celdas de 32 bits**; se indexa `arr[i]` (celda i); 8 celdas = 32 bytes.
- El lenguaje es **big-endian dentro de cada celda** (el byte más significativo va primero),
  por lo que mezclar `{}`/`[]` sobre el mismo arreglo corrompe datos. Por eso se eligió `[]`
  para los buffers de comando/respuesta/llaves (lo que esperan las APIs nativas y `<string>`).

### 8.3 🟡 Código muerto

`ExtractIDFromResponse` (L220) está implementada pero **nunca se invoca**.

### 8.4 🟡 Comando duplicado de conteo

`ClearFlashKeys` usa `KEYCOUNT` (flash) y `ClearMicroSDKeys` usa `KeyCount` (SD) —
consistente con §2, pero sensible a mayúsculas según firmware. Confirmar en dispositivo.

### 8.5 🟢 `forward` de funciones — mantenidos por convención

El script declara 17 funciones con `forward` al inicio (L1-17) y las define después.
El manual (L101) indica que *"el orden de declaración de funciones no es importante"*,
por lo que los `forward` son **redundantes pero inofensivos** en este lenguaje. Se
mantienen en el código por convención de estilo Pawn del repositorio; no se eliminan.

---

## 9. ✅ PENDIENTES DE VALIDACIÓN EN DISPOSITIVO

1. Login real contra `galileosky.ats.layrz.dev:20505` y recepción de bloques paginados.
2. Que `AddKey`/`DelKey`/`KeyCount`/`KEYSIZE` existan y respondan en el firmware objetivo.
3. Que la limpieza de flash (`DELKEYINT`) y SD (`DelKey`) evite llaves fantasma tras reboot.
4. Confirmación en hardware de que los buffers `{}` son aceptados por las APIs de E/S
   (ver §8.2: se consideran correctos por compilar y correr en el dispositivo).
5. Confirmar que el formato de las llaves que envía ATS coincide con lo que `AddKey` espera
   (ASCII hex de 8 chars para `KEY_SIZE=4`).

---

## 10. 📎 REFERENCIAS

- Código: `keysync/test_keysync.gcl`
- Lenguaje/dispositivo: `docs/PLATAFORMA.md`, `docs/clike-scripting.txt`
- Convenciones de repo: `AGENTS.md`
