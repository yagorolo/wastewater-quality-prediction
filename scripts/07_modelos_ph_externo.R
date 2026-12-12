# Modelos predictivos de pH

#Primero ver correlaciones

cor_ph <- cor(
  dataset_modelo_25 %>%
    select(where(is.numeric)),
  use = "complete.obs"
)

sort(cor_ph[,"p_h_mean"], decreasing = TRUE)

#repetimos lags para ver si encontramos algo 

corr_ph_lag <- data.frame()

for(i in 0:18){
  
  temp <- dataset_modelo_25 %>%
    arrange(t10) %>%
    mutate(
      marea_lag = lag(marea_mean, i)
    )
  
  corr <- cor(
    temp$p_h_mean,
    temp$marea_lag,
    use = "complete.obs"
  )
  
  corr_ph_lag <- rbind(
    corr_ph_lag,
    data.frame(
      lag_min = i * 10,
      correlacion = corr
    )
  )
}

corr_ph_lag

#gráfico

ggplot(corr_ph_lag,
       aes(x = lag_min,
           y = correlacion)) +
  geom_line() +
  geom_point(size = 2) +
  labs(
    title = "Correlación pH–marea según retardo",
    x = "Retardo marea (min)",
    y = "Correlación"
  ) +
  theme_minimal()

# A 90 min la correlacion entre marea y ph es máxima 

dataset_ph <- dataset_modelo_25 %>%
  arrange(t10) %>%
  mutate(
    marea_lag90 = lag(marea_mean, 9)
  )

#Misma diferenciacion de 4m para distinguir valores

resumen_ph <- dataset_ph %>%
  mutate(
    marea_lag90_alta = ifelse(
      marea_lag90 >= 4,
      "≥4m",
      "<4m"
    )
  ) %>%
  group_by(marea_lag90_alta) %>%
  summarise(
    n = n(),
    ph_medio = mean(p_h_mean, na.rm = TRUE),
    ph_mediano = median(p_h_mean, na.rm = TRUE),
    ph_min = min(p_h_mean, na.rm = TRUE),
    ph_max = max(p_h_mean, na.rm = TRUE)
  )

resumen_ph


ggplot(
  dataset_ph,
  aes(marea_lag90, p_h_mean)
)+
  geom_point(alpha = .15)+
  geom_smooth()+
  theme_minimal()


#############################################
# 2. MODELOS PH EXTERNO
#############################################

#############################################
# 2.1 DATASET PARA PH EXTERNO
#############################################

data_ph_ext <- dataset_modelo_25 %>%
  arrange(t10) %>%
  mutate(
    marea_lag90 = lag(marea_mean, 9)
  ) %>%
  select(
    t10,
    p_h_mean,
    marea_lag90,
    nivel_agua_medio,
    bombas_activas,
    desborde,
    lluvia_10m,
    precip_3h,
    precip_6h
  ) %>%
  drop_na()

split_ph_ext <- split_temporal(data_ph_ext)

train_ph_ext <- split_ph_ext$train
test_ph_ext  <- split_ph_ext$test


#############################################
# 2.2 REGRESIÓN LINEAL PH EXTERNO
#############################################

lm_ph_ext <- lm(
  p_h_mean ~
    marea_lag90 +
    nivel_agua_medio +
    bombas_activas +
    desborde +
    lluvia_10m +
    precip_3h +
    precip_6h,
  data = train_ph_ext
)

summary(lm_ph_ext)

pred_train_lm_ph_ext <- predict(lm_ph_ext, train_ph_ext)
pred_test_lm_ph_ext  <- predict(lm_ph_ext, test_ph_ext)

metricas_lm_ph_ext <- bind_rows(
  Entrenamiento = metricas(train_ph_ext$p_h_mean, pred_train_lm_ph_ext),
  Validacion = metricas(test_ph_ext$p_h_mean, pred_test_lm_ph_ext),
  .id = "Conjunto"
)

metricas_lm_ph_ext


#############################################
# 2.3 RANDOM FOREST PH EXTERNO
#############################################

set.seed(123)

rf_ph_ext <- randomForest(
  p_h_mean ~ . - t10,
  data = train_ph_ext,
  ntree = 500,
  mtry = 2,
  importance = TRUE
)

print(rf_ph_ext)

pred_train_rf_ph_ext <- predict(rf_ph_ext, train_ph_ext)
pred_test_rf_ph_ext  <- predict(rf_ph_ext, test_ph_ext)

metricas_rf_ph_ext <- bind_rows(
  Entrenamiento = metricas(train_ph_ext$p_h_mean, pred_train_rf_ph_ext),
  Validacion = metricas(test_ph_ext$p_h_mean, pred_test_rf_ph_ext),
  .id = "Conjunto"
)

metricas_rf_ph_ext

resultados_rf_ph_ext <- data.frame(
  t10 = test_ph_ext$t10,
  real = test_ph_ext$p_h_mean,
  predicho = pred_test_rf_ph_ext
)

