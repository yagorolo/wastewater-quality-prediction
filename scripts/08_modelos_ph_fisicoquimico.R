#############################################
# 3. MODELOS PH QUÍMICO
#############################################

#############################################
# 3.1 DATASET PARA PH QUÍMICO
#############################################

data_ph_q <- dataset_modelo_25 %>%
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
    precip_6h,
    conductividad_mean,
    temperatura_mean,
    turbidez_mean,
    orp_mean,
    concentracion_rdo_mean
  ) %>%
  drop_na()

split_ph_q <- split_temporal(data_ph_q)

train_ph_q <- split_ph_q$train
test_ph_q  <- split_ph_q$test


#############################################
# 3.2 REGRESIÓN LINEAL PH QUÍMICO
#############################################

lm_ph_q <- lm(
  p_h_mean ~
    marea_lag90 +
    nivel_agua_medio +
    bombas_activas +
    desborde +
    lluvia_10m +
    precip_3h +
    precip_6h +
    conductividad_mean +
    temperatura_mean +
    turbidez_mean +
    orp_mean,
  data = train_ph_q
)

summary(lm_ph_q)

pred_train_lm_ph_q <- predict(lm_ph_q, train_ph_q)
pred_test_lm_ph_q  <- predict(lm_ph_q, test_ph_q)

metricas_lm_ph_q <- bind_rows(
  Entrenamiento = metricas(train_ph_q$p_h_mean, pred_train_lm_ph_q),
  Validacion = metricas(test_ph_q$p_h_mean, pred_test_lm_ph_q),
  .id = "Conjunto"
)

metricas_lm_ph_q


#############################################
# 3.3 RANDOM FOREST PH QUÍMICO
#############################################

set.seed(123)

rf_ph_q <- randomForest(
  p_h_mean ~ . - t10,
  data = train_ph_q,
  ntree = 500,
  mtry = 2,
  nodesize = 20,
  importance = TRUE
)

print(rf_ph_q)

pred_train_rf_ph_q <- predict(rf_ph_q, train_ph_q)
pred_test_rf_ph_q  <- predict(rf_ph_q, test_ph_q)

metricas_rf_ph_q <- bind_rows(
  Entrenamiento = metricas(train_ph_q$p_h_mean, pred_train_rf_ph_q),
  Validacion = metricas(test_ph_q$p_h_mean, pred_test_rf_ph_q),
  .id = "Conjunto"
)

metricas_rf_ph_q

resultados_rf_ph_q <- data.frame(
  t10 = test_ph_q$t10,
  real = test_ph_q$p_h_mean,
  predicho = pred_test_rf_ph_q
)

ggplot(resultados_rf_ph_q, aes(x = real, y = predicho)) +
  geom_point(alpha = 0.4) +
  geom_abline(slope = 1, intercept = 0, color = "red") +
  theme_minimal() +
  labs(
    title = "Random Forest: pH real vs predicho con variables fisicoquímicas",
    x = "pH real",
    y = "pH predicho"
  )

ggplot(resultados_rf_ph_q, aes(x = t10)) +
  geom_line(aes(y = real, color = "Real")) +
  geom_line(aes(y = predicho, color = "Predicha")) +
  scale_color_manual(
    values = c("Real" = "black",
               "Predicha" = "red")
  ) +
  theme_minimal() +
  labs(
    x = "Tiempo",
    y = "PH",
    color = ""
  ) +
  theme(
    legend.position = "top"
  )


varImpPlot(rf_ph_q)


#############################################
# 3.4 MARS PH QUÍMICO
#############################################

mars_ph_q <- earth(
  p_h_mean ~
    marea_lag90 +
    nivel_agua_medio +
    bombas_activas +
    desborde +
    lluvia_10m +
    precip_3h +
    precip_6h +
    conductividad_mean +
    temperatura_mean +
    turbidez_mean +
    orp_mean,
  data = train_ph_q,
  degree = 2,
  nprune = 30
)

summary(mars_ph_q)
evimp(mars_ph_q)
plotmo(mars_ph_q)

pred_train_mars_ph_q <- as.numeric(predict(mars_ph_q, train_ph_q))
pred_test_mars_ph_q  <- as.numeric(predict(mars_ph_q, test_ph_q))

metricas_mars_ph_q <- bind_rows(
  Entrenamiento = metricas(train_ph_q$p_h_mean, pred_train_mars_ph_q),
  Validacion = metricas(test_ph_q$p_h_mean, pred_test_mars_ph_q),
  .id = "Conjunto"
)

metricas_mars_ph_q

resultados_mars_ph_q <- data.frame(
  t10 = test_ph_q$t10,
  real = test_ph_q$p_h_mean,
  predicho = pred_test_mars_ph_q
)

ggplot(resultados_mars_ph_q, aes(x = real, y = predicho)) +
  geom_point(alpha = 0.4) +
  geom_abline(slope = 1, intercept = 0, color = "red") +
  theme_minimal() +
  labs(
    x = "pH real",
    y = "pH predicho"
  )

ggplot(resultados_mars_ph_q, aes(x = t10)) +
  geom_line(aes(y = real, color = "Real")) +
  geom_line(aes(y = predicho, color = "Predicha")) +
  theme_minimal() +
  labs(
    x = "Tiempo",
    y = "pH",
    color = ""
  )


#############################################
# 3.5 XGBOOST PH QUÍMICO
#############################################

x_train_ph_q <- train_ph_q %>%
  select(-t10, -p_h_mean) %>%
  as.matrix()

y_train_ph_q <- train_ph_q$p_h_mean

x_test_ph_q <- test_ph_q %>%
  select(-t10, -p_h_mean) %>%
  as.matrix()

