#############################################
# 3.8 VALIDACIÓN TEMPORAL DEL RF PH QUÍMICO   (Dejar para futuros pasos)
#############################################

library(caret)
library(randomForest)
library(dplyr)

set.seed(123)

control_ts_ph <- trainControl(
  method = "timeslice",
  initialWindow = 3500,
  horizon = 500,
  fixedWindow = TRUE,
  skip = 500,
  savePredictions = "final",
  verboseIter = TRUE
)

rf_caret_ph_q <- train(
  p_h_mean ~ . - t10,
  data = data_ph_q,
  method = "rf",
  trControl = control_ts_ph,
  tuneGrid = expand.grid(
    mtry = 2
  ),
  ntree = 200,
  nodesize = 20,
  metric = "RMSE"
)

rf_caret_ph_q

rf_caret_ph_q$results

rf_caret_ph_q$bestTune

imp_rf_caret_ph_q <- varImp(rf_caret_ph_q)

imp_rf_caret_ph_q
plot(imp_rf_caret_ph_q)

# Nota de trabajo: posible evaluación de particiones aleatorias (no implementada en este bloque).
# Nota de trabajo: continuación del análisis con MARS y XGBoost.


