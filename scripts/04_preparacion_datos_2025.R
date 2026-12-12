

# PREPARACION DE DATASETS DE MAREAS EBAR Y METEO DE 2025 PARA JUNTAR CON SONDA


###############################       MAREAS     ######################################

#Limpieza

mareas25_limpia <- read.csv("mareas_2025.csv") %>%
  clean_names() %>%
  mutate(
    timestamp = ymd_hm(paste(fecha,hora_luanco))
  ) %>%
  mutate(
    altura = as.numeric(altura_luanco)
  ) %>%
  select(timestamp,altura,tipo) %>%
  arrange(timestamp) %>%
  distinct(timestamp,.keep_all=TRUE)

#Transformar a 10 minutos 

mareas25_10 <- mareas25_limpia %>%
  mutate(t10 = floor_date(timestamp, "10 minutes")) %>%
  arrange(timestamp) %>%
  group_by(t10) %>%
  summarise(
    marea_mean = mean(altura, na.rm = TRUE),
    marea_max  = max(altura, na.rm = TRUE),
    tipo       = last(tipo),
    .groups = "drop"
  )

###############################       EBAR     ######################################

#No hay columna MOTIVO
# En nivel del agua hay valores de -999 hay que eliminarlos y usar LOCF para reconstruir 
#Como en la otra ebar no se tendrán en cuenta los valores de mantenimiento=1

ebar25 <- read.csv("EBAR_2025.csv") %>%
  clean_names() %>%
  mutate(
    timestamp = dmy_hm(fecha),
    nivel_agua_sh = ifelse(nivel_agua_sh == -999, NA, nivel_agua_sh)
  ) %>%
  arrange(timestamp) %>%
  filter(mantenimiento == 0) %>%
  mutate(
    nivel_agua_sh = na.locf(nivel_agua_sh, na.rm = FALSE)
  ) %>%
  select(-fecha)

# PASAR EBAR A 10 MINUTOS 

ebar25_10 <- ebar25 %>%
  mutate(t10 = floor_date(timestamp, "10 minutes")) %>%
  group_by(t10) %>%
  summarise(
    nivel_agua_medio = mean(nivel_agua_sh, na.rm = TRUE),
    nivel_agua_max = max(nivel_agua_sh, na.rm = TRUE),
    desborde = max(desborde_aliviadero, na.rm = TRUE),
    b1 = max(marcha_bomba_1, na.rm = TRUE),
    b2 = max(marcha_bomba_2, na.rm = TRUE),
    b3 = max(marcha_bomba_3, na.rm = TRUE),
    b4 = max(marcha_bomba_4, na.rm = TRUE),
    b5 = max(marcha_bomba_5, na.rm = TRUE),
    .groups = "drop"
  ) %>%
  mutate(bombas_activas = b1 + b2 + b3 + b4 + b5)

###############################       METEO     ######################################

#  Hay muchas variables irrelevantes para nuestro estudio, nos quedaremos con las relativas
#  a la lluvia y limpiamos sustituyendo NANs del principio por 0 ya que son producto de 
# variables acumulativas 1h, 2h, etc...

meteo25 <- read.csv("meteo_2025.csv") %>%
  clean_names() %>%
  mutate(timestamp = ymd_hms(fecha)) %>%
  arrange(timestamp) %>%
  select(
    timestamp,
    lluvia_10min, lluvia_max_1min,
    precip_1h, precip_3h, precip_6h,
    precip_12h, precip_24h,
    horas_sin_llover, dias_sin_llover
  ) %>%
  mutate(across(
    c(precip_1h, precip_3h, precip_6h,
      precip_12h, precip_24h,),
    ~ replace_na(.x,0)
  )) %>%
  mutate(
    lluvia_10min = replace_na(lluvia_10min,0),
    lluvia_max_1min = replace_na(lluvia_max_1min,0)
  )


# PASAR A 10 MINUTOS 

meteo25_10 <- meteo25 %>%
  mutate(t10 = floor_date(timestamp, "10 minutes")) %>%
  group_by(t10) %>%
  summarise(
    #Instantanea
    lluvia_10m = sum(lluvia_10min, na.rm = TRUE),
    lluvia_max_1min = max(lluvia_max_1min, na.rm = TRUE),
    #Acumulados móviles 
    precip_1h = max(precip_1h, na.rm = TRUE),
    precip_3h = max(precip_3h, na.rm = TRUE),
    precip_6h = max(precip_6h, na.rm = TRUE),
    precip_12h = max(precip_12h, na.rm = TRUE),
    precip_24h = max(precip_24h, na.rm = TRUE),
    #Estados seco/húmedo
    horas_sin_llover = last(horas_sin_llover),
    dias_sin_llover = last(dias_sin_llover),
    .groups = "drop"
  )