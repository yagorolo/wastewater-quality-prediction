library(dplyr)
library(lubridate)
#################################CRUZAR EBAR CON METEOS Y MAREAS ######################


### Creamos ventanas de tiempo cada 10 minutos en vez de estados intermedios como valor nominal

ebar_base <- ebar_LOCF %>%
  mutate(t10 = floor_date(timestamp, unit = "10 minutes")) %>%
  group_by(t10) %>%
  summarise(
    nivel_agua_sh = mean(nivel_agua_sh, na.rm = TRUE),
    desborde = max(desborde_aliviadero, na.rm = TRUE),
    b1 = max(marcha_bomba_1, na.rm = TRUE),
    b2 = max(marcha_bomba_2, na.rm = TRUE),
    b3 = max(marcha_bomba_3, na.rm = TRUE),
    b4 = max(marcha_bomba_4, na.rm = TRUE),
    b5 = max(marcha_bomba_5, na.rm = TRUE),
    .groups = "drop"
  ) %>%
  mutate(bombas_activas = b1+b2+b3+b4+b5)


#pasamos mareas a temporalidad de 10 minutos

mareas_10 <- mareas_limpia %>%
  mutate(t10 = floor_date(timestamp, "10 minutes")) %>%
  arrange(timestamp) %>%
  group_by(t10) %>%
  summarise(
    marea_mean = mean(altura, na.rm = TRUE),
    marea_max  = max(altura, na.rm = TRUE),
    tipo       = last(tipo),
    .groups = "drop"
  )

#pasamos meteo a temporalidad de 10 minutos

meteo_10 <- meteo_limpia %>%
  mutate(t10 = floor_date(timestamp, "10 minutes")) %>%
  arrange(timestamp) %>%
  group_by(t10) %>%
  summarise(
    # Lluvia instantánea
    lluvia_10m = sum(lluvia_10min, na.rm = TRUE),
    lluvia_max_1min = max(lluvia_max_1min, na.rm = TRUE),
    
    # Acumulados móviles
    precip_1h  = max(precip_1h, na.rm = TRUE),
    precip_3h  = max(precip_3h, na.rm = TRUE),
    precip_6h  = max(precip_6h, na.rm = TRUE),
    precip_12h = max(precip_12h, na.rm = TRUE),
    precip_24h = max(precip_24h, na.rm = TRUE),
    
    # Estado seco/húmedo
    horas_sin_llover = last(horas_sin_llover),
    dias_sin_llover  = last(dias_sin_llover),
    
    # Acumulado diario
    precipitacion_total_diaria = max(precipitacion_total_diaria, na.rm = TRUE),
    
    .groups = "drop"
  )


### Mareas eventos de desborde grafica de marea y grafico de lluvia, a que altura de marea empieza a entrar agua en el alivio

#Caracterizar eventos extremos nivel de agua superior a 4 

### Unimos los 3 datasets####

dataset_conjunto <- ebar_base %>%
  left_join(mareas_10, by = "t10") %>%
  left_join(meteo_10, by = "t10")

#Gráfica mareas vs desbordes

ggplot(dataset_conjunto, aes(x = marea_mean, y = desborde)) +
  geom_jitter(height = 0.05, alpha = 0.3) +
  labs(
    title = "Relación entre marea y desbordes",
    x = "Altura de marea (m)",
    y = "Desborde"
  ) +
  theme_minimal()

# Diagrama de cajas

ggplot(dataset_conjunto, aes(x = factor(desborde), y = marea_mean)) +
  geom_boxplot() +
  labs(
    title = "Altura de marea según presencia de desborde",
    x = "Desborde",
    y = "Altura de marea (m)"
  ) +
  theme_minimal()

#¿A qué altura de marea empieza a aparecer el desborde?

dataset_conjunto %>%
  filter(desborde == 1) %>%
  summarise(
    marea_media = mean(marea_mean),
    marea_min = min(marea_mean),
    marea_max = max(marea_mean)
  )

# Gráfico conjunto

ggplot(dataset_conjunto, aes(x = marea_mean, y = lluvia_10m, color = factor(desborde))) +
  geom_point(alpha = 0.5) +
  labs(
    title = "Marea y lluvia durante eventos de desborde",
    x = "Altura de marea",
    y = "Lluvia en 10 min",
    color = "Desborde"
  ) +
  theme_minimal()

