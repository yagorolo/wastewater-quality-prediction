# Wastewater Quality Prediction

**Machine Learning aplicado a la estimación de la calidad del agua residual**

R · Series temporales · Análisis de datos · Ingeniería de variables · Aprendizaje supervisado

Trabajo Fin de Grado en Ingeniería de Organización Industrial — Universidad de Oviedo, julio de 2026. Autor: Yago Carrasco Molleda.

## El proyecto

En una estación de bombeo de aguas residuales costera, las condiciones ambientales e hidráulicas pueden alterar las características del agua que llega a la instalación. Este trabajo estudia esas relaciones y evalúa la posibilidad de estimar dos parámetros de calidad, **conductividad eléctrica y pH**, a partir de información operativa, ambiental y fisicoquímica.

Se aborda el proceso completo de análisis: integración de fuentes heterogéneas, tratamiento de datos, análisis exploratorio, construcción de variables temporales, entrenamiento de modelos de regresión y evaluación sobre datos posteriores al entrenamiento.

| Datos integrados de 2024 | Datos de modelización de 2025 | Modelos evaluados | Métricas reproducidas* |
| :---: | :---: | :---: | :---: |
| **52.040** registros | **5.669** registros | **12** | **36/36** |

\* Coincidencia a tres decimales con las tablas principales de la memoria en la comprobación local de diciembre de 2026. No implica una validación independiente ni la reproducción íntegra de todas las figuras.

## Datos y metodología

| Fuente | Información utilizada |
|---|---|
| SCADA | Nivel del pozo, estados de bombeo y episodios de desborde. |
| Mareas | Altura de marea interpolada y variables retardadas. |
| Meteorología | Precipitación y acumulados en distintas ventanas temporales. |
| Sonda multiparamétrica | Conductividad, pH y otras variables fisicoquímicas. |

El estudio sigue el enfoque CRISP-DM. El análisis hidráulico utiliza registros de 2024; la modelización integra las fuentes de 2025 a intervalos de 10 minutos. De los 7.921 intervalos de la sonda, 2.252 quedan excluidos durante la preparación, obteniéndose 5.669 registros antes de los retardos específicos de cada modelo.

**Flujo de trabajo:** comprensión del problema → preparación e integración temporal → análisis exploratorio → ingeniería de variables → modelización → evaluación e interpretación.

Se comparan cuatro técnicas de regresión: regresión lineal múltiple (modelo de referencia), Random Forest, MARS (Multivariate Adaptive Regression Splines) y XGBoost. Los resultados principales utilizan una partición cronológica del 80 % para entrenamiento y 20 % para validación, sin mezclar aleatoriamente las observaciones.

### Ingeniería de variables temporales

El análisis de retardos permitió identificar relaciones temporales entre la altura de marea y los parámetros de calidad. En la conductividad se seleccionó un retardo de 140 minutos; para el pH, de 90 minutos.

![Correlación entre conductividad y marea según el retardo](assets/figures/05-23-retardo-conductividad.png)

*Ilustración 5.23 de la memoria (p. 60). La correlación aumenta al introducir retardos en la marea; no constituye por sí sola evidencia causal.*

## Resultados

### Conductividad eléctrica

Los modelos no lineales presentan un mejor ajuste que la regresión lineal en el periodo de validación. Random Forest obtiene el mayor R²; MARS, el menor RMSE; y XGBoost, el menor MAE.

| Modelo | R² | RMSE | MAE |
|---|---:|---:|---:|
| Regresión lineal | 0,163 | 5,586 | 4,596 |
| Random Forest | **0,945** | 0,769 | 0,625 |
| MARS | 0,937 | **0,664** | 0,437 |
| XGBoost | 0,903 | 0,772 | **0,425** |

![Conductividad real frente a estimada por Random Forest](assets/figures/05-31-conductividad-random-forest.png)

*Ilustración 5.31 (p. 70). Comparación de valores observados y estimados en la validación. La diagonal representa la concordancia ideal.*

### pH: variables externas frente a fisicoquímicas

Se evaluaron dos escenarios: un modelo basado en información externa (hidráulica, operativa, meteorológica y mareal) y otro que incorpora variables fisicoquímicas. El segundo escenario mejora el ajuste, aunque el pH sigue siendo más difícil de estimar que la conductividad.

