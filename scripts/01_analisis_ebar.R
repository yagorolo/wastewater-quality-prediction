######## EBAR #######################


############ CREACIÓN DE LOCF: Last Observation Carried Forward ###########################

### Convertir a NAN cualquier valor=0 de nivel_agua_sh 

### Los posibles NAN en el nivel del agua se rellenarán según criterio LOCF 


ebar_ <- read.csv("EBAR_El_Muelle.csv") %>%
  clean_names() %>%
  filter(motivo != "Tiempo (error)") %>%
  mutate(
    nivel_agua_sh = ifelse(nivel_agua_sh == 0, NA, nivel_agua_sh) # Convertimos O en NAN
  ) %>%
  mutate(
  nivel_agua_sh = na.locf(nivel_agua_sh, na.rm = FALSE) #Convertimos NAN en dato anterior LOCF
  ) %>%
  mutate(timestamp = dmy_hm(fecha_hora)) %>%
  select(-fecha_hora) %>%
  arrange(timestamp)

estado_columnas <- c(
  "desborde_aliviadero",
  "marcha_bomba_1",
  "marcha_bomba_2",
  "marcha_bomba_3",
  "marcha_bomba_4",
  "marcha_bomba_5",
  "mantenimiento"
)

#Eliminar filas cuando hay mantenimiento

######### LOCF DE LAS BOMBAS Y ALIVIADERO
ebar_LOCF <- ebar_ %>%
  mutate(across(
    all_of(estado_columnas),
    ~ na.locf(., na.rm = FALSE)
  ))%>%
  filter(mantenimiento == 0)

########### Comprensión del funcionamiento de las bombas en función del nivel del agua##############

ebar_funcion <- ebar_LOCF %>%
  select(
    timestamp,
    nivel_agua_sh,
    marcha_bomba_1,
    marcha_bomba_2,
    marcha_bomba_3,
    marcha_bomba_4,
    marcha_bomba_5
  )

######## Gráfico Bomba 1

library(ggplot2)

ggplot(ebar_funcion, aes(x = nivel_agua_sh, y = marcha_bomba_1)) +
  geom_jitter(height = 0.05, alpha = 0.2) +
  labs(
    title = "Nivel del pozo vs estado de la bomba 1",
    x = "Nivel de agua (m)",
    y = "Estado bomba 1 (0=apagada, 1=encendida)"
  ) +
  theme_minimal()

########### Gráfico de nivel condicionado al estado ###################


#########Comparar todas las bombas#############

ebar_Entera <- ebar_funcion %>%
  pivot_longer(
    starts_with("marcha_bomba"),
    names_to = "bomba",
    values_to = "estado"
  )


ggplot(ebar_Entera, aes(x = nivel_agua_sh, y = estado)) +
  geom_jitter(height = 0.05, alpha = 0.15) +
  facet_wrap(~ bomba, ncol = 2) +
  labs(
    title = "Nivel del pozo vs activación de bombas",
    x = "Nivel de agua (m)",
    y = "Estado (0/1)"
  ) +
  theme_minimal()


#Diagrama de cajas

ggplot(ebar_Entera, aes(x = factor(estado), y = nivel_agua_sh)) +
  geom_boxplot() +
  facet_wrap(~ bomba, scales = "free_y") +
  labs(
    x = "Estado de la bomba",
    y = "Nivel de agua (m)"
  ) +
  theme_minimal()



###########DURACION DE BOMBEOS Y SOLAPAMIENTOS##########################

ebar_Larga <- ebar_LOCF %>%
  select(timestamp, nivel_agua_sh,
         starts_with("marcha_bomba")) %>%
  pivot_longer(
    starts_with("marcha_bomba"),
    names_to = "bomba",
    values_to = "estado"
  ) %>%
  arrange(bomba, timestamp)


#####Crear variables auxiliares###############


