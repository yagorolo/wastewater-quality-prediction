############## EMPEZAMOS CON LOS MODELOS PREDICTIVOS: RANDOM FOREST, MARS################

dataset_modelo_25 <- dataset_modelo_25 %>%
  arrange(t10) %>%
  mutate(
    
    conductividad_lag10=
      lag(conductividad_mean,1),
    
    conductividad_lag20=
      lag(conductividad_mean,2),
    
    conductividad_lag30=
      lag(conductividad_mean,3),
    
    conductividad_lag60=
      lag(conductividad_mean,6),
    
    nivel_lag10=
      lag(nivel_agua_medio,1),
    
    nivel_lag30=
      lag(nivel_agua_medio,3)
  )

#############################################
# 0. LIBRERÍAS Y FUNCIONES COMUNES
#############################################

library(dplyr)
library(tidyr)
library(ggplot2)
library(randomForest)
library(earth)
library(plotmo)
library(xgboost)

metricas <- function(real, pred) {
  data.frame(
    RMSE = sqrt(mean((real - pred)^2)),
    MAE = mean(abs(real - pred)),
    R2 = cor(real, pred)^2
  )
}

split_temporal <- function(data, prop = 0.8) {
  n <- nrow(data)
  corte <- floor(prop * n)
  
  list(
    train = data[1:corte, ],
    test = data[(corte + 1):n, ]
  )
}


#############################################
# 1. DATASET PARA MODELOS DE CONDUCTIVIDAD
#############################################

data_cond <- dataset_modelo_25 %>%
  arrange(t10) %>%
  select(
    t10,
    conductividad_mean,
    marea_lag140,
    nivel_agua_medio,
    bombas_activas,
    desborde,
    lluvia_10m,
    precip_3h,
    precip_6h
  ) %>%
  drop_na()

split_cond <- split_temporal(data_cond)

train_cond <- split_cond$train
test_cond  <- split_cond$test


#############################################
# 2. REGRESIÓN LINEAL
#############################################

lm_cond <- lm(
  conductividad_mean ~
    marea_lag140 +
    nivel_agua_medio +
    bombas_activas +
    desborde,
  data = train_cond
)

summary(lm_cond)

pred_train_lm_cond <- predict(lm_cond, train_cond)
pred_test_lm_cond  <- predict(lm_cond, test_cond)

metricas_lm_cond <- bind_rows(
  Entrenamiento = metricas(train_cond$conductividad_mean, pred_train_lm_cond),
  Validacion = metricas(test_cond$conductividad_mean, pred_test_lm_cond),
  .id = "Conjunto"
)

metricas_lm_cond


#############################################
# 3. RANDOM FOREST
#############################################

set.seed(123)

rf_cond <- randomForest(
  conductividad_mean ~ . - t10,
  data = train_cond,
  ntree = 500,
  mtry = 2,
  importance = TRUE
)

print(rf_cond)

pred_train_rf_cond <- predict(rf_cond, train_cond)
pred_test_rf_cond  <- predict(rf_cond, test_cond)

metricas_rf_cond <- bind_rows(
  Entrenamiento = metricas(train_cond$conductividad_mean, pred_train_rf_cond),
  Validacion = metricas(test_cond$conductividad_mean, pred_test_rf_cond),
  .id = "Conjunto"
)

metricas_rf_cond

resultados_rf_cond <- data.frame(
  t10 = test_cond$t10,
  real = test_cond$conductividad_mean,
  predicho = pred_test_rf_cond
)

ggplot(resultados_rf_cond, aes(x = real, y = predicho)) +
  geom_point(alpha = 0.4) +
  geom_abline(slope = 1, intercept = 0, color = "red") +
  theme_minimal() +
  labs(
    x = "Conductividad real",
    y = "Conductividad predicha"
  )

ggplot(resultados_rf_cond, aes(x = t10)) +
  geom_line(aes(y = real, color = "Real"), linewidth = 0.6) +
  geom_line(aes(y = predicho, color = "Predicha"), linewidth = 0.6) +
  scale_color_manual(
    values = c("Real" = "black",
               "Predicha" = "red")
  ) +
  theme_minimal() +
  labs(
    x = "Tiempo",
    y = "Conductividad",
    color = ""
  ) +
  theme(
    legend.position = "top"
  )

