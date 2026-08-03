# AGENTS.md — EASYLOGIC-CODE

Instrucciones para agentes de IA trabajando en este repositorio.

## ⚠️ No es C estándar

Todos los archivos `*.gcl` (Galileosky C-Like) son **scripts GSS/Pawn** del motor de scripting **EasyLogic**
que corren en controladores **Galileosky** (SmartTank). No compiles con `gcc`/`clang`,
no uses `<stdio.h>`/`printf`/`malloc`. La salida es con `Diagnostics(...)` /
`DiagnosticsHex(...)`. El despliegue es **manual con el IDE del fabricante** y produce
binarios `.gss` (no presentes en el repo; no hay Makefile ni CI).

Detalle de la plataforma, lenguaje y pitfalls en [`docs/PLATAFORMA.md`](docs/PLATAFORMA.md).

## Estructura del repositorio

Cada `*.gcl` es un **programa independiente** (no hay linker). La mayoría son autocontenidos;
solo 3 archivos usan `#include <string>` (ver §Convenciones). Los scripts se comunican
vía facilidades del dispositivo, no por llamadas a función:

- `honeywell_modbus/` — Polling Modbus RTU a sondas Honeywell CIU → Tags `0xB0–0xEF`.
- `lepam/` — Protocolo de surtidor LEPAM (autorizar/iniciar/detener, RFID, totalizador).
  Espec: [`lepam/lepam_specification.txt`](lepam/lepam_specification.txt).
- `smartank/` — Algoritmos de tanque + generación de ticket (descriptor universal).
- `xmt/` — Lectores de sondas XMT por RS485 (comandos W/X/Y, niveles, carga).
- `sondas/` — Sondas genéricas/dinámicas (STKv40, multi-probe de 8 tanques, IA).
- `keysync/` — Sincronización de llaves iButton (`test_keysync.gcl`); ver PRD en
  [`docs/PRD-KEYS-SYNC.md`](docs/PRD-KEYS-SYNC.md).
- `common/` — Utilidades compartidas (`canbus.gcl`, `command.gcl`, `unistruc.gcl`, `pitido.gcl`,
  `2026_tickets.gcl`, `savetciket.gcl`) y referencias offline del descriptor:
  [`common/descriptor.py`](common/descriptor.py), [`common/descriptor.sql`](common/descriptor.sql).
- `tests/` — Scripts de diagnóstico genéricos (sin framework de tests).
- `docs/` — Documentación del producto (`PRD-KEYS-SYNC.md`).
- `dart-line/`, `dfm_j1939/` — Protocolos DART-LINE (RS232) y DFM J1939 (CAN), ya organizados.
- `clike-vscode/` — Extensión VSCode para resaltar `.gcl`. Solo convención de resaltado;
  el despliegue es copy-paste manual en el IDE del fabricante, la extensión no afecta al dispositivo.

## Mecanismos compartidos (el "bus" entre scripts)

No hay biblioteca común; los scripts se comunican por:

- **Variables globales**: `SetVar(name, val)` / `GetVar(name)`. Los nombres
  (`VEHICLE_ID`, `FLOW_METER_INI`, `DISPENSER_ID`, `STS_NOOZLE`, `Sxxxx_LEVEL`,
  `Num_Sondas`, `GTICKET`, …) son la interfaz *de facto* entre scripts y deben
  declararse en la tabla de variables del controlador o el script falla en runtime.
- **Device Tags**: `TagWriteArray(0x6A, …)` publica el **descriptor universal** al
  servidor; Honeywell usa `0xB0–0xEF`.
- **Archivos**: `FileWrite`/`FileRead` para contadores de ticket (`contador*.txt`).
- **Serial/CAN/Red**: `PortInit`/`PortWrite`, `CANInit`/`CANSend`, `SocketOpen`/`SocketSend`.

## Convenciones que un agente debe respetar

- **`{}` vs `[]`**: `new buf{256}` = arreglo de bytes empaquetados (índice `buf{i}`);
  `new arr[8]` = arreglo de celdas de 32 bits (índice `arr[i]`). Mezclarlos corrompe datos.