ebar_Larga <- ebar_Larga %>%
  group_by(bomba) %>%
  mutate(
    estado_prev = lag(estado),
    arranque = (estado == 1 & (estado_prev == 0 | is.na(estado_prev))),
    parada   = (estado == 0 & estado_prev == 1)
  ) %>%
  ungroup()

##### Asignar id a cada episodio

ebar_Larga <- ebar_Larga %>%
  group_by(bomba) %>%
  mutate(id_bombeo = cumsum(arranque)) %>%
  ungroup()

####### Calcular duracion de cada episodio ######################


bombeos <- ebar_Larga %>%
  filter(estado == 1) %>%
  group_by(bomba, id_bombeo) %>%
  summarise(
    inicio = min(timestamp),
    fin    = max(timestamp),
    duracion_min = as.numeric(difftime(fin, inicio, units = "mins")),
    nivel_medio  = mean(nivel_agua_sh, na.rm = TRUE),
    .groups = "drop"
  )

##### Datos sobre el tiempo total de funcionamiento ##########

bombeos %>%
  group_by(bomba) %>%
  summarise(
    n_episodios = n(),
    tiempo_total_min = sum(duracion_min),
    tiempo_medio_min = mean(duracion_min),
    duracion_mediana = median(duracion_min),
    duracion_max = max(duracion_min),
    .groups = "drop"
  ) %>%
  arrange(desc(tiempo_total_min))


############ Gráfico distribución de duraciones ################### 

# *El eje x es demasiado grande  no se observan bien las duraciones ya que muchas son muy cortas 
# por lo que se decide limitar el eje x a 200

ggplot(bombeos, aes(x = duracion_min)) +
  geom_histogram(bins = 40, fill = "steelblue", alpha = 0.7) +
  facet_wrap(~ bomba, scales = "free_y") +
  coord_cartesian(xlim = c(0, 300)) +
  labs(
    x = "Duración (minutos)",
    y = "Frecuencia"
  ) +
  theme_minimal()


############Boxplot de duraciones ######################

ggplot(bombeos, aes(x = bomba, y = duracion_min)) +
  geom_boxplot() +
  labs(
    title = "Duración de los bombeos por bomba",
    x = "Bomba",
    y = "Duración (min)"
  ) +
  theme_minimal()


############### Bombas en solapamiento ###################


ebar_solap <- ebar_LOCF %>%
  mutate(
    bombas_activas = marcha_bomba_1 +
      marcha_bomba_2 +
      marcha_bomba_3 +
      marcha_bomba_4 +
      marcha_bomba_5
  )

########## Distribución de bombas simultaneas ################


ggplot(ebar_solap, aes(x = bombas_activas)) +
  geom_bar(fill = "darkred") +
  labs(
    x = "Bombas activas",
    y = "Frecuencia"
  ) +
  theme_minimal()



################ DESBORDE ALIVIADERO #######################

#Al igual que con las bombas crearemos ids para monitorizar cuando y cuanto se estuvo aliviando

#Creamos arranques y paradas
ebar_desborde <- ebar_LOCF %>%
  arrange(timestamp) %>%
  mutate(
    desb_prev = lag(desborde_aliviadero),
    inicio_desborde = (desborde_aliviadero == 1 & (desb_prev == 0 | is.na(desb_prev))),
    fin_desborde    = (desborde_aliviadero == 0 & desb_prev == 1)
  )
# Crear ids 

ebar_desborde <- ebar_desborde %>%
  mutate(id_desborde = cumsum(inicio_desborde))

# Resumen de cada nivel del aliviadero