varImpPlot(rf_cond)


#############################################
# 4. ANÁLISIS DE RESIDUOS EN INTRUSIONES
#############################################

residuos_rf_cond <- data.frame(
  real = test_cond$conductividad_mean,
  pred = pred_test_rf_cond
) %>%
  mutate(
    error = real - pred,
    tipo = ifelse(real > 5, "Intrusión", "Normal")
  )

resumen_residuos_rf_cond <- residuos_rf_cond %>%
  group_by(tipo) %>%
  summarise(
    n = n(),
    MAE = mean(abs(error)),
    RMSE = sqrt(mean(error^2)),
    sesgo = mean(error),
    .groups = "drop"
  )

resumen_residuos_rf_cond

ggplot(residuos_rf_cond, aes(x = real, y = error, color = tipo)) +
  geom_hline(yintercept = 0, linetype = 2) +
  geom_point(alpha = 0.5) +
  theme_minimal() +
  labs(
    title = "Random Forest: errores según conductividad",
    x = "Conductividad real",
    y = "Error real - predicho",
    color = ""
  )


#############################################
# 5. MARS
#############################################

mars_cond <- earth(
  conductividad_mean ~
    marea_lag140 +
    nivel_agua_medio +
    bombas_activas +
    desborde +
    lluvia_10m +
    precip_3h +
    precip_6h,
  data = train_cond,
  degree = 2,
  nprune = 30
)

summary(mars_cond)
evimp(mars_cond)
plotmo(mars_cond)

pred_train_mars_cond <- as.numeric(predict(mars_cond, train_cond))
pred_test_mars_cond  <- as.numeric(predict(mars_cond, test_cond))

metricas_mars_cond <- bind_rows(
  Entrenamiento = metricas(train_cond$conductividad_mean, pred_train_mars_cond),
  Validacion = metricas(test_cond$conductividad_mean, pred_test_mars_cond),
  .id = "Conjunto"
)

metricas_mars_cond

resultados_mars_cond <- data.frame(
  t10 = test_cond$t10,
  real = test_cond$conductividad_mean,
  predicho = pred_test_mars_cond
)

ggplot(resultados_mars_cond, aes(x = real, y = predicho)) +
  geom_point(alpha = 0.4) +
  geom_abline(slope = 1, intercept = 0, color = "red") +
  theme_minimal() +
  labs(
    x = "Conductividad real",
    y = "Conductividad predicha"
  )

ggplot(resultados_mars_cond, aes(x = t10)) +
  geom_line(aes(y = real, color = "Real")) +
  geom_line(aes(y = predicho, color = "Predicha")) +
  theme_minimal() +
  labs(
    x = "Tiempo",
    y = "Conductividad",
    color = ""
  )


#############################################
# 6. XGBOOST
#############################################

x_train_cond <- train_cond %>%
  select(-t10, -conductividad_mean) %>%
  as.matrix()

y_train_cond <- train_cond$conductividad_mean

x_test_cond <- test_cond %>%
  select(-t10, -conductividad_mean) %>%
  as.matrix()

y_test_cond <- test_cond$conductividad_mean

dtrain_cond <- xgb.DMatrix(data = x_train_cond, label = y_train_cond)
dtest_cond  <- xgb.DMatrix(data = x_test_cond, label = y_test_cond)

params_cond <- list(
  objective = "reg:squarederror",
  max_depth = 3,
  eta = 0.05,
  subsample = 0.8,
  colsample_bytree = 0.8
)

set.seed(123)

xgb_cond <- xgb.train(
  params = params_cond,
  data = dtrain_cond,
  nrounds = 300,
  evals = list(
    train = dtrain_cond,
    test = dtest_cond
  ),
  verbose = 0
)

pred_train_xgb_cond <- predict(xgb_cond, dtrain_cond)
pred_test_xgb_cond  <- predict(xgb_cond, dtest_cond)

metricas_xgb_cond <- bind_rows(
  Entrenamiento = metricas(y_train_cond, pred_train_xgb_cond),
  Validacion = metricas(y_test_cond, pred_test_xgb_cond),
  .id = "Conjunto"
)

metricas_xgb_cond

