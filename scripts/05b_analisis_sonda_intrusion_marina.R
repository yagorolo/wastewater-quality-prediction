############################################
# Análisis exploratorio inicial en R (bloque conservado del script original)
# Unificación y análisis exploratorio
############################################

# 0. Paquetes necesarios -------------------

# install.packages("tidyverse")
# install.packages("forecast")        # outliers en series temporales
# install.packages("lubridate")
# install.packages("zoo")             # interpolación
# install.packages("janitor")         # limpieza de nombres
# install.packages("tsoutliers")


library(tidyverse)
library(lubridate)
library(zoo)       # interpolación
library(forecast)  # outliers en series temporales
library(tsoutliers)
library(janitor)   # limpieza de nombres

#########################################

######   SONDA.CSV  ##########

sonda <- read.csv("sonda.csv") %>%
  clean_names() %>%
  mutate(timestamp=dmy_hms(fecha)) %>%
  select(-fecha) %>%
  arrange(timestamp)


#Análisis

summary(sonda)

colSums(is.na(sonda))

#Serie temporal

ggplot(sonda,aes(timestamp,conductividad))+
  geom_line(color="steelblue")+
  theme_minimal()

library(ggplot2)

ggplot(sonda, aes(x = timestamp, y = p_h)) +
  geom_line(color = "steelblue", linewidth = 0.5) +
  theme_minimal() +
  labs(
    x = "Fecha",
    y = "pH",
    title = "Serie temporal del pH"
  )
#Histograma

ggplot(sonda,aes(conductividad))+
  geom_histogram(bins=50)

ggplot(sonda, aes(x = p_h)) +
  geom_histogram(bins = 50, fill = "steelblue", color = "white") +
  theme_minimal() +
  labs(
    x = "pH",
    y = "Frecuencia",
    title = "Distribución de los valores de pH"
  )
#Boxplot

ggplot(sonda,aes(y=conductividad))+
  geom_boxplot()

#correlaciones

cor(sonda %>%select(-timestamp),
  use="complete.obs")

library(dplyr)
# install.packages("corrplot")
library(corrplot)

correlaciones_sonda <- cor(
  sonda %>% select(-timestamp),
  use = "complete.obs"
)

corrplot(
  correlaciones_sonda,
  method = "color",
  type = "upper",
  addCoef.col = "black",
  number.cex = 0.7,
  tl.cex = 0.8,
  tl.col = "black",
  tl.srt = 45,
  diag = FALSE
)
#Graficamos las correlaciones menos tds ya que sabemos que es literalmente la misma variable 

# install.packages("GGally")
library(GGally)

sonda %>%
  select(conductividad, temperatura, turbidez, concentracion_rdo, p_h, orp) %>%
  ggpairs(
    upper = list(continuous = wrap("cor", size = 4)),
    lower = list(continuous = wrap("points", alpha = 0.15, size = 0.3)),
    diag  = list(continuous = wrap("densityDiag"))
  ) +
  theme_bw()
# Nota de trabajo: matriz de correlaciones para la memoria (ggcorplot)


# Se observa como la correlacion entre Conductividad y TSD es de 0,9999999= Misma variable 


# Pasamos la sonda a temporalidad de 10 minutos igual que pasó con mareas y meteo para
# ajustarla a la EBAR 

sonda_10 <- sonda %>%
  mutate(t10 = floor_date(timestamp, "10 minutes")) %>%
  group_by(t10) %>%
  summarise(
    conductividad_mean = mean(conductividad, na.rm = TRUE),
    conductividad_max  = max(conductividad, na.rm = TRUE),
    conductividad_min  = min(conductividad, na.rm = TRUE),
    temperatura_mean   = mean(temperatura, na.rm = TRUE),
    turbidez_mean      = mean(turbidez, na.rm = TRUE),
    p_h_mean           = mean(p_h, na.rm = TRUE),
    orp_mean           = mean(orp, na.rm = TRUE),
    concentracion_rdo_mean = mean(concentracion_rdo, na.rm = TRUE),
    .groups = "drop"
  )

#Comprobar que no se pierde informacion de la conductividad

ggplot(sonda_10,aes(t10,conductividad_max))+
  geom_line()+
  theme_minimal()


#### JUNTAR LOS 4 DATASETS EN UNO CONJUNTO ##################33

#Primero comprobamos inicio y fin de la temporalidad

range(sonda_10$t10)
range(mareas25_10$t10)
range(meteo25_10$t10)
range(ebar25_10$t10)

