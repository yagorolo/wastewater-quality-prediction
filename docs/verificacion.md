# Trazabilidad y verificación de la edición validada

## Criterio de conservación de la primera edición modular

No se han modificado las instrucciones ejecutables, fórmulas, métricas, semillas, hiperparámetros, conjuntos de entrenamiento o validación, ni el orden de las instrucciones. Se han mantenido todos los bloques, incluidos los repetidos y los exploratorios. No se han añadido análisis al código R. Las comprobaciones independientes se realizaron fuera del repositorio.

## Correspondencia con los originales

| Archivo original | Líneas originales (inclusive) | Módulo |
|---|---:|---|
| `Codigo EBAR(1).R` | 1–726 | `01_analisis_ebar.R` |
| `limpiar mareas y meteo.R` | 1–33 | `02_limpieza_mareas_meteo.R` |
| `Cruzar ebar con mareas y meteo.R` | 1–552 | `03_integracion_analisis_hidraulico.R` |
| `Limpieza_Mareas_EBAR_meteo_2025.R` | 1–119 | `04_preparacion_datos_2025.R` |
| `Código_TFG(1).R` | 1–755 | `05a_analisis_sonda_iteracion_inicial.R` |
| `Código_TFG(1).R` | 756–1593 | `05b_analisis_sonda_intrusion_marina.R` |
| `Código_TFG(1).R` | 1594–2068 | `06_modelos_conductividad.R` |
| `Código_TFG(1).R` | 2069–2567 | `07_modelos_ph_externo.R` |
| `Código_TFG(1).R` | 2568–2993 | `08_modelos_ph_fisicoquimico.R` |
| `Código_TFG(1).R` | 2994–3041 | `09_validacion_temporal_exploratoria.R` |
| `Código_TFG(1).R` | 3042–3182 | `10_comparacion_modelos_ph.R` |
| `Código_TFG(1).R` | 3183–3285 | `11_modelos_reducidos_exploratorios.R` |

## Comprobación estática de la primera edición modular

La concatenación binaria de los ocho fragmentos 05a–11 es idéntica al quinto script de la revisión conservadora anterior. Se compararon las líneas no comentadas de cada archivo original con su equivalente en esta edición, incluidos espacios, saltos de línea y comentarios en línea. Todas coinciden. Los cambios de contenido se limitan a comentarios completos.

| Archivo original | Líneas | Comentarios editados | SHA-256 de las líneas no comentadas |
|---|---:|---:|---|
| `Codigo EBAR(1).R` | 726 | 4 | `f98b3bb0879126eb851b5d11938976eae12a78e54f6922f8ad6a2d163e1aafeb` |
| `limpiar mareas y meteo.R` | 33 | 0 | `fb2ba17c54e9c360869c5e3fd3014fd052b4c74f0ba9da1e288f5924cd2e4f38` |
| `Cruzar ebar con mareas y meteo.R` | 552 | 4 | `a55ee87d96ba69f433ce4809a4ebbc20f081681bf5441e20ebe687d59ed5ae2a` |
| `Limpieza_Mareas_EBAR_meteo_2025.R` | 119 | 0 | `8a0dbad7a4396979e3f99431bb6f88a5d22993f02eeec19863372e3a76feb4d5` |
| `Código_TFG(1).R` | 3285 | 20 | `3f97b5cfc7ef5c381d5312e8708f58ffc837dc0ad70f5d9ac48d76a6031523c0` |

## Inventario local de datos (no incluidos)

| Nombre recibido | Nombre esperado por el código | Registros | Uso |
|---|---|---:|---|
| `EBAR_El_Muelle(1).csv` | `EBAR_El_Muelle.csv` | 141860 | Entrada |
| `mareas_luanco(1).csv` | `mareas_luanco.csv` | 105696 | Entrada |
| `meteo(1).csv` | `meteo.csv` | 105696 | Entrada |
| `EBAR_2025.csv` | `EBAR_2025.csv` | 20438 | Entrada |
| `mareas_2025.csv` | `mareas_2025.csv` | 16128 | Entrada |
| `meteo_2025.csv` | `meteo_2025.csv` | 16416 | Entrada |
| `sonda(1).csv` | `sonda.csv` | 15841 | Entrada |
| `dataset_modelo_25.csv` | — | 5669 | Referencia intermedia |
| `outliers_sonda_resumen.csv` | — | 9 | Referencia auxiliar |