# Caracterizar eventos extremos cuando nivel_Agua mayor que 3 ¿Agua de mar?

eventos_extremos <- dataset_conjunto %>%
  filter(nivel_agua_sh > 3)

summary(eventos_extremos$marea_mean)
summary(eventos_extremos$lluvia_10m)


#serie temporal

ggplot(dataset_conjunto, aes(x = t10)) +
  geom_line(aes(y = nivel_agua_sh, color = "Nivel pozo")) +
  geom_line(aes(y = marea_mean, color = "Marea")) +
  labs(
    title = "Nivel del pozo y altura de marea",
    x = "Tiempo",
    y = "Altura (m)"
  ) +
  theme_minimal()

# Como no se ve claro haremos un mejor gráfico

library(patchwork)

g1 <- ggplot(dataset_conjunto, aes(x = t10, y = marea_mean)) +
  geom_line(color = "red") +
  labs(y = "Marea (m)", x = NULL) +
  theme_minimal()

g2 <- ggplot(dataset_conjunto, aes(x = t10, y = nivel_agua_sh)) +
  geom_line(color = "blue") +
  labs(y = "Nivel pozo (m)", x = "Tiempo") +
  theme_minimal()

g1 / g2


## Nivel del pozo vs Nivel del Marea 

ggplot(dataset_conjunto, aes(x = marea_mean, y = nivel_agua_sh)) +
  geom_point(alpha = 0.2) +
  labs(
    title = "Nivel del pozo frente a altura de marea",
    x = "Altura de marea (m)",
    y = "Nivel del pozo (m)"
  ) +
  theme_minimal()

### Mismo gráfico pero suavizado  
ggplot(dataset_conjunto, aes(x = marea_mean, y = nivel_agua_sh)) +
  geom_point(alpha = 0.1) +
  geom_smooth(se = FALSE) +
  labs(
    title = "Relación suavizada entre marea y nivel del pozo",
    x = "Altura de marea (m)",
    y = "Nivel del pozo (m)"
  ) +
  theme_minimal()

#Desfase entre marea y respuesta hidráulica 

dataset_conjunto <- dataset_conjunto %>%
  arrange(t10) %>%
  mutate(
    marea_lag_10 = lag(marea_mean, 1),
    marea_lag_20 = lag(marea_mean, 2),
    marea_lag_30 = lag(marea_mean, 3),
    marea_lag_40 = lag(marea_mean, 4),
    marea_lag_50 = lag(marea_mean, 5),
    marea_lag_60 = lag(marea_mean, 6)
  )
##(abril: hacerlo pero filtrando por desborde=1)

# Nos quedamos solo con episodios con desborde

desborde_marea <- dataset_conjunto %>%
  filter(desborde == 1) %>%
  arrange(t10)

correlaciones_desborde <- tibble(
  lag_min = c(0,10,20,30,40,50,60),
  correlacion = c(
    cor(desborde_marea$nivel_agua_sh,
        desborde_marea$marea_mean,
        use="complete.obs"),
    
    cor(desborde_marea$nivel_agua_sh,
        desborde_marea$marea_lag_10,
        use="complete.obs"),
    
    cor(desborde_marea$nivel_agua_sh,
        desborde_marea$marea_lag_20,
        use="complete.obs"),
    
    cor(desborde_marea$nivel_agua_sh,
        desborde_marea$marea_lag_30,
        use="complete.obs"),
    
    cor(desborde_marea$nivel_agua_sh,
        desborde_marea$marea_lag_40,
        use="complete.obs"),
    
    cor(desborde_marea$nivel_agua_sh,
        desborde_marea$marea_lag_50,
        use="complete.obs"),
    
    cor(desborde_marea$nivel_agua_sh,
        desborde_marea$marea_lag_60,
        use="complete.obs")
  )
)

correlaciones_desborde

ggplot(correlaciones_desborde,
       aes(x=lag_min,y=correlacion))+
  geom_line()+
  geom_point(size=3)+
  labs(
    title="Correlación nivel del pozo - marea durante desbordes",
    x="Retardo marea (min)",
    y="Correlación"
  )+
  theme_minimal()