ggplot(resultados_rf_ph_ext, aes(x = real, y = predicho)) +
  geom_point(alpha = 0.4) +
  geom_abline(slope = 1, intercept = 0, color = "red") +
  theme_minimal() +
  labs(
    title = "Random Forest: pH real vs predicho",
    x = "pH real",
    y = "pH predicho"
  )

ggplot(resultados_rf_ph_ext, aes(x = t10)) +
  geom_line(aes(y = real, color = "Real")) +
  geom_line(aes(y = predicho, color = "Predicha")) +
  coord_cartesian(ylim = c(6.5, 9)) +
  theme_minimal() +
  labs(
    title = "Random Forest: evolución temporal del pH",
    x = "Tiempo",
    y = "pH",
    color = ""
  )

varImpPlot(rf_ph_ext)


#############################################
# 2.4 MARS PH EXTERNO
#############################################

mars_ph_ext <- earth(
  p_h_mean ~
    marea_lag90 +
    nivel_agua_medio +
    bombas_activas +
    desborde +
    lluvia_10m +
    precip_3h +
    precip_6h,
  data = train_ph_ext,
  degree = 2,
  nprune = 30
)

summary(mars_ph_ext)
evimp(mars_ph_ext)
plotmo(mars_ph_ext)

pred_train_mars_ph_ext <- as.numeric(predict(mars_ph_ext, train_ph_ext))
pred_test_mars_ph_ext  <- as.numeric(predict(mars_ph_ext, test_ph_ext))

metricas_mars_ph_ext <- bind_rows(
  Entrenamiento = metricas(train_ph_ext$p_h_mean, pred_train_mars_ph_ext),
  Validacion = metricas(test_ph_ext$p_h_mean, pred_test_mars_ph_ext),
  .id = "Conjunto"
)

metricas_mars_ph_ext

resultados_mars_ph_ext <- data.frame(
  t10 = test_ph_ext$t10,
  real = test_ph_ext$p_h_mean,
  predicho = pred_test_mars_ph_ext
)

ggplot(resultados_mars_ph_ext, aes(x = real, y = predicho)) +
  geom_point(alpha = 0.4) +
  geom_abline(slope = 1, intercept = 0, color = "red") +
  theme_minimal() +
  labs(
    title = "MARS: pH real vs predicho",
    x = "pH real",
    y = "pH predicho"
  )

ggplot(resultados_mars_ph_ext, aes(x = t10)) +
  geom_line(aes(y = real, color = "Real")) +
  geom_line(aes(y = predicho, color = "Predicha")) +
  coord_cartesian(ylim = c(6.5, 9)) +
  theme_minimal() +
  labs(
    title = "MARS: evolución temporal del pH",
    x = "Tiempo",
    y = "pH",
    color = ""
  )


#############################################
# 2.5 XGBOOST PH EXTERNO
#############################################

x_train_ph_ext <- train_ph_ext %>%
  select(-t10, -p_h_mean) %>%
  as.matrix()

y_train_ph_ext <- train_ph_ext$p_h_mean

x_test_ph_ext <- test_ph_ext %>%
  select(-t10, -p_h_mean) %>%
  as.matrix()

y_test_ph_ext <- test_ph_ext$p_h_mean

dtrain_ph_ext <- xgb.DMatrix(data = x_train_ph_ext, label = y_train_ph_ext)
dtest_ph_ext  <- xgb.DMatrix(data = x_test_ph_ext, label = y_test_ph_ext)

params_ph_ext <- list(
  objective = "reg:squarederror",
  max_depth = 3,
  eta = 0.05,
  subsample = 0.8,
  colsample_bytree = 0.8
)

set.seed(123)

xgb_ph_ext <- xgb.train(
  params = params_ph_ext,
  data = dtrain_ph_ext,
  nrounds = 300,
  evals = list(
    train = dtrain_ph_ext,
    test = dtest_ph_ext
  ),
  verbose = 0
)

pred_train_xgb_ph_ext <- predict(xgb_ph_ext, dtrain_ph_ext)
pred_test_xgb_ph_ext  <- predict(xgb_ph_ext, dtest_ph_ext)

metricas_xgb_ph_ext <- bind_rows(
  Entrenamiento = metricas(y_train_ph_ext, pred_train_xgb_ph_ext),
  Validacion = metricas(y_test_ph_ext, pred_test_xgb_ph_ext),
  .id = "Conjunto"
)

metricas_xgb_ph_ext

resultados_xgb_ph_ext <- data.frame(
  t10 = test_ph_ext$t10,
  real = y_test_ph_ext,
  predicho = pred_test_xgb_ph_ext
)

ggplot(resultados_xgb_ph_ext, aes(x = real, y = predicho)) +
  geom_point(alpha = 0.4) +
  geom_abline(slope = 1, intercept = 0, color = "red") +
  theme_minimal() +
  labs(
    title = "XGBoost: pH real vs predicho",
    x = "pH real",
    y = "pH predicho"
  )