desbordes <- ebar_desborde %>%
  filter(desborde_aliviadero == 1) %>%
  group_by(id_desborde) %>%
  summarise(
    inicio = min(timestamp),
    fin = max(timestamp),
    duracion = as.numeric(difftime(fin, inicio, units = "mins")),
    nivel_medio = mean(nivel_agua_sh, na.rm = TRUE),
    nivel_max = max(nivel_agua_sh, na.rm = TRUE),
    bombas_max = max(
      marcha_bomba_1 +
        marcha_bomba_2 +
        marcha_bomba_3 +
        marcha_bomba_4 +
        marcha_bomba_5,
      na.rm = TRUE
    ),
    .groups = "drop"
  )

# Analizar que bombas están activas durante el aliviadero


# Combinación de bombas a la vez activas

ebar_combi <- ebar_desborde %>%
  mutate(
    combo_bombas = paste0(
      marcha_bomba_1,
      marcha_bomba_2,
      marcha_bomba_3,
      marcha_bomba_4,
      marcha_bomba_5
    )
  )

desbordes_combos <- ebar_combi %>%
  filter(desborde_aliviadero == 1) %>%
  group_by(id_desborde, combo_bombas) %>%
  summarise(n = n(), .groups = "drop") %>%
  group_by(id_desborde) %>%
  slice_max(n, n = 1) %>%
  ungroup()

#Unimos a desborde

desbordes <- desbordes %>%
  left_join(desbordes_combos, by = "id_desborde")

# Que combinación de bombas aparece más durante el desborde

desbordes %>%
  count(combo_bombas, sort = TRUE)


# Duración de las combinaciones de bombas por episodio de desborde

combo_tiempo <- ebar_desborde %>%
  filter(desborde_aliviadero == 1) %>%
  mutate(
    combo_bombas = paste0(
      marcha_bomba_1,
      marcha_bomba_2,
      marcha_bomba_3,
      marcha_bomba_4,
      marcha_bomba_5
    )
  ) %>%
  group_by(id_desborde) %>%
  arrange(timestamp, .by_group = TRUE) %>%
  mutate(
    dt = as.numeric(difftime(lead(timestamp), timestamp, units = "mins"))
  ) %>%
  mutate(
    dt = ifelse(is.na(dt) | dt < 0, 0, dt)
  ) %>%
  group_by(id_desborde, combo_bombas) %>%
  summarise(
    minutos_combo = sum(dt),
    .groups = "drop"
  ) %>%
  group_by(id_desborde) %>%
  slice_max(minutos_combo, n = 1, with_ties = FALSE) %>%
  ungroup()

# JOIN a desbordes

desbordes <- desbordes %>%
  left_join(
    combo_tiempo %>% select(id_desborde, minutos_combo),
    by = "id_desborde"
  )

# Tiempo total de funcionamiento por combinación durante los desbordes

desbordes %>%
  group_by(combo_bombas) %>%
  summarise(
    minutos_totales = sum(minutos_combo),
  ) %>%
  arrange(desc(minutos_totales))

#qué % del episodio domina una combinación

desbordes <- desbordes %>%
  mutate(
    porcentaje_combo = minutos_combo / duracion
  )

#AHORA MINUTOS REALES POR BOMBA DURANTE EL DESBORDE

desb_dt <- ebar_desborde %>%
  filter(desborde_aliviadero == 1) %>%
  group_by(id_desborde) %>%
  arrange(timestamp, .by_group = TRUE) %>%
  mutate(
    dt = as.numeric(difftime(lead(timestamp), timestamp, units = "mins")),
    dt = ifelse(is.na(dt) | dt < 0, 0, dt)
  ) %>%
  ungroup()

#Minutos por bomba (suma de dt cuando la bomba está a 1)

tiempo_bombas_desborde <- desb_dt %>%
  summarise(
    bomba1_min = sum(dt * marcha_bomba_1, na.rm = TRUE),
    bomba2_min = sum(dt * marcha_bomba_2, na.rm = TRUE),
    bomba3_min = sum(dt * marcha_bomba_3, na.rm = TRUE),
    bomba4_min = sum(dt * marcha_bomba_4, na.rm = TRUE),
    bomba5_min = sum(dt * marcha_bomba_5, na.rm = TRUE)
  )