#COMO SE VIO EN EL GRAFICO SUAVIZADO ALREDEDOR DE LOS 4 METROS SE DISPARA EL NIVEL DEL POZO
# Cuantificación de la relación observada en el gráfico

dataset_conjunto <- dataset_conjunto %>%
  mutate(
    marea_alta = ifelse(marea_mean >= 4, "≥4m", "<4m")
  )

dataset_conjunto %>%
  group_by(marea_alta) %>%
  summarise(
    n = n(),
    nivel_medio_pozo = mean(nivel_agua_sh, na.rm = TRUE),
    nivel_mediana_pozo = median(nivel_agua_sh, na.rm = TRUE),
    prob_desborde = mean(desborde == 1, na.rm = TRUE),
    bombas_medias = mean(bombas_activas, na.rm = TRUE),
    .groups = "drop"
  )



##Diagrama de cajas sobre el nivel 4m

ggplot(dataset_conjunto, aes(x = marea_alta, y = nivel_agua_sh)) +
  geom_boxplot() +
  labs(
    title = "Nivel del pozo según régimen de marea",
    x = "Régimen de marea",
    y = "Nivel del pozo (m)"
  ) +
  theme_minimal()

#Diagrama de cajas bombas activas vs nivel de marea

ggplot(dataset_conjunto, aes(x = factor(bombas_activas), y = marea_mean)) +
  geom_boxplot() +
  labs(
    title = "Altura de marea según número de bombas activas",
    x = "Bombas activas",
    y = "Altura de marea (m)"
  ) +
  theme_minimal()


# Calcular el ods ratio 

#tabla de contingencia

tabla <- dataset_conjunto %>%
  mutate(desb = desborde == 1) %>%
  count(marea_alta, desb) %>%
  tidyr::pivot_wider(
    names_from = desb,
    values_from = n,
    values_fill = 0
  )

#Calcular ahora si el ods ratio

odds_baja <- tabla$`TRUE`[tabla$marea_alta == "<4m"] /
  tabla$`FALSE`[tabla$marea_alta == "<4m"]

odds_alta <- tabla$`TRUE`[tabla$marea_alta == "≥4m"] /
  tabla$`FALSE`[tabla$marea_alta == "≥4m"]

odds_ratio <- odds_alta / odds_baja

odds_ratio

# Las probabilidades relativas (odds) de que ocurra un desborde cuando la marea es ≥ 4 m 
#son aproximadamente 18.8 veces mayores que cuando la marea es < 4 m.



# Comparación temporal de precipitación y nivel del pozo

library(patchwork)

g1 <- ggplot(dataset_conjunto,
             aes(x=t10,y=precip_1h))+
  
  geom_line(color="darkgreen")+
  
  labs(
    y="Precipitación 1h (mm)",
    x=NULL
  )+
  theme_minimal()


g2 <- ggplot(dataset_conjunto,
             aes(x=t10,y=nivel_agua_sh))+
  
  geom_line(color="blue")+
  
  labs(
    y="Nivel pozo (m)",
    x="Tiempo"
  )+
  theme_minimal()

g1/g2

# Correlaciones con la lluvia 

correlaciones_lluvia <- tibble(
  variable = c(
    "lluvia_10m",
    "precip_1h",
    "precip_3h",
    "precip_6h",
    "precip_12h",
    "precip_24h"
  ),
  
  correlacion = c(
    
    cor(dataset_conjunto$nivel_agua_sh,
        dataset_conjunto$lluvia_10m,
        use="complete.obs"),
    
    cor(dataset_conjunto$nivel_agua_sh,
        dataset_conjunto$precip_1h,
        use="complete.obs"),
    
    cor(dataset_conjunto$nivel_agua_sh,
        dataset_conjunto$precip_3h,
        use="complete.obs"),
    
    cor(dataset_conjunto$nivel_agua_sh,
        dataset_conjunto$precip_6h,
        use="complete.obs"),
    
    cor(dataset_conjunto$nivel_agua_sh,
        dataset_conjunto$precip_12h,
        use="complete.obs"),
    
    cor(dataset_conjunto$nivel_agua_sh,
        dataset_conjunto$precip_24h,
        use="complete.obs")
    
  )
)

correlaciones_lluvia

# Visualización de las correlaciones con las variables de lluvia