- **Endianness**: los valores multi-byte a tags/Modbus usan `ConvertLE(...)`.
- **Reusa, no reimplementes**: `Bcd2Int` (`lepam/lepam_test_bcd.gcl`),
  `ConvertLE`/`MakeDescriptor`/`ConvertToUniversalDescriptor` (`smartank/`),
  utilidades de string `LenStr`/`SubStr`/`Parser`/`atoi`/`atof` (`xmt/`, `common/command.gcl`).
- **Persistencia**: llama `SavePoint()` tras mutar estado importante (contadores/tickets).
- **Punto de entrada**: `main()` o `tmain()` (inconsistente) — coincide con el archivo que editas.
- **CRC**: `CRC16(buf, len)` es *built-in* (Modbus/DART-LINE); no lo redefinas.
- **Declara todas las `new` al inicio de la función**: `new` dentro de un `for` causa
  stack overflow → crash `exec=4, ret=0`.
- **Orden de definición**: define las funciones ANTES de `main()` o darán "función no encontrada".
- **`%02X` no funciona en `Diagnostics`**: el formateador no soporta hex; usa tabla `hex_chars` manual.
- **Tiempo**: usa `UNIX_TIME`, no `UTC_TIME` (no existe).
- **`#include`**: la mayoría de scripts son autocontenidos; solo 3 archivos usan
  `#include <string>` (`keysync/test_keysync.gcl`, `keysync/test_onlykeys.gcl`,
  `xmt/xmt_reader_test.gcl`). Para scripts nuevos, evita `#include` — la compatibilidad
  con firmware <44.3 lo requiere y el despliegue es copy-paste de un único archivo.
  Referencia: [`docs/LIBRERIAS-CLIKE.md`](docs/LIBRERIAS-CLIKE.md).

## Tests

No hay framework, `assert` ni mocks. Los `test_*.gcl`/`Test*.gcl` son programas `main()` que
ejercitan código con datos fijos y muestran resultados vía `Diagnostics`. Se ejecutan
cargando el script en el dispositivo y leyendo el log de consola.

## Uso del grafo de conocimiento (codebase-memory-mcp)

Este repositorio está indexado en el grafo de conocimiento para permitir consultas estructurales.
En lugar de usar `grep`/`glob` para buscar definiciones, utilice las herramientas MCP:

- `search_graph` – buscar funciones, clases, variables por nombre o consulta de lenguaje natural.
- `trace_path` – rastrear quién llama a una función o qué llama una función.
- `get_code_snippet` – leer el código fuente de una función dada su qualified name.
- `get_architecture` – obtener una vista de alto nivel del proyecto.

Para usarlas, invoque la herramienta `codebase-memory-mcp_*` desde el agente. Por ejemplo:
- Buscar una función: `codebase-memory-mcp_search_graph(query="MakeDescriptor")`
- Ver quién llama a una función: `codebase-memory-mcp_trace_path(function_name="MakeDescriptor", direction="inbound")`
- Leer el código: `codebase-memory-mcp_get_code_snippet(qualified_name="pkg/smartank.MakeDescriptor")`

Esto es especialmente útil para entender los mecanismos compartidos (variables globales, tags, archivos) sin leer todos los archivos.

## Referencias para validar el descriptor

El encoding del descriptor universal (`MakeDescriptor`) está documentado offline en
[`common/descriptor.py`](common/descriptor.py) y [`common/descriptor.sql`](common/descriptor.sql)
— úsalos para verificar bytes; no forman parte del firmware desplegado.

## Documentación de referencia

- [`docs/PLATAFORMA.md`](docs/PLATAFORMA.md) — plataforma, lenguaje y pitfalls.
- [`docs/LIBRERIAS-CLIKE.md`](docs/LIBRERIAS-CLIKE.md) — funciones de librerías estándar (`#include`).
- [`docs/PRD-KEYS-SYNC.md`](docs/PRD-KEYS-SYNC.md) — PRD y pitfalls reales (iButton key sync).
- [`docs/clike-scripting.txt`](docs/clike-scripting.txt) — manual completo del lenguaje.