tiempo_bombas_desborde

#Minutos de cada bomba por episodio de desborde

tiempo_bombas_por_id <- desb_dt %>%
  group_by(id_desborde) %>%
  summarise(
    bomba1_min = sum(dt * marcha_bomba_1, na.rm = TRUE),
    bomba2_min = sum(dt * marcha_bomba_2, na.rm = TRUE),
    bomba3_min = sum(dt * marcha_bomba_3, na.rm = TRUE),
    bomba4_min = sum(dt * marcha_bomba_4, na.rm = TRUE),
    bomba5_min = sum(dt * marcha_bomba_5, na.rm = TRUE),
    bomba_min_total = bomba1_min + bomba2_min + bomba3_min + bomba4_min + bomba5_min,
    .groups = "drop"
  )

################ GRÁFICOS DE DESBORDE ################

# 1. Frecuencia de combinaciones dominantes durante desborde

tabla_combos_desborde <- desbordes %>%
  count(combo_bombas, sort = TRUE)

ggplot(
  tabla_combos_desborde,
  aes(
    x = reorder(combo_bombas, n),
    y = n
  )
) +
  geom_col(fill = "steelblue") +
  coord_flip() +
  theme_minimal() +
  labs(
    x = "Combinación de bombas",
    y = "Número de episodios"
  )


# 2. Minutos acumulados por combinación dominante durante desborde

tabla_minutos_combos <- desbordes %>%
  group_by(combo_bombas) %>%
  summarise(
    minutos_totales = sum(minutos_combo, na.rm = TRUE),
    .groups = "drop"
  ) %>%
  arrange(desc(minutos_totales))

ggplot(
  tabla_minutos_combos,
  aes(
    x = reorder(combo_bombas, minutos_totales),
    y = minutos_totales
  )
) +
  geom_col(fill = "darkorange") +
  coord_flip() +
  theme_minimal() +
  labs(
    x = "Combinación de bombas",
    y = "Minutos acumulados"
  )

# 3. Tiempo de funcionamiento de cada bomba durante desbordes

tabla_bombas_desborde <- tiempo_bombas_desborde %>%
  pivot_longer(
    cols = everything(),
    names_to = "bomba",
    values_to = "minutos"
  ) %>%
  mutate(
    bomba = recode(
      bomba,
      "bomba1_min" = "Bomba 1",
      "bomba2_min" = "Bomba 2",
      "bomba3_min" = "Bomba 3",
      "bomba4_min" = "Bomba 4",
      "bomba5_min" = "Bomba 5"
    )
  ) %>%
  arrange(desc(minutos))

ggplot(
  tabla_bombas_desborde,
  aes(
    x = reorder(bomba, minutos),
    y = minutos
  )
) +
  geom_col(fill = "darkred") +
  coord_flip() +
  theme_minimal() +
  labs(
    x = "Bomba",
    y = "Minutos acumulados"
  )

#Ranking de bombas 

tiempo_bombas_desborde %>%
  pivot_longer(everything(), names_to = "bomba", values_to = "minutos") %>%
  arrange(desc(minutos))


# Análisis de periodos sin desborde

# Identificación de episodios sin desborde

#Crearemos ids de no desborde igual que con desborde para tratarlo como eventos y no como filas


ebar_no_desborde <- ebar_LOCF %>%
  mutate(
    no_desb = (desborde_aliviadero == 0),
    no_desb_prev = lag(no_desb),
    inicio_no_desb = (no_desb == TRUE & (no_desb_prev == FALSE | is.na(no_desb_prev))),
    fin_no_desb    = (no_desb == FALSE & no_desb_prev == TRUE),
    id_no_desb = cumsum(inicio_no_desb)
  )

#Resumen por episodio de no-desborde

