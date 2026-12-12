###Limpieza meteos y mareas


#Limpiamos mareas 

mareas_limpia <- read.csv("mareas_luanco.csv") %>%
  clean_names() %>%
  mutate(
    timestamp = ymd_hm(paste(fecha, hora_luanco))
  ) %>%
  mutate(
    altura = as.numeric(altura_luanco)
  ) %>%
  select(timestamp, altura, tipo) %>%
  arrange(timestamp) %>%
  distinct(timestamp, .keep_all = TRUE)

#Limpiamos meteo

meteo_raw<- read.csv("meteo.csv")

meteo_limpia<- meteo_raw   %>%
  clean_names()     %>%
  mutate(timestamp = dmy_hm(fecha))%>%
  arrange(timestamp) %>%
  distinct(timestamp, .keep_all = TRUE)%>%
  select(timestamp, everything(), -fecha)%>%
  mutate(across(
  c(lluvia_10min, lluvia_max_1min, precip_1h, precip_3h,
    precip_6h, precip_12h, precip_24h,
    max_precip_1h_24h_prev, precipitacion_total_diaria),
  ~ tidyr::replace_na(., 0)
  ))