ggplot(resultados_xgb_ph_ext, aes(x = t10)) +
  geom_line(aes(y = real, color = "Real")) +
  geom_line(aes(y = predicho, color = "Predicha")) +
  coord_cartesian(ylim = c(6.5, 9)) +
  theme_minimal() +
  labs(
    title = "XGBoost: evolución temporal del pH",
    x = "Tiempo",
    y = "pH",
    color = ""
  )

importancia_xgb_ph_ext <- xgb.importance(
  feature_names = colnames(x_train_ph_ext),
  model = xgb_ph_ext
)

importancia_xgb_ph_ext
xgb.plot.importance(importancia_xgb_ph_ext)


#############################################
# 2.6 COMPARACIÓN MODELOS PH EXTERNO
#############################################
comparacion_scatter_ph <- bind_rows(
  resultados_mars_ph_ext %>%
    mutate(modelo = "MARS"),
  
  resultados_rf_ph_ext %>%
    mutate(modelo = "Random Forest"),
  
  resultados_xgb_ph_ext %>%
    mutate(modelo = "XGBoost")
)

ggplot(comparacion_scatter_ph,
       aes(x = real, y = predicho)) +
  
  geom_point(alpha = 0.4, size = 1) +
  
  geom_abline(
    slope = 1,
    intercept = 0,
    colour = "red"
  ) +
  
  facet_wrap(~ modelo, ncol = 1) +
  
  theme_minimal() +
  
  labs(
    title = "Comparación entre valores reales y predichos de pH",
    x = "pH real",
    y = "pH predicho"
  )



comparacion_ph_ext <- data.frame(
  Modelo = c(
    "Regresión lineal",
    "Random Forest",
    "MARS",
    "XGBoost"
  ),
  R2 = c(
    metricas_lm_ph_ext$R2[2],
    metricas_rf_ph_ext$R2[2],
    metricas_mars_ph_ext$R2[2],
    metricas_xgb_ph_ext$R2[2]
  ),
  RMSE = c(
    metricas_lm_ph_ext$RMSE[2],
    metricas_rf_ph_ext$RMSE[2],
    metricas_mars_ph_ext$RMSE[2],
    metricas_xgb_ph_ext$RMSE[2]
  ),
  MAE = c(
    metricas_lm_ph_ext$MAE[2],
    metricas_rf_ph_ext$MAE[2],
    metricas_mars_ph_ext$MAE[2],
    metricas_xgb_ph_ext$MAE[2]
  )
)

comparacion_ph_ext

comparacion_ph_ext_long <- comparacion_ph_ext %>%
  pivot_longer(
    cols = c(R2, RMSE, MAE),
    names_to = "metrica",
    values_to = "valor"
  )

ggplot(comparacion_ph_ext_long,
       aes(x = Modelo, y = valor, fill = Modelo)) +
  geom_col(width = 0.7) +
  facet_wrap(~ metrica, scales = "free_y") +
  geom_text(
    aes(label = round(valor, 3)),
    vjust = -0.4,
    size = 4
  ) +
  theme_minimal() +
  labs(
    title = "Comparación de modelos predictivos de pH con variables externas",
    x = "",
    y = ""
  ) +
  theme(
    legend.position = "none",
    axis.text.x = element_text(angle = 20, hjust = 1),
    strip.text = element_text(face = "bold", size = 12)
  )


#############################################
# 2.7 COMPARACIÓN TEMPORAL PH EXTERNO
#############################################

comparacion_temporal_ph_ext <- data.frame(
  t10 = test_ph_ext$t10,
  Real = test_ph_ext$p_h_mean,
  Random_Forest = pred_test_rf_ph_ext,
  MARS = pred_test_mars_ph_ext,
  XGBoost = pred_test_xgb_ph_ext
)

comparacion_temporal_ph_ext_long <- comparacion_temporal_ph_ext %>%
  pivot_longer(
    cols = c(Random_Forest, MARS, XGBoost),
    names_to = "modelo",
    values_to = "prediccion"
  )

ggplot(comparacion_temporal_ph_ext_long,
       aes(x = t10)) +
  geom_line(aes(y = Real), color = "black", linewidth = 0.7) +
  geom_line(aes(y = prediccion), color = "red", linewidth = 0.6) +
  facet_wrap(~ modelo, ncol = 1) +
  theme_minimal() +
  coord_cartesian(ylim = c(6.5, 9)) +
  labs(
    title = "Comparación temporal entre pH real y predicho con variables externas",
    x = "Tiempo",
    y = "pH"
  )


# Parece claro que no se puede explicar el ph con valores externos como marea
#nivel o bombas o precipitacion,Conociendo que el ph depende de otros parámetros fisicoquímicos 
#medidos por la sonda, especialmente ORP y conductividad.