# Ajustamos teniendo como referencia a la sonda 

### La sonda empieza la mas tardia y termina la mas temprana 
#Buscamos esos valores 

inicio <- max(
  min(sonda_10$t10),
  min(mareas25_10$t10),
  min(meteo25_10$t10),
  min(ebar25_10$t10)
)

fin <- min(
  max(sonda_10$t10),
  max(mareas25_10$t10),
  max(meteo25_10$t10),
  max(ebar25_10$t10)
)


# Ajustamos la temporalidad 

sonda_10 <- sonda_10 %>%
  filter(t10 >= inicio & t10 <= fin)

mareas25_10 <- mareas25_10 %>%
  filter(t10 >= inicio & t10 <= fin)

meteo25_10 <- meteo25_10 %>%
  filter(t10 >= inicio & t10 <= fin)

ebar25_10 <- ebar25_10 %>%
  filter(t10 >= inicio & t10 <= fin)


#Finalmente agrupamos todo en un mismo dataset

dataset_modelo_25 <- sonda_10 %>%
  left_join(mareas25_10, by="t10") %>%
  left_join(ebar25_10, by="t10") %>%
  left_join(meteo25_10, by="t10")

#Aparecen NANs en las variables de ebar debido a eliminar filas de mantenimiento=1

#Por lo tanto eliminaremos todas las filas del dataset conjunto donde aparezcan esos
# NAN para evitar ruidos o inconsistencias a la hora de empezar a predecir 


dataset_modelo_25 <- dataset_modelo_25 %>%
  drop_na()

#Empezamos a tratar este dataset, empezando por correlaciones

cor(
  dataset_modelo_25 %>%
    select(where(is.numeric)),
  use = "complete.obs"
)

## Correlaciones de la propia conductividad

cor_conductividad <- cor(
  dataset_modelo_25 %>%
    select(where(is.numeric)),
  use = "complete.obs"
)["conductividad_mean",]

sort(cor_conductividad, decreasing = TRUE)


#Graficamos la marea frente a la conductividad 

ggplot(
  dataset_modelo_25,
  aes(
    x=marea_mean,
    y=conductividad_mean
  )
)+
  geom_point(alpha=.1)+
  geom_smooth(se=FALSE)+
  theme_minimal()

# Hacemos Lags debido a poca correlacion y creencia de que realmente la marea llega al pozo
# transcurrido un tiempo y no tiene sentido medir marea y conductividad en el mismo instante

dataset_modelo_25 <- dataset_modelo_25 %>%
  arrange(t10) %>%
  mutate(
    marea_lag10=lag(marea_mean,1),
    marea_lag20=lag(marea_mean,2),
    marea_lag30=lag(marea_mean,3),
    marea_lag40=lag(marea_mean,4),
    marea_lag50=lag(marea_mean,5),
    marea_lag60=lag(marea_mean,6)
  )

tibble(
  lag_min=c(0,10,20,30,40,50,60),
  
  correlacion=c(
    
    cor(dataset_modelo_25$conductividad_mean,
        dataset_modelo_25$marea_mean,use="complete.obs"),
    
    cor(dataset_modelo_25$conductividad_mean,
        dataset_modelo_25$marea_lag10,use="complete.obs"),
    
    cor(dataset_modelo_25$conductividad_mean,
        dataset_modelo_25$marea_lag20,use="complete.obs"),
    
    cor(dataset_modelo_25$conductividad_mean,
        dataset_modelo_25$marea_lag30,use="complete.obs"),
    
    cor(dataset_modelo_25$conductividad_mean,
        dataset_modelo_25$marea_lag40,use="complete.obs"),
    
    cor(dataset_modelo_25$conductividad_mean,
        dataset_modelo_25$marea_lag50,use="complete.obs"),
    
    cor(dataset_modelo_25$conductividad_mean,
        dataset_modelo_25$marea_lag60,use="complete.obs")
    
  )
  
)



#Creamos marea>4m para ver si cambia la conductividad con mareas altas

dataset_modelo_25 <- dataset_modelo_25 %>%
  mutate(
    marea_alta = ifelse(marea_mean >= 4, "≥4m", "<4m"),
    intrusion = conductividad_mean > 10
  )