ggplot(correlaciones_lluvia,
       aes(x = correlacion,
           y = reorder(variable, correlacion))) +
  geom_col() +
  theme_minimal()

# lo mismo pero con desborde=1

lluvia_desb <- dataset_conjunto %>%
  filter(desborde==1)

correlaciones_lluvia_desb <- tibble(
  variable = c(
    "lluvia_10m",
    "precip_1h",
    "precip_3h",
    "precip_6h",
    "precip_12h",
    "precip_24h"
  ),
  
  correlacion = c(
    
    cor(lluvia_desb$nivel_agua_sh,
        lluvia_desb$lluvia_10m,
        use="complete.obs"),
    
    cor(lluvia_desb$nivel_agua_sh,
        lluvia_desb$precip_1h,
        use="complete.obs"),
    
    cor(lluvia_desb$nivel_agua_sh,
        lluvia_desb$precip_3h,
        use="complete.obs"),
    
    cor(lluvia_desb$nivel_agua_sh,
        lluvia_desb$precip_6h,
        use="complete.obs"),
    
    cor(lluvia_desb$nivel_agua_sh,
        lluvia_desb$precip_12h,
        use="complete.obs"),
    
    cor(lluvia_desb$nivel_agua_sh,
        lluvia_desb$precip_24h,
        use="complete.obs")
  )
)

correlaciones_lluvia_desb


# MAYO Hacer igual mejor por dispersiony dibujar puntos cada nivel un color 

ggplot(dataset_conjunto,
       aes(x = marea_mean,
           y = precip_12h,
           color = nivel_agua_sh)) +
  geom_point(alpha = 0.45, size = 1.5) +
  scale_fill_gradient(
    low = "white",
    high = "navy"
  ) +
  labs(
    title = "Nivel del pozo según marea y precipitación acumulada",
    x = "Marea (m)",
    y = "Precipitación 12h (mm)",
    color = "Nivel pozo"
  ) +
  theme_minimal()

#mapa de calor (tiempo de bombeo separado por meses o/y por momentos del día)

#Preparamos  variables

bombeos_heat <- bombeos %>%
  mutate(
    mes = month(inicio, label=TRUE),
    hora = hour(inicio)
  )
#Tiempo total bombeado

heat_mes <- bombeos_heat %>%
  group_by(bomba, mes) %>%
  summarise(
    minutos=sum(duracion_min),
    .groups="drop"
  )

# Distribución mensual del tiempo de funcionamiento de las bombas

ggplot(heat_mes,
       aes(x = mes, y = bomba, fill = minutos)) +
  geom_tile(color = "white", linewidth = 0.4) +
  scale_fill_gradient(
    low = "white",
    high = "navy"
  ) +
  labs(
    title = "Tiempo de bombeo por mes",
    x = "Mes",
    y = "Bomba",
    fill = "Minutos"
  ) +
  theme_minimal()

#Otro mapa sin diferenciar bombas pero en el eje y dia de la semana para ver que dias 
#se bombean mas que otros, sumando todas las bombas 

heat_mes_semana <- bombeos %>%
  mutate(
    mes = month(inicio, label = TRUE),
    dia_num = wday(inicio, week_start = 1)
  ) %>%
  mutate(
    dia_semana = factor(
      dia_num,
      levels = 1:7,
      labels = c(
        "Lunes",
        "Martes",
        "Miércoles",
        "Jueves",
        "Viernes",
        "Sábado",
        "Domingo"
      )
    )
  ) %>%
  group_by(mes, dia_semana) %>%
  summarise(
    minutos = sum(duracion_min, na.rm = TRUE),
    .groups = "drop"
  )
#Gráfico

ggplot(heat_mes_semana,
       aes(x = mes, y = dia_semana, fill = minutos)) +
  geom_tile(color = "white", linewidth = 0.4) +
  scale_fill_gradient(
    low = "white",
    high = "navy"
  ) +
  labs(
    title = "Tiempo total de bombeo por mes y día de la semana",
    x = "Mes",
    y = "Día de la semana",
    fill = "Minutos"
  ) +
  theme_minimal()


##( empezar conductividad y ph modelos como random forest, mars, clustering para ver como se comportan entre si )

#entrenar el modelo con todos los datos de lluvia nivel de mar para predecir conductividad para empezar

#sonda analisis estadistico media max correlaciones