no_desbordes <- ebar_no_desborde %>%
  filter(no_desb == TRUE) %>%
  group_by(id_no_desb) %>%
  summarise(
    inicio = min(timestamp),
    fin = max(timestamp),
    duracion = as.numeric(difftime(fin, inicio, units = "mins")),
    nivel_medio = mean(nivel_agua_sh, na.rm = TRUE),
    nivel_max = max(nivel_agua_sh, na.rm = TRUE),
    bombas_max = max(
      marcha_bomba_1 +
        marcha_bomba_2 +
        marcha_bomba_3 +
        marcha_bomba_4 +
        marcha_bomba_5,
      na.rm = TRUE
    ),
    .groups = "drop"
  ) %>%
  arrange(inicio)

#Crear combinación de bombas por fila
ebar_n0_combi <- ebar_no_desborde %>%
  mutate(
    combo_bombas = paste0(
      marcha_bomba_1,
      marcha_bomba_2,
      marcha_bomba_3,
      marcha_bomba_4,
      marcha_bomba_5
    )
  )

#Elegir la combinación que más “tiempo” aparece dentro de cada episodio

no_desbordes_combos <- ebar_n0_combi %>%
  filter(no_desb == TRUE) %>%
  group_by(id_no_desb, combo_bombas) %>%
  summarise(n = n(), .groups = "drop") %>%
  group_by(id_no_desb) %>%
  slice_max(n, n = 1, with_ties = FALSE) %>%
  ungroup()


#Unir al resumen de episodios

no_desbordes <- no_desbordes %>%
  left_join(no_desbordes_combos, by = "id_no_desb")

#COMPARAR DESBORDES VS NO-DESBORDES


# Top combinaciones dominantes en no-desborde

no_desbordes %>%
  count(combo_bombas, sort = TRUE)

#Top combinaciones dominantes en desborde (Ya aparece arriba)
desbordes %>%
  count(combo_bombas, sort = TRUE)


# TABLA COMPARATIVA DE PROPORCIONES
#Frecuencia relativa de cada combinacion en desborde o no
# Siendo n el número de episodios de cada combinacion

freq_no_desb <- no_desbordes %>%
  count(combo_bombas) %>%
  mutate(freq_rel_no_desb = n / sum(n)) %>%
  select(combo_bombas, freq_rel_no_desb)

freq_desb <- desbordes %>%
  count(combo_bombas) %>%
  mutate(freq_rel_desb = n / sum(n)) %>%
  select(combo_bombas, freq_rel_desb)

comparativa_combos <- full_join(freq_no_desb, freq_desb, by = "combo_bombas") %>%
  replace_na(list(freq_rel_no_desb = 0, freq_desb = 0)) %>%
  arrange(desc(freq_rel_desb))

comparativa_combos

comparativa_combos %>%
  pivot_longer(
    cols = c(freq_rel_no_desb, freq_rel_desb),
    names_to = "tipo",
    values_to = "frecuencia"
  ) %>%
  
  ggplot(
    aes(
      x = reorder(combo_bombas, frecuencia),
      y = frecuencia,
      fill = tipo
    )
  )+
  geom_col(position = "dodge")+
  coord_flip()+
  theme_minimal()



# MÉTRICAS DE LA COMBINACIÓN DE BOMBAS

# DESBORDES
desbordes %>%
  group_by(combo_bombas) %>%
  summarise(
    n_episodios = n(),
    duracion_mediana = median(duracion,na.rm = TRUE),
    duracion_media   = mean(duracion, na.rm = TRUE),
    nivel_medio_media   = mean(nivel_medio,na.rm = TRUE),
    nivel_medio_mediana = median(nivel_medio,na.rm = TRUE),
    nivel_max_mediana   = median(nivel_max,na.rm = TRUE),
    nivel_max_media     = mean(nivel_max,na.rm = TRUE),
    bombas_max_mediana  = median(bombas_max, na.rm = TRUE),
    bombas_max_media    = mean(bombas_max, na.rm = TRUE),
    .groups = "drop"
  ) %>%
  arrange(desc(n_episodios))