dataset_modelo_25 %>%
  group_by(marea_alta) %>%
  summarise(
    n = n(),
    conductividad_media = mean(conductividad_mean, na.rm = TRUE),
    conductividad_mediana = median(conductividad_mean, na.rm = TRUE),
    conductividad_maxima = max(conductividad_mean, na.rm = TRUE),
    p_intrusion = mean(intrusion, na.rm = TRUE),
    .groups = "drop"
  )

#Como creemos que hay retraso intentamos hacer lo mismo pero con lag 60 por si 
#la conductividad tarda en aparecer

dataset_modelo_25 <- dataset_modelo_25 %>%
  arrange(t10) %>%
  mutate(
    marea_lag60 = lag(marea_mean, 6),
    marea_lag60_alta = ifelse(marea_lag60 >= 4, "≥4m", "<4m"),
    intrusion = conductividad_mean > 10
  )

resumen_lag60 <- dataset_modelo_25 %>%
  group_by(marea_lag60_alta) %>%
  summarise(
    n = n(),
    conductividad_media = mean(conductividad_mean, na.rm = TRUE),
    conductividad_mediana = median(conductividad_mean, na.rm = TRUE),
    conductividad_maxima = max(conductividad_mean, na.rm = TRUE),
    prob_intrusion = mean(intrusion, na.rm = TRUE),
    .groups = "drop"
  )

resumen_lag60

# Volvemos a graficar la conductividad pero ahora con marea_lag60

ggplot(dataset_modelo_25, aes(x = marea_lag60, y = conductividad_mean)) +
  geom_point(alpha = 0.15) +
  geom_smooth(se = FALSE) +
  labs(
    title = "Conductividad frente a marea con retardo de 60 minutos",
    x = "Marea 60 minutos antes (m)",
    y = "Conductividad media"
  ) +
  theme_minimal()

resumen_lag60 %>%
  select(marea_lag60_alta,prob_intrusion) 


# El retardo de 60 minutos presenta la mayor correlación entre los retardos evaluados hasta aquí.
# A continuación se amplía la búsqueda del máximo de correlación.

cor_lags <- data.frame()

for(i in 0:18){
  
  temp <- dataset_modelo_25 %>%
    arrange(t10) %>%
    mutate(
      marea_lag = lag(marea_mean, i)
    )
  corr <- cor(
    temp$conductividad_mean,
    temp$marea_lag,
    use = "complete.obs"
  )
  cor_lags <- rbind(
    cor_lags,
    data.frame(
      lag_min = i*10,
      correlacion = corr
    )
  )
}

cor_lags

#graficamos ahora los resultados 

ggplot(cor_lags,
       aes(x=lag_min,
           y=correlacion))+
  
  geom_line()+
  geom_point(size=2)+
  
  labs(
    title="Correlación conductividad–marea según retardo",
    x="Retardo marea (min)",
    y="Correlación"
  )+
  
  theme_minimal()


#Repetimos análisis ahora si con la certeza de saber que el lag real es de 140 minutos


dataset_modelo_25 <- dataset_modelo_25 %>%
  arrange(t10) %>%
  mutate(
    marea_lag140 = lag(marea_mean,14),
    marea_lag140_alta = ifelse(marea_lag140 >=4,"≥4m","<4m"),
    intrusion = conductividad_mean >10
  )

resumen_lag140 <- dataset_modelo_25 %>%
  group_by(marea_lag140_alta) %>%
  summarise(
    n=n(),
    conductividad_media=
      mean(conductividad_mean,na.rm=TRUE),
    
    conductividad_mediana=
      median(conductividad_mean,na.rm=TRUE),
    
    conductividad_maxima=
      max(conductividad_mean,na.rm=TRUE),
    
    prob_intrusion=
      mean(intrusion,na.rm=TRUE),
    
    .groups="drop"
  )

resumen_lag140

ggplot(dataset_modelo_25, aes(x = marea_lag140, y = conductividad_mean)) +
  geom_point(alpha = 0.15) +
  geom_smooth(se = FALSE) +
  labs(
    title = "Conductividad frente a marea con retardo de 140 minutos",
    x = "Marea 140 minutos antes (m)",
    y = "Conductividad media"
  ) +
  theme_minimal()

summary(dataset_modelo_25$marea_lag140)

#Probabilidad de intrusion


dataset_modelo_25 %>%
  filter(conductividad_mean > 10) %>%
  summarise(
    marea_min = min(marea_lag140, na.rm=TRUE),
    marea_mediana = median(marea_lag140, na.rm=TRUE),
    marea_max = max(marea_lag140, na.rm=TRUE)
  )