## Comprobación independiente de la integración

Se reprodujeron en Python las operaciones de agregación a 10 minutos, filtrado de mantenimiento, LOCF del nivel, sustitución de valores ausentes meteorológicos, cruce de fuentes y eliminación de filas incompletas del código de 2025. El resultado contiene 5669 registros y 29 variables además de la marca temporal. El CSV intermedio contiene las mismas 5669 marcas temporales y 28 variables además de la marca temporal. Las 28 variables comunes coinciden en todos los registros (tolerancia absoluta y relativa de 1e-10 para valores numéricos; igualdad de texto para `tipo`). La variable adicional es `concentracion_rdo_mean`. El CSV intermedio no sustituye al proceso original de integración.

## Comprobación independiente de las regresiones lineales

Se utilizaron las fórmulas originales de cada regresión, los retardos de 14 y 9 filas respectivamente, la división cronológica 80/20 con corte por truncamiento, y las métricas originales (R² = correlación al cuadrado). Los mínimos cuadrados se calcularon de forma independiente mediante NumPy, no mediante R. Los resultados coinciden a tres decimales con la memoria.

| Modelo | Entrenamiento | Validación | Métrica | Memoria | Comprobación |
|---|---:|---:|---|---:|---:|
| Conductividad | 4524 | 1131 | R² | 0,163 | 0,162798387 |
| | | | RMSE | 5,586 | 5,586279739 |
| | | | MAE | 4,596 | 4,596313179 |
| pH externo | 4528 | 1132 | R² | 0,092 | 0,092032972 |
| | | | RMSE | 0,197 | 0,196558067 |
| | | | MAE | 0,148 | 0,148008667 |
| pH fisicoquímico | 4528 | 1132 | R² | 0,151 | 0,151016498 |
| | | | RMSE | 0,188 | 0,188331342 |
| | | | MAE | 0,149 | 0,149000155 |

## Pendientes de la primera edición modular (registro histórico)

- Ejecutar en R con las versiones originales de los paquetes y contrastar las tablas completas de los tres modelos no lineales para cada escenario.
- Contrastar análisis hidráulicos, resultados secundarios, figuras y anexos; no se ha certificado su reproducción numérica.
- Recuperar `sessionInfo()` del entorno original y, si existe, el espacio de trabajo que contiene los objetos del último ensayo exploratorio.
- Confirmar autorización de difusión del código y resultados antes de publicar. No se incluyen los CSV, la memoria ni gráficos extraídos de ella.

No se ha instalado R ni ejecutado los scripts R en esta revisión. La equivalencia de las instrucciones no certifica por sí sola la reproducción numérica integral.


## Actualización: ejecución local del 12/12/2026

La persona autora del TFG ejecutó los scripts en RStudio (R 4.5.2, Windows 11) y compartió las salidas de consola. La revisión de esta edición candidata se ha realizado sobre dichas salidas y mediante comparación estática de archivos; no se ha ejecutado R en el entorno de preparación del repositorio.

### Cambios posteriores a la primera edición modular

- `03_integracion_analisis_hidraulico.R`: el operador `+` aislado se une a la expresión anterior `scale_fill_gradient(...) +`. Es la corrección sintáctica que el autor ejecutó con éxito. No se cambian datos, cálculos ni capas del gráfico.
- `05a` y `05b`: se comentan las ocho llamadas a `install.packages()` de cada módulo (16 en total). En la ejecución de validación ya se habían omitido esas mismas instrucciones. Se conservan las llamadas originales como texto y se mantienen las instrucciones `library()` en su posición original.
- Se actualiza la documentación. No se eliminan bloques repetidos, gráficos, resultados secundarios ni el ensayo incompleto 11. Todos los demás scripts son idénticos a los de la primera edición modular. La comprobación estática confirma que las únicas diferencias de los scripts respecto a dicha edición son las descritas arriba.