y_test_ph_q <- test_ph_q$p_h_mean

dtrain_ph_q <- xgb.DMatrix(data = x_train_ph_q, label = y_train_ph_q)
dtest_ph_q  <- xgb.DMatrix(data = x_test_ph_q, label = y_test_ph_q)

params_ph_q <- list(
  objective = "reg:squarederror",
  max_depth = 3,
  eta = 0.05,
  subsample = 0.8,
  colsample_bytree = 0.8
)

set.seed(123)

xgb_ph_q <- xgb.train(
  params = params_ph_q,
  data = dtrain_ph_q,
  nrounds = 300,
  evals = list(
    train = dtrain_ph_q,
    test = dtest_ph_q
  ),
  verbose = 0
)

pred_train_xgb_ph_q <- predict(xgb_ph_q, dtrain_ph_q)
pred_test_xgb_ph_q  <- predict(xgb_ph_q, dtest_ph_q)

metricas_xgb_ph_q <- bind_rows(
  Entrenamiento = metricas(y_train_ph_q, pred_train_xgb_ph_q),
  Validacion = metricas(y_test_ph_q, pred_test_xgb_ph_q),
  .id = "Conjunto"
)

metricas_xgb_ph_q

resultados_xgb_ph_q <- data.frame(
  t10 = test_ph_q$t10,
  real = y_test_ph_q,
  predicho = pred_test_xgb_ph_q
)

ggplot(resultados_xgb_ph_q, aes(x = real, y = predicho)) +
  geom_point(alpha = 0.4) +
  geom_abline(slope = 1, intercept = 0, color = "red") +
  theme_minimal() +
  labs(
    x = "pH real",
    y = "pH predicho"
  )

ggplot(resultados_xgb_ph_q, aes(x = t10)) +
  geom_line(aes(y = real, color = "Real")) +
  geom_line(aes(y = predicho, color = "Predicha")) +
  theme_minimal() +
  labs(
    x = "Tiempo",
    y = "pH",
    color = ""
  )

importancia_xgb_ph_q <- xgb.importance(
  feature_names = colnames(x_train_ph_q),
  model = xgb_ph_q
)

importancia_xgb_ph_q
xgb.plot.importance(importancia_xgb_ph_q)


#############################################
# 3.6 COMPARACIÓN MODELOS PH QUÍMICO
#############################################

comparacion_scatter_ph_q <- bind_rows(
  
  resultados_mars_ph_q %>%
    mutate(modelo = "MARS"),
  
  resultados_rf_ph_q %>%
    mutate(modelo = "Random Forest"),
  
  resultados_xgb_ph_q %>%
    mutate(modelo = "XGBoost")
  
)

ggplot(
  comparacion_scatter_ph_q,
  aes(
    x = real,
    y = predicho
  )
) +
  
  geom_point(
    alpha = 0.4,
    size = 1
  ) +
  
  geom_abline(
    slope = 1,
    intercept = 0,
    colour = "red"
  ) +
  
  facet_wrap(
    ~ modelo,
    ncol = 1
  ) +
  
  theme_minimal() +
  
  labs(
    title = "Comparación entre valores reales y predichos de pH",
    x = "pH real",
    y = "pH predicho"
  )




comparacion_ph_q <- data.frame(
  Modelo = c(
    "Regresión lineal",
    "Random Forest",
    "MARS",
    "XGBoost"
  ),
  R2 = c(
    metricas_lm_ph_q$R2[2],
    metricas_rf_ph_q$R2[2],
    metricas_mars_ph_q$R2[2],
    metricas_xgb_ph_q$R2[2]
  ),
  RMSE = c(
    metricas_lm_ph_q$RMSE[2],
    metricas_rf_ph_q$RMSE[2],
    metricas_mars_ph_q$RMSE[2],
    metricas_xgb_ph_q$RMSE[2]
  ),
  MAE = c(
    metricas_lm_ph_q$MAE[2],
    metricas_rf_ph_q$MAE[2],
    metricas_mars_ph_q$MAE[2],
    metricas_xgb_ph_q$MAE[2]
  )
)

comparacion_ph_q

comparacion_ph_q_long <- comparacion_ph_q %>%
  pivot_longer(
    cols = c(R2, RMSE, MAE),
    names_to = "metrica",
    values_to = "valor"
  )

ggplot(comparacion_ph_q_long,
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
    title = "Comparación de modelos predictivos de pH con variables fisicoquímicas",
    x = "",
    y = ""
  ) +
  theme(
    legend.position = "none",
    axis.text.x = element_text(angle = 20, hjust = 1),
    strip.text = element_text(face = "bold", size = 12)
  )


#############################################
# 3.7 COMPARACIÓN TEMPORAL PH QUÍMICO
#############################################

comparacion_temporal_ph_q <- data.frame(
  t10 = test_ph_q$t10,
  Real = test_ph_q$p_h_mean,
  Random_Forest = pred_test_rf_ph_q,
  MARS = pred_test_mars_ph_q,
  XGBoost = pred_test_xgb_ph_q
)

comparacion_temporal_ph_q_long <- comparacion_temporal_ph_q %>%
  pivot_longer(
    cols = c(Random_Forest, MARS, XGBoost),
    names_to = "modelo",
    values_to = "prediccion"
  )

ggplot(comparacion_temporal_ph_q_long,
       aes(x = t10)) +
  geom_line(aes(y = Real), color = "black", linewidth = 0.7) +
  geom_line(aes(y = prediccion), color = "red", linewidth = 0.6) +
  facet_wrap(~ modelo, ncol = 1) +
  theme_minimal() +
  labs(
    title = "Comparación temporal entre pH real y predicho con variables fisicoquímicas",
    x = "Tiempo",
    y = "pH"
  )