resumen_lag140 %>%
  select(marea_lag140_alta,prob_intrusion)


##Graficamos ahora con un mapa de calor marea-retardo-conductividad

matriz_lags <- data.frame()

for(i in 0:18){
  
  temp <- dataset_modelo_25 %>%
    arrange(t10) %>%
    mutate(
      marea_lag = lag(marea_mean, i),
      lag_min = i * 10
    )
  
  matriz_lags <- rbind(matriz_lags, temp)
}

ggplot(matriz_lags, aes(x = marea_lag, y = lag_min, z = conductividad_mean)) +
  stat_summary_2d(fun = mean, bins = 25) +
  labs(
    title = "Conductividad media según marea y retardo",
    x = "Marea con retardo (m)",
    y = "Retardo (min)",
    fill = "Conductividad media"
  ) +
  theme_minimal()


# Estimación del porcentaje de agua marina asociado al bombeo

library(dplyr)
library(ggplot2)
library(lubridate)

datos <- dataset_modelo_25 %>%
  mutate(
    conductividad = conductividad_mean
  )

variables_necesarias <- c(
  "conductividad",
  "marea_lag140",
  "bombas_activas"
)

faltantes <- setdiff(variables_necesarias, names(datos))

if (length(faltantes) > 0) {
  stop(
    paste(
      "Faltan estas variables:",
      paste(faltantes, collapse = ", ")
    )
  )
}



datos <- datos %>%
  mutate(
    conductividad_mscm = conductividad
  )

range(datos$conductividad_mscm, na.rm = TRUE)
summary(datos$conductividad_mscm)

#Calcular la conductividad basal

referencia_base <- datos %>%
  filter(
    marea_lag140 < 3,
    !is.na(conductividad_mscm)
  ) %>%
  summarise(
    n = n(),
    minimo = min(conductividad_mscm),
    percentil_25 = quantile(conductividad_mscm, 0.25),
    mediana = median(conductividad_mscm),
    media = mean(conductividad_mscm),
    percentil_75 = quantile(conductividad_mscm, 0.75),
    maximo = max(conductividad_mscm)
  )

referencia_base

#conductividad base 
conductividad_base <- referencia_base$mediana
conductividad_base




#Calcular el porcentaje de agua marina

calcular_porcentaje_mar <- function(
    conductividad_observada,
    conductividad_base,
    conductividad_mar
) {
  
  fraccion <- (
    conductividad_observada - conductividad_base
  ) / (
    conductividad_mar - conductividad_base
  )
  
  fraccion_limitada <- pmin(
    pmax(fraccion, 0),
    1
  )
  
  return(100 * fraccion_limitada)
}


#Calcular las 3 estimaciones 

datos_porcentaje_mar <- datos %>%
  mutate(
    porcentaje_mar_48 = calcular_porcentaje_mar(
      conductividad_mscm,
      conductividad_base,
      48
    ),
    
    porcentaje_mar_50 = calcular_porcentaje_mar(
      conductividad_mscm,
      conductividad_base,
      50
    ),
    
    porcentaje_mar_53 = calcular_porcentaje_mar(
      conductividad_mscm,
      conductividad_base,
      53
    )
  )


summary(
  datos_porcentaje_mar %>%
    select(
      porcentaje_mar_48,
      porcentaje_mar_50,
      porcentaje_mar_53
    )
)


datos_porcentaje_mar %>%
  arrange(desc(porcentaje_mar_50)) %>%
  select(
    conductividad_mscm,
    marea_lag140,
    bombas_activas,
    porcentaje_mar_48,
    porcentaje_mar_50,
    porcentaje_mar_53
  ) %>%
  head(20)


#Porcentaje durante el bombeo

datos_bombeo <- datos_porcentaje_mar %>%
  filter(
    bombas_activas > 0,
    !is.na(porcentaje_mar_50)
  )

#Calculamos la media simple y la media ponderada por el número de bombas activas:

resumen_global <- datos_bombeo %>%
  summarise(
    intervalos_con_bombeo = n(),
    
    horas_con_bombeo = n() * 10 / 60,
    
    bomba_horas_totales =
      sum(bombas_activas * 10 / 60),
    
    porcentaje_mar_medio_en_pozo =
      mean(porcentaje_mar_50),
    
    porcentaje_mar_bombeado_aproximado =
      weighted.mean(
        porcentaje_mar_50,
        w = bombas_activas
      ),
    
    bomba_horas_marinas_equivalentes =
      sum(
        bombas_activas *
          10 / 60 *
          porcentaje_mar_50 / 100
      )
  )