### Métricas de los modelos (salidas locales, no nuevas estimaciones)

| Escenario | Modelo | R² | RMSE | MAE |
|---|---|---:|---:|---:|
| Conductividad | Regresión lineal | 0.1627984 | 5.5862797 | 4.5963132 |
| Conductividad | Random Forest | 0.9450741 | 0.7686424 | 0.6252514 |
| Conductividad | MARS | 0.9368371 | 0.6639838 | 0.4369398 |
| Conductividad | XGBoost | 0.9026867 | 0.7717174 | 0.4252341 |
| pH externo | Regresión lineal | 0.09203297 | 0.1965581 | 0.1480087 |
| pH externo | Random Forest | 0.08114033 | 0.1972133 | 0.1471794 |
| pH externo | MARS | 0.09238988 | 0.1960451 | 0.1460948 |
| pH externo | XGBoost | 0.07784070 | 0.1976761 | 0.1467389 |
| pH fisicoquímico | Regresión lineal | 0.1510165 | 0.1883313 | 0.1490002 |
| pH fisicoquímico | Random Forest | 0.3817092 | 0.1648966 | 0.1208304 |
| pH fisicoquímico | MARS | 0.3559573 | 0.1679632 | 0.1237791 |
| pH fisicoquímico | XGBoost | 0.3298664 | 0.1720549 | 0.1286882 |

Coincidencia: 36/36 métricas al redondear a tres decimales. Se conserva R² como correlación al cuadrado, según la función original `metricas()`.

### Análisis hidráulico y resultados secundarios

| Comprobación | Salida local |
|---|---|
| Registros integrados 2024 | 52.040 |
| Episodios de bombeo (filas de `bombeos`) | 26.585 |
| Filas de `desbordes` / identificadores únicos | 168 / 167 |
| Bombas activas al inicio (0, 1, 2) | 7, 19, 141 |
| Odds ratio | 18,83272 |
| Correlaciones meteorológicas (tablas 5.8 y 5.9) | 12/12 a tres decimales |
| Porcentaje medio de agua marina | 8,97 % |
| Indicador ponderado por bombeo | 10,4 % |
| Sensibilidad a 48, 50 y 53 mS/cm | 10,9 %, 10,4 %, 9,84 % |
| Residuos RF conductividad, grupo normal (n, MAE, RMSE, sesgo) | 1082; 0,601; 0,711; −0,592 |
| Residuos RF conductividad, grupo intrusión | 49; 1,16; 1,57; 0,157 |

El identificador 118 aparece dos veces en `desbordes`, compatible con el empate de combinación predominante. No se ha deduplicado. Los 167 identificadores únicos y la distribución de bombas al inicio concuerdan con la tabla 5.4. No se debe interpretar el número de filas como número de episodios únicos.

### Ensayos complementarios

El módulo 09 ejecutó cuatro ventanas de validación temporal y el ajuste final de Random Forest con `mtry=2`. La salida local fue RMSE 0,157545; R² 0,4585144; MAE 0,1156942; desviaciones estándar respectivas 0,01179989, 0,1339192 y 0,01368623. Estas métricas no son las de la partición cronológica 80/20.

El módulo 10 reprodujo las métricas de los seis modelos no lineales de pH y los incrementos relativos de R² (aproximadamente 370 %, 285 % y 324 % para RF, MARS y XGBoost). El módulo 11 no se ejecutó: `exists()` devolvió `FALSE` para los dos objetos ausentes.

### Avisos y discrepancias pendientes

