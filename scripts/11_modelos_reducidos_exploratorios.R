# Exploración de modelos con un conjunto reducido de variables

# Selección de variables a partir del modelo con predictores fisicoquímicos
# mediante eliminación hacia atrás.

modelo_step <- step(
  modelo_ph_quimico,
  direction = "backward",
  trace = FALSE
)

summary(modelo_step)

formula(modelo_step)

#Las dos variables mas importantes parecen ser ORP y Temperatura por lo que haremos
#Modelos con esas variables y no añadiremos otras que puedan generar ruido


#########################Random Forest reducido ########################################

ph_reducido <- ph_quimico %>%
  select(
    t10,
    p_h_mean,
    
    marea_lag90,
    nivel_agua_medio,
    bombas_activas,
    desborde,
    precip_3h,
    
    conductividad_mean,
    temperatura_mean,
    turbidez_mean,
    orp_mean
  )

n <- nrow(ph_reducido)

corte <- floor(0.8*n)

train_red <- ph_reducido[1:corte, ]

test_red <- ph_reducido[(corte+1):n, ]

library(randomForest)

set.seed(123)

rf_ph_red <- randomForest(
  
  p_h_mean ~ . - t10,
  
  data = train_red,
  
  ntree = 500,
  
  mtry = 2,
  
  nodesize = 20,
  
  importance = TRUE
  
)

pred_train_rf_red <- predict(
  rf_ph_red,
  train_red
)

pred_test_rf_red <- predict(
  rf_ph_red,
  test_red
)

metricas_rf_red <- bind_rows(
  
  Entrenamiento =
    metricas(
      train_red$p_h_mean,
      pred_train_rf_red
    ),
  
  Validacion =
    metricas(
      test_red$p_h_mean,
      pred_test_rf_red
    ),
  
  .id = "Conjunto"
  
)

metricas_rf_red


### El RF reducido No mejora al rf original 

# Referencia metodológica: CRISP-DM

# Nota de trabajo: futura transposición de la directiva europea y requisitos de información
# sobre calidad del agua.