# Primos

Scripts educativos de Python sobre números, con una muestra de salida.

## Contenido

| Archivo | Qué hace |
| --- | --- |
| `descomposicion_de_numeros.py` | Pide un número y muestra **todas sus particiones** (formas de sumar enteros positivos que dan ese número), no la factorización en primos pese al nombre. |
| `primos_csv.py` | Busca números primos y guarda en `primo_suma.csv` (TSV) los que cumplen que la **suma de sus cifras es 73**, junto a esa suma. |
| `primo_suma.csv` | Ejemplo de salida (cabecera `Suma` / `Número Primo`). |

## Uso

```bash
python3 descomposicion_de_numeros.py
python3 primos_csv.py
```

## Detalles de `descomposicion_de_numeros.py`

- Entrada interactiva: `Introduce un número:`.
- Imprime todas las particiones en orden decreciente (para 4: `[4]`, `[3, 1]`, `[2, 2]`, `[2, 1, 1]`, `[1, 1, 1, 1]`).
- El número de particiones crece muy rápido: con valores altos la salida es enorme.

## Detalles de `primos_csv.py`

- Recorre los enteros desde 2 hasta `ultimo_numero` y comprueba la primalidad dividiendo por todos los enteros hasta la raíz cuadrada (lento para números grandes).
- Escribe o crea `primo_suma.csv` en el **directorio actual**, con columnas separadas por tabulador (`Suma`, `Número Primo`).
- `ultimo_numero` está fijado a un valor enorme (`10` elevado a 82): en la práctica el bucle no termina; detenlo con `Ctrl+C`. Para rangos concretos, ajusta `ultimo_numero` en el script.
- La variable `primer_numero` se declara pero no se usa: el bucle es `range(2, ultimo_numero + 1)`.
