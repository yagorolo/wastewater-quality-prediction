# Desarrollo de modelos predictivos basados en inteligencia artificial para la estimación de la calidad del agua residual

Trabajo Fin de Grado en Ingeniería de Organización Industrial · Universidad de Oviedo · Julio de 2026

## Descripción

Estudio aplicado a una estación de bombeo de aguas residuales costera. Se integran datos operativos (SCADA), meteorológicos, mareales y de una sonda multiparamétrica para analizar el funcionamiento hidráulico de la instalación, estudiar la intrusión marina y evaluar la estimación de conductividad eléctrica y pH mediante aprendizaje supervisado.

El proyecto incluye preparación de datos, análisis exploratorio, análisis de retardos, estimación de la presencia de agua marina asociada al bombeo y comparación de regresión lineal, Random Forest, MARS y XGBoost. Los resultados publicados corresponden al TFG original. La ejecución local del 12 de diciembre de 2026 reprodujo las 36 métricas principales a tres decimales. No se trata de un modelo desplegado en producción.

## Organización del código

| Script | Contenido |
|---|---|
| `scripts/01_analisis_ebar.R` | Preparación de datos SCADA y análisis de bombeos y desbordes. |
| `scripts/02_limpieza_mareas_meteo.R` | Limpieza de registros mareales y meteorológicos. |
| `scripts/03_integracion_analisis_hidraulico.R` | Integración temporal y análisis de las relaciones hidráulicas y ambientales. |
| `scripts/04_preparacion_datos_2025.R` | Preparación de las fuentes de 2025 para su integración con la sonda. |
| `scripts/05a_analisis_sonda_iteracion_inicial.R` | Primera iteración del análisis de sonda, integración, retardos e intrusión marina, conservada por trazabilidad. |
| `scripts/05b_analisis_sonda_intrusion_marina.R` | Segunda iteración del análisis fisicoquímico, integración e intrusión marina; incluye análisis de registros excluidos. |
| `scripts/06_modelos_conductividad.R` | Ingeniería de variables, funciones de evaluación, modelos de conductividad, residuos y comparación. |
| `scripts/07_modelos_ph_externo.R` | Análisis de retardos del pH y modelos con variables externas. |
| `scripts/08_modelos_ph_fisicoquimico.R` | Modelos de pH con variables externas y fisicoquímicas. |
| `scripts/09_validacion_temporal_exploratoria.R` | Ensayo de validación temporal con caret, presente en el código original. |
| `scripts/10_comparacion_modelos_ph.R` | Comparación de los modelos de pH y mejora relativa. |
| `scripts/11_modelos_reducidos_exploratorios.R` | Ensayos originales de selección de variables y modelo reducido; requiere objetos no localizados. |

## Resultados originales

Valores de validación transcritos de la memoria de julio de 2026. Se conserva la denominación R² de las tablas originales; la función `metricas()` del código calcula `cor(real, pred)^2`. Las cifras publicadas se conservan; la ejecución local de los modelos reprodujo las 36 métricas a la precisión de las tablas.

### Conductividad eléctrica (tabla 5.13, p. 67)

| Modelo | R² | RMSE | MAE |
|---|---:|---:|---:|
| Regresión lineal | 0,163 | 5,586 | 4,596 |
| Random Forest | 0,945 | 0,769 | 0,625 |
| MARS | 0,937 | 0,664 | 0,437 |
| XGBoost | 0,903 | 0,772 | 0,425 |

### pH con variables externas (tabla 5.16, p. 73)

| Modelo | R² | RMSE | MAE |
|---|---:|---:|---:|
| Regresión lineal | 0,092 | 0,197 | 0,148 |
| Random Forest | 0,081 | 0,197 | 0,147 |
| MARS | 0,092 | 0,196 | 0,146 |
| XGBoost | 0,078 | 0,198 | 0,147 |

### pH con variables fisicoquímicas (tabla 5.18, p. 80)

| Modelo | R² | RMSE | MAE |
|---|---:|---:|---:|
| Regresión lineal | 0,151 | 0,188 | 0,149 |
| Random Forest | 0,382 | 0,165 | 0,121 |
| MARS | 0,356 | 0,168 | 0,124 |
| XGBoost | 0,330 | 0,172 | 0,129 |

Las tablas anteriores resumen la evaluación de los modelos; no sustituyen los resultados hidráulicos, exploratorios, gráficos, análisis de residuos ni anexos del trabajo original.

## Entorno y datos

El código se desarrolló en R/RStudio. Entre las dependencias explícitas figuran `tidyverse`, `lubridate`, `zoo`, `forecast`, `tsoutliers`, `janitor`, `corrplot`, `GGally`, `patchwork`, `randomForest`, `earth`, `plotmo`, `xgboost` y `caret`. Las versiones instaladas en el entorno de la comprobación local se recogen en [entorno de ejecución](entorno.md). No se conocen todas las versiones utilizadas en julio de 2026 ni se proporciona un archivo de bloqueo de dependencias transitivas.

Los scripts leen los siguientes archivos CSV mediante rutas relativas al directorio de trabajo de R:

- `EBAR_El_Muelle.csv`
- `mareas_luanco.csv`
- `meteo.csv`
- `EBAR_2025.csv`
- `mareas_2025.csv`
- `meteo_2025.csv`
- `sonda.csv`

No se incluyen los datos originales. Para reproducir los resultados se necesitan esos archivos, las versiones de las dependencias y las condiciones de ejecución originales. No se han generado datos sintéticos. El CSV intermedio `dataset_modelo_25.csv` no es una entrada de los scripts y carece de la concentración media de oxígeno disuelto, que el código sí calcula. No debe sustituir la integración original. El resumen de outliers tampoco es una entrada de los scripts.

### Ejecución local

1. Abrir RStudio con R 4.5.2 y seleccionar la carpeta del repositorio como directorio de trabajo. Colocar los siete CSV autorizados en esa carpeta (no subirlos a GitHub).
2. Comprobar las dependencias con las instrucciones de [entorno de ejecución](entorno.md). Instalar manualmente solo las que falten. Las llamadas originales a `install.packages()` se conservan como comentarios para evitar actualizaciones durante el análisis.
3. Ejecutar los bloques siguientes en la misma sesión, sin restaurar un espacio de trabajo antiguo si se desea comprobar la ejecución desde cero. El orden reproduce la secuencia de comprobación local (2025, 2024, ensayos complementarios). La secuencia completa se ejecutó correctamente en RStudio el 12/12/2026, en el entorno documentado. Se reprodujeron las 36 métricas principales y los resultados de los ensayos complementarios a todos los decimales mostrados en la consola respecto a la comprobación anterior.

```r
library(tidyverse)
library(lubridate)
library(zoo)
library(janitor)

# Preparación, análisis fisicoquímico y modelos de 2025
archivos <- list.files("scripts", pattern = "^0[4-8].*\\.R$", full.names = TRUE)
for (archivo in archivos) {
  message("Ejecutando: ", archivo)
  source(archivo, encoding = "UTF-8")
}
print(comparacion_cond)
print(comparacion_ph_ext)
print(comparacion_ph_q)

# Análisis hidráulico de 2024
source("scripts/01_analisis_ebar.R", encoding = "UTF-8")
source("scripts/02_limpieza_mareas_meteo.R", encoding = "UTF-8")
source("scripts/03_integracion_analisis_hidraulico.R", encoding = "UTF-8")

# Ensayos complementarios originales
source("scripts/09_validacion_temporal_exploratoria.R", encoding = "UTF-8")
source("scripts/10_comparacion_modelos_ph.R", encoding = "UTF-8")
print(rf_caret_ph_q$results)
print(comparacion_global_ph)
print(mejora_ph)
```

El script 11 se conserva como ensayo incompleto y no forma parte de esta secuencia: faltan las definiciones originales de `modelo_ph_quimico` y `ph_quimico`. No se han supuesto sus equivalentes. Los scripts 05a y 05b se mantienen en el orden original, incluidos sus bloques repetidos, para conservar la trazabilidad.

`source()` no imprime automáticamente todos los gráficos y tablas. Para revisar las figuras, ejecutar las expresiones originales de forma interactiva en RStudio. La reproducción visual de todas las figuras de la memoria no se ha certificado.

## Reproducibilidad y alcance

- 12 modelos de estimación (tres escenarios y cuatro algoritmos): 36 de 36 métricas principales coincidentes a tres decimales con las tablas 5.13, 5.16 y 5.18.
- Análisis hidráulico de 2024 ejecutado sin errores tras corregir la posición de un operador `+` en un gráfico. Se comprobaron los recuentos, las correlaciones meteorológicas y los episodios de desborde.
- Estimación de intrusión marina y análisis de residuos de Random Forest reproducidos a la precisión comunicada.
- Ensayo de validación temporal y comparación global de pH ejecutados.
- Ejecución final de los 11 módulos previstos (01–10, con 05a y 05b) completada sin errores; el módulo 11 se conserva fuera de la secuencia ejecutable.
- Integración de 2025: 7.921 intervalos de sonda, 2.252 registros excluidos y 5.669 registros finales. La diferencia de tamaño coincide con la observada en las tablas exploratorias, pero no acredita su procedencia exacta.

Las tablas exploratorias 5.11 y 5.12 presentan diferencias respecto al dataset final; se conservan las cifras publicadas y se documenta la discrepancia sin alterar el tratamiento de datos. No se ha certificado la igualdad de todos los objetos originales ni de todas las figuras. La estimación de agua marina asociada al bombeo es un indicador aproximado basado en la actividad de las bombas, no una medición volumétrica. La validación es temporal y está limitada al periodo de datos disponible; no acredita generalización a otras instalaciones o periodos.

Consultar [trazabilidad y verificación](verificacion.md) y [entorno de ejecución](entorno.md) para el detalle de las pruebas, cambios y limitaciones.

## Autoría y difusión

Trabajo Fin de Grado en Ingeniería de Organización Industrial, Universidad de Oviedo, julio de 2026. La memoria y los datos originales no se incluyen. Esta edición validada en el entorno local está destinada a revisión local o repositorio privado; antes de hacerla pública, confirmar los permisos de difusión del código y los resultados de la instalación. No se ha asignado una licencia de redistribución sin autorización.