resumen_global

#Tiempo bombeando concentraciones elevadas de agua marina

proporcion_ponderada <- function(
    porcentaje,
    peso,
    umbral
) {
  
  valido <- !is.na(porcentaje) & !is.na(peso)
  
  100 * sum(
    peso[valido & porcentaje >= umbral]
  ) / sum(
    peso[valido]
  )
}

resumen_umbrales <- datos_bombeo %>%
  summarise(
    bombeo_con_mas_25_mar = proporcion_ponderada(
      porcentaje_mar_50,
      bombas_activas,
      25
    ),
    
    bombeo_con_mas_50_mar = proporcion_ponderada(
      porcentaje_mar_50,
      bombas_activas,
      50
    ),
    
    bombeo_con_mas_75_mar = proporcion_ponderada(
      porcentaje_mar_50,
      bombas_activas,
      75
    ),
    
    bombeo_con_mas_90_mar = proporcion_ponderada(
      porcentaje_mar_50,
      bombas_activas,
      90
    )
  )

resumen_umbrales




#Comparación 

sensibilidad <- datos_bombeo %>%
  summarise(
    estimacion_referencia_48 = weighted.mean(
      porcentaje_mar_48,
      w = bombas_activas,
      na.rm = TRUE
    ),
    
    estimacion_referencia_50 = weighted.mean(
      porcentaje_mar_50,
      w = bombas_activas,
      na.rm = TRUE
    ),
    
    estimacion_referencia_53 = weighted.mean(
      porcentaje_mar_53,
      w = bombas_activas,
      na.rm = TRUE
    )
  )

sensibilidad



#Temporal 

posibles_fechas <- c(
  "t10",
  "timestamp",
  "fecha_hora",
  "fecha"
)

columna_fecha <- posibles_fechas[
  posibles_fechas %in% names(datos_porcentaje_mar)
][1]

if (is.na(columna_fecha)) {
  stop("No se ha encontrado la columna temporal.")
}



ggplot(
  datos_porcentaje_mar,
  aes(
    x = .data[[columna_fecha]],
    y = porcentaje_mar_50
  )
) +
  geom_line(linewidth = 0.4) +
  theme_minimal(base_size = 12) +
  labs(
    x = "Tiempo",
    y = "Porcentaje estimado de agua marina (%)"
  )

#ver si drop (na) del modelo elimino el episodio central


filas_perdidas <- anti_join(
  sonda_10 %>%
    select(
      t10,
      conductividad_mean,
      conductividad_max
    ),
  dataset_modelo_25 %>%
    select(t10),
  by = "t10"
)

nrow(sonda_10)
nrow(dataset_modelo_25)
nrow(filas_perdidas)

range(filas_perdidas$t10)


ggplot(
  filas_perdidas,
  aes(
    x = t10,
    y = conductividad_mean
  )
) +
  geom_line(linewidth = 0.4) +
  theme_minimal(base_size = 12) +
  labs(
    x = "Tiempo",
    y = "Conductividad media eliminada (mS/cm)"
  )


#Reconstruccion con el evento central


# Convertir las filas eliminadas al mismo porcentaje marino
porcentaje_filas_perdidas <- filas_perdidas %>%
  transmute(
    t10,
    porcentaje_mar_50 = calcular_porcentaje_mar(
      conductividad_mean,
      conductividad_base,
      50
    ),
    origen = "Periodo excluido del modelo"
  )

# Preparar los registros incluidos en dataset_modelo_25
porcentaje_filas_modelo <- datos_porcentaje_mar %>%
  transmute(
    t10 = .data[[columna_fecha]],
    porcentaje_mar_50,
    origen = "Periodo incluido en el modelo"
  )

# Unir ambas partes de la historia
porcentaje_historia_completa <- bind_rows(
  porcentaje_filas_modelo,
  porcentaje_filas_perdidas
) %>%
  arrange(t10) %>%
  distinct(t10, .keep_all = TRUE)


ggplot(
  porcentaje_historia_completa,
  aes(
    x = t10,
    y = porcentaje_mar_50
  )
) +
  geom_line(linewidth = 0.4) +
  theme_minimal(base_size = 12) +
  scale_y_continuous(
    limits = c(0, 100)
  ) +
  labs(
    x = "Tiempo",
    y = "Porcentaje estimado de agua marina (%)"
  )