| Modelo | R² externo | RMSE externo | MAE externo | R² fisicoquímico | RMSE fisicoquímico | MAE fisicoquímico |
|---|---:|---:|---:|---:|---:|---:|
| Regresión lineal | 0,092 | 0,197 | 0,148 | 0,151 | 0,188 | 0,149 |
| Random Forest | 0,081 | 0,197 | 0,147 | **0,382** | **0,165** | **0,121** |
| MARS | 0,092 | 0,196 | 0,146 | 0,356 | 0,168 | 0,124 |
| XGBoost | 0,078 | 0,198 | 0,147 | 0,330 | 0,172 | 0,129 |

![pH real frente a estimado por MARS, Random Forest y XGBoost](assets/figures/05-40-ph-fisicoquimico.png)

*Ilustración 5.40 (p. 82). Comparación de los tres modelos no lineales con variables fisicoquímicas.*

**Nota sobre las métricas:** las tablas conservan los valores originales de la memoria (5.13, 5.16 y 5.18). El R² de la función `metricas()` corresponde al cuadrado de la correlación entre valores reales y estimados (`cor(real, pred)^2`), no al R² convencional basado en la suma de cuadrados de los errores. No se ha recalculado ni sustituido ninguna métrica.

El proyecto incluye además análisis hidráulico, estimación aproximada de intrusión marina, análisis de residuos, importancia de variables y ensayos de validación temporal. Consulta la [galería de figuras](docs/figuras.md) y la [guía técnica completa](docs/guia-tecnica.md).

## Estructura del repositorio

```text
wastewater-quality-prediction/
├── README.md
├── assets/figures/       # Figuras originales seleccionadas de la memoria
├── docs/                 # Metodología, ejecución, entorno y verificación
├── scripts/              # Código R original organizado en 12 módulos
└── .gitignore            # Exclusión de datos y archivos locales
```

| Módulos | Función |
|---|---|
| `01–03` | Análisis hidráulico e integración de 2024. |
| `04–05b` | Preparación de 2025, análisis de sonda e intrusión marina. |
| `06–08` | Modelos de conductividad y pH. |
| `09–10` | Ensayo de validación temporal y comparación de modelos de pH. |
| `11` | Ensayo original incompleto, conservado fuera de la ejecución principal. |

## Reproducibilidad

El código se ejecutó localmente con **R 4.5.2 y RStudio en Windows 11**. Se conservan los algoritmos, hiperparámetros y resultados originales. Los 11 módulos de la secuencia documentada terminaron sin errores; las 36 métricas principales coincidieron con las tablas publicadas a tres decimales.

Para reproducir el análisis se necesitan los siete CSV originales autorizados, que no se distribuyen en este repositorio. La secuencia de ejecución y las dependencias se detallan en:

- [Guía técnica e instrucciones de ejecución](docs/guia-tecnica.md)
- [Entorno de ejecución y versiones de paquetes](docs/entorno.md)
- [Registro de verificación, cambios y discrepancias](docs/verificacion.md)

## Alcance y limitaciones

Los modelos estiman parámetros de calidad a partir de variables disponibles en el instante analizado o en instantes anteriores. No se acredita un horizonte futuro de predicción, un despliegue en producción ni generalización a otras instalaciones. La estimación de agua marina ponderada por bombeo es un indicador aproximado, no una medición volumétrica. La validación se limita a los periodos disponibles. Se conservan las discrepancias históricas de las tablas exploratorias y el ensayo incompleto, documentados en el registro de verificación.

## Autoría y difusión

**Yago Carrasco Molleda** — Universidad de Oviedo, Escuela Politécnica de Ingeniería de Gijón.

Título original: *Desarrollo de modelos predictivos basados en inteligencia artificial para la estimación de la calidad del agua residual* (julio de 2026).

Tutora: Marina Díaz Piloñeta. Cotutor: Valeriano Álvarez Cabal.

Este repositorio recoge el código fuente, la metodología y una selección de los resultados obtenidos durante el Trabajo Fin de Grado, con el objetivo de documentar el trabajo realizado y facilitar la comprensión del proceso de análisis y modelización. Los conjuntos de datos originales y la memoria académica completa no se incluyen en el repositorio.
