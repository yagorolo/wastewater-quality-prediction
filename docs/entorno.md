# Entorno de ejecución comprobado

Inventario comunicado el 12/12/2026. No equivale a un archivo de bloqueo completo ni acredita las versiones originales de julio de 2026.

- R 4.5.2 (2025-10-31 ucrt), x86_64-w64-mingw32/x64.
- Windows 11 x64 (build 26300); LAPACK 3.12.1.
- Configuración regional española UTF-8, LC_NUMERIC=C; zona horaria Europe/Madrid.

| Paquete | Versión instalada |
|---|---|
| `tidyverse` | 2.0.0 |
| `dplyr` | 1.1.4 |
| `tidyr` | 1.3.1 |
| `readr` | 2.1.6 |
| `ggplot2` | 4.0.1 |
| `lubridate` | 1.9.5 |
| `zoo` | 1.8.15 |
| `forecast` | 9.0.2 |
| `tsoutliers` | 0.6.10 |
| `janitor` | 2.2.1 |
| `corrplot` | 0.95 |
| `GGally` | 2.4.0 |
| `patchwork` | 1.3.2 |
| `randomForest` | 4.7-1.2 |
| `earth` | 5.3.5 |
| `plotmo` | 3.7.0 |
| `xgboost` | 3.2.1.1 |
| `caret` | 7.0-1 |

Se resolvió un bloqueo de carga de DLL de Windows antes de ejecutar los modelos. Los avisos de compilación bajo R 4.5.3 no impidieron la ejecución. No es necesario cambiar la configuración de seguridad de otros equipos para usar este repositorio.

## Comprobar dependencias

```r
paquetes <- c("tidyverse", "dplyr", "tidyr", "readr", "ggplot2",
              "lubridate", "zoo", "forecast", "tsoutliers", "janitor",
              "corrplot", "GGally", "patchwork", "randomForest", "earth",
              "plotmo", "xgboost", "caret")

sapply(paquetes, function(p) {
  if (requireNamespace(p, quietly = TRUE)) {
    as.character(packageVersion(p))
  } else {
    "No disponible"
  }
})
```

Si falta algún paquete, instalarlo desde CRAN de forma deliberada antes de ejecutar los análisis. Las versiones actuales de CRAN pueden diferir de las anteriores; evitar actualizar automáticamente un entorno que ya reproduce los resultados. No se proporciona una instalación automática de versiones históricas ni un `renv.lock` inventado.