resultados_xgb_cond <- data.frame(
  t10 = test_cond$t10,
  real = y_test_cond,
  predicho = pred_test_xgb_cond
)

ggplot(resultados_xgb_cond, aes(x = real, y = predicho)) +
  geom_point(alpha = 0.4) +
  geom_abline(slope = 1, intercept = 0, color = "red") +
  theme_minimal() +
  labs(
    x = "Conductividad real",
    y = "Conductividad predicha"
  )

ggplot(resultados_xgb_cond, aes(x = t10)) +
  geom_line(aes(y = real, color = "Real")) +
  geom_line(aes(y = predicho, color = "Predicha")) +
  theme_minimal() +
  labs(
    x = "Tiempo",
    y = "Conductividad",
    color = ""
  )

importancia_xgb_cond <- xgb.importance(
  feature_names = colnames(x_train_cond),
  model = xgb_cond
)

importancia_xgb_cond
xgb.plot.importance(importancia_xgb_cond)


#############################################
# 7. COMPARACIÓN FINAL DE MODELOS
#############################################

comparacion_cond <- data.frame(
  Modelo = c(
    "Regresión lineal",
    "Random Forest",
    "MARS",
    "XGBoost"
  ),
  R2 = c(
    metricas_lm_cond$R2[2],
    metricas_rf_cond$R2[2],
    metricas_mars_cond$R2[2],
    metricas_xgb_cond$R2[2]
  ),
  RMSE = c(
    metricas_lm_cond$RMSE[2],
    metricas_rf_cond$RMSE[2],
    metricas_mars_cond$RMSE[2],
    metricas_xgb_cond$RMSE[2]
  ),
  MAE = c(
    metricas_lm_cond$MAE[2],
    metricas_rf_cond$MAE[2],
    metricas_mars_cond$MAE[2],
    metricas_xgb_cond$MAE[2]
  )
)

comparacion_cond

comparacion_cond_long <- comparacion_cond %>%
  pivot_longer(
    cols = c(R2, RMSE, MAE),
    names_to = "metrica",
    values_to = "valor"
  )

ggplot(comparacion_cond_long,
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
    title = "Comparación de modelos predictivos de conductividad",
    x = "",
    y = ""
  ) +
  theme(
    legend.position = "none",
    axis.text.x = element_text(angle = 20, hjust = 1),
    strip.text = element_text(face = "bold", size = 12)
  )

comparacion_real_pred_cond <- bind_rows(
  resultados_rf_cond %>%
    mutate(modelo = "Random Forest"),
  
  resultados_mars_cond %>%
    mutate(modelo = "MARS"),
  
  resultados_xgb_cond %>%
    mutate(modelo = "XGBoost")
)

ggplot(comparacion_real_pred_cond,
       aes(x = real, y = predicho)) +
  
  geom_point(alpha = 0.4) +
  
  geom_abline(
    slope = 1,
    intercept = 0,
    color = "red"
  ) +
  
  facet_wrap(~ modelo, ncol = 1) +
  
  theme_minimal() +
  
  labs(
    title = "Comparación entre conductividad real y predicha",
    x = "Conductividad real",
    y = "Conductividad predicha"
  )

#############################################
# 8. COMPARACIÓN TEMPORAL DE PREDICCIONES
#############################################

comparacion_temporal_cond <- data.frame(
  t10 = test_cond$t10,
  Real = test_cond$conductividad_mean,
  Random_Forest = pred_test_rf_cond,
  MARS = pred_test_mars_cond,
  XGBoost = pred_test_xgb_cond
)

comparacion_temporal_cond_long <- comparacion_temporal_cond %>%
  pivot_longer(
    cols = c(Random_Forest, MARS, XGBoost),
    names_to = "modelo",
    values_to = "prediccion"
  )

ggplot(comparacion_temporal_cond_long,
       aes(x = t10)) +
  geom_line(aes(y = Real), color = "black", linewidth = 0.7) +
  geom_line(aes(y = prediccion), color = "red", linewidth = 0.6) +
  facet_wrap(~ modelo, ncol = 1) +
  theme_minimal() +
  labs(
    title = "Comparación temporal entre valores reales y predichos",
    x = "Tiempo",
    y = "Conductividad"
  )