- Se recibieron ocho avisos de compilación con R 4.5.3 y cinco de correlación con desviación estándar cero durante la ejecución de los módulos 04–08. Se confirmó que `b3` es la única variable numérica constante en `dataset_modelo_25`. No se modifica la matriz de correlación.
- Tablas 5.11 y 5.12: la memoria contiene 7.651 y 7.656 registros en el régimen de marea retardada inferior a 4 m; la ejecución actual devuelve 5.399 y 5.404, respectivamente. Diferencia de 2.252 registros en ambos casos. En el régimen alto se mantienen 256 registros. Conductividad media 3,20 (memoria) frente a 3,22 (ejecución); probabilidad de intrusión 7,95 % frente a 8,04 %; pH medio 8,08 frente a 8,12 y mínimo 6,24 frente a 6,98. La comprobación local confirmó `nrow(sonda_10) = 7921`, `nrow(dataset_modelo_25) = 5669` y `nrow(filas_perdidas) = 2252`. La diferencia de tamaño coincide exactamente con los 2.252 registros excluidos; es compatible con la hipótesis de diferentes etapas de depuración, pero no demuestra la procedencia exacta de las tablas históricas. La tabla 5.10 tampoco se ha contrastado íntegramente. No se alteran las cifras de la memoria ni los cálculos para forzar la coincidencia.
- Se conserva la referencia original `freq_desb` en `replace_na()` del módulo 01; no se modifica sin evaluar sus consecuencias sobre resultados históricos.
- Falta revisar la reproducción visual de todas las figuras y las tablas secundarias. La ejecución con `source()` no acredita que se hayan renderizado todos los gráficos.
- La prueba final de la edición candidata se completó sin errores según la salida de consola facilitada por el autor. No se ha verificado la identidad de todos los objetos con el espacio de trabajo de julio de 2026.
- Antes de publicar, comprobar permisos de difusión. No se incluyen datos, memoria, credenciales ni objetos de R.


## Cierre de la prueba de ejecución local (12/12/2026)

El autor ejecutó la secuencia documentada de la edición candidata: 04, 05a, 05b, 06, 07, 08, 01, 02, 03, 09 y 10. La consola llegó a `EJECUCIÓN COMPLETADA` sin errores. La salida compartida reproduce los valores de las 36 métricas principales, los resultados de `rf_caret_ph_q$results`, `comparacion_global_ph` y `mejora_ph` a todos los decimales mostrados en la comprobación previa. No se certifica igualdad binaria de objetos ni se afirma haber ejecutado R en el entorno de preparación del repositorio. Los indicadores hidráulicos y de intrusión se contrastaron en las pruebas anteriores; no se volvieron a imprimir todos ellos en esta última prueba.

La última ejecución notificó 13 avisos en los módulos 04–08 y un aviso de compilación de `caret` en el módulo 09. Los 13 avisos de la comprobación previa se habían identificado como ocho de compilación y cinco de correlación con desviación estándar cero; no se dispone del detalle de los 13 avisos de esta última ejecución. No se han ocultado advertencias.

La edición validada conserva exactamente los mismos archivos R que la edición candidata ejecutada; solo se actualizan `README.md` y `docs/verificacion.md`. Se mantienen los bloques repetidos, el módulo 11 incompleto y todas las limitaciones ya documentadas. La validación visual de todas las figuras y el contraste exhaustivo de tablas secundarias quedan fuera de la certificación de esta edición. No se incluyen datos originales ni se ha publicado el repositorio.


## Edición de portfolio

Se reorganiza únicamente la presentación del README; la versión técnica anterior se conserva en `docs/guia-tecnica.md`, ajustando sus enlaces relativos. Se incorporan cinco imágenes originales extraídas de la memoria (véase `docs/figuras.md`). Los 12 scripts R son idénticos byte por byte a los de la edición validada. No se generan nuevos resultados, ni se incluyen los CSV ni la memoria completa. Las figuras seleccionadas se han inspeccionado visualmente como imágenes de la memoria, no como gráficos reproducidos mediante R. La difusión pública sigue pendiente de autorización.