#NO-DESBORDES

resumen_no_por_combo <- no_desbordes %>%
  group_by(combo_bombas) %>%
  summarise(
    n_episodios = n(),
    duracion_mediana = median(duracion, na.rm = TRUE),
    duracion_media   = mean(duracion, na.rm = TRUE),
    nivel_medio_mediana = median(nivel_medio, na.rm = TRUE),
    nivel_medio_media   = mean(nivel_medio, na.rm = TRUE),
    nivel_max_mediana   = median(nivel_max, na.rm = TRUE),
    nivel_max_media     = mean(nivel_max, na.rm = TRUE),
    bombas_max_mediana  = median(bombas_max, na.rm = TRUE),
    bombas_max_media    = mean(bombas_max, na.rm = TRUE),
    .groups = "drop"
  ) %>%
  arrange(desc(n_episodios))
resumen_no_por_combo


#Intentar averiguar si el desborde se activa porque el sistema “llega tarde”
#(nivel ya muy alto) o porque hay un umbral claro que lo dispara

#Nos quedamos con el instante antes al desborde

inicio_desbordes <- ebar_desborde %>%
  filter(inicio_desborde) %>%
  select(id_desborde, timestamp)

#Nos quedamos con la fila anterior al inicio del desborde

antes_desborde <- inicio_desbordes %>%
  left_join(
    ebar_desborde %>%
      mutate(timestamp = lead(timestamp)) %>%   # alineamos fila previa
      select(timestamp, nivel_agua_sh),
    by = "timestamp"
  )

#Estado de las bombas antes del desborde

bombas_inicio_desborde <- ebar_desborde %>%
  filter(inicio_desborde) %>%
  select(
    id_desborde,
    starts_with("marcha_bomba")
  ) %>%
  mutate(
    bombas_activas_inicio =
      marcha_bomba_1 + marcha_bomba_2 + marcha_bomba_3 +
      marcha_bomba_4 + marcha_bomba_5,
    combo_inicio = paste0(
      marcha_bomba_1,
      marcha_bomba_2,
      marcha_bomba_3,
      marcha_bomba_4,
      marcha_bomba_5
    )
  )

table(bombas_inicio_desborde$bombas_activas_inicio)

bombas_inicio_desborde %>%
  count(combo_inicio, sort = TRUE)

analisis_inicio_desborde <- antes_desborde %>%
  left_join(bombas_inicio_desborde, by = "id_desborde")

summary(antes_desborde$nivel_agua_sh)

##mirar a ver el max=3.559 que es demasiado alto!!!


boxplot(nivel_agua_sh ~ bombas_activas_inicio, data = analisis_inicio_desborde)



##BUSCAR EVENTOS CUANDO HAY NIVEL MAYOR DE 2.007 Y NO ESTÁ MARCANDO DESBORDE PORQUE DEBERÍA 


umbral_alivio <- 2.007

posibles_fallos <- ebar_LOCF%>%
  filter(nivel_agua_sh > umbral_alivio,
         desborde_aliviadero != 1)

nrow(posibles_fallos)
summary(posibles_fallos$nivel_agua_sh)

ggplot(
  antes_desborde,
  aes(x = nivel_agua_sh)
)+
  geom_histogram(
    bins = 20
  )+
  theme_minimal()+
  labs(
    title = "Nivel del pozo inmediatamente antes del desborde",
    x = "Nivel de agua (m)",
    y = "Frecuencia"
  )

###Mayor altura sin aliviar 3,584 metros pero no es justo un instante antes de empezar a aliviar
#Esto aumenta el fallo de la estacion en la toma de datos

posibles_fallos %>%
  select(timestamp, nivel_agua_sh, desborde_aliviadero) %>%
  arrange(timestamp) %>%
  head(20)
