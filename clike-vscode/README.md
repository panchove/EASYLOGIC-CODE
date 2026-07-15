# Extensión VSCode — CLike Script (EasyLogic / Galileosky)

Resalta scripts C-like de EasyLogic (Galileosky SmartTank). Asociada a la extensión `.gcl`
("Galileosky C-Like"). El despliegue en el IDE del fabricante es manual (copy-paste), por lo
que la extensión del archivo es solo una convención y no afecta la carga en el dispositivo.

## Instalación (desarrollo)

1. Abrir esta carpeta en VSCode.
2. `F5` → "Extension Development Host" lanza una ventana con la extensión activa.
3. Abrir cualquier archivo `.gcl`.

## Empaquetado (VSIX)

```bash
npm install -g @vscode/vsce
vsce package
code --install-extension clike-script-0.1.0.vsce
```

## Qué reconoce

- Comentarios `//` y `/* */`.
- Cadenas con especificadores de formato `%d %s %X` (usados en `Diagnostics`).
- Palabras clave de control: `if else for while do break continue return switch case default`.
- Almacenamiento/tipos: `new const forward public static native global`, entradas `main tmain`.
- Funciones nativas del runtime (Socket*, File*, GetVar/SetVar, Tag*, Port*, CAN*, ExecCommand,
  SendAnswer, GetIMEI, Delay, CRC16, ConvertLE, swapBuf, utilidades de string, etc.).
- Distinción visual de `{}` (bytes empaquetados) vs `[]` (celdas).
- Números decimales y hex (`0x...`).

## Nota

`{}` y `[]` se resaltan para reforzar la convención de `AGENTS.md`: mezclarlos corrompe datos
por el formato big-endian del lenguaje.
