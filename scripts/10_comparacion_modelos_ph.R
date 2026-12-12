#############################################
# 4. COMPARACIÓN GLOBAL PH EXTERNO VS PH QUÍMICO
#############################################

comparacion_global_ph <- data.frame(
  
  Modelo = c(
    "RF externo",
    "RF químico",
    "MARS externo",
    "MARS químico",
    "XGB externo",
    "XGB químico"
  ),
  
  R2 = c(
    metricas_rf_ph_ext$R2[2],
    metricas_rf_ph_q$R2[2],
    
    metricas_mars_ph_ext$R2[2],
    metricas_mars_ph_q$R2[2],
    
    metricas_xgb_ph_ext$R2[2],
    metricas_xgb_ph_q$R2[2]
  ),
  
  RMSE = c(
    metricas_rf_ph_ext$RMSE[2],
    metricas_rf_ph_q$RMSE[2],
    
    metricas_mars_ph_ext$RMSE[2],
    metricas_mars_ph_q$RMSE[2],
    
    metricas_xgb_ph_ext$RMSE[2],
    metricas_xgb_ph_q$RMSE[2]
  ),
  
  MAE = c(
    metricas_rf_ph_ext$MAE[2],
    metricas_rf_ph_q$MAE[2],
    
    metricas_mars_ph_ext$MAE[2],
    metricas_mars_ph_q$MAE[2],
    
    metricas_xgb_ph_ext$MAE[2],
    metricas_xgb_ph_q$MAE[2]
  )
  
)

comparacion_global_ph


# Gráfico de mejora en R2

library(dplyr)
library(ggplot2)

comparacion_plot <- comparacion_global_ph %>%
  mutate(
    Algoritmo = case_when(
      grepl("MARS", Modelo, ignore.case = TRUE) ~ "MARS",
      grepl("RF", Modelo, ignore.case = TRUE) ~ "Random Forest",
      grepl("XGB", Modelo, ignore.case = TRUE) ~ "XGBoost"
    ),
    Conjunto = case_when(
      grepl("externo", Modelo, ignore.case = TRUE) ~ "Variables externas",
      grepl("qu[ií]mico", Modelo, ignore.case = TRUE) ~ "Variables externas + fisicoquímicas"
    ),
    Algoritmo = factor(
      Algoritmo,
      levels = c("MARS", "Random Forest", "XGBoost")
    ),
    Conjunto = factor(
      Conjunto,
      levels = c("Variables externas", "Variables externas + fisicoquímicas")
    )
  ) %>%
  filter(!is.na(Conjunto))

ggplot(comparacion_plot, aes(x = Algoritmo, y = R2, fill = Conjunto)) +
  geom_col(
    position = position_dodge(width = 0.75),
    width = 0.62
  ) +
  geom_text(
    aes(label = sprintf("%.3f", R2)),
    position = position_dodge(width = 0.75),
    vjust = -0.35,
    size = 4
  ) +
  scale_y_continuous(
    limits = c(0, 0.42),
    expand = expansion(mult = c(0, 0.05))
  ) +
  labs(
    x = NULL,
    y = expression(R^2),
    fill = "Conjunto de variables"
  ) +
  theme_minimal() +
  theme(
    legend.position = "top",
    legend.title = element_text(size = 10),
    legend.text = element_text(size = 10),
    axis.text.x = element_text(size = 11),
    axis.title.y = element_text(size = 11),
    plot.title = element_text(size = 14, face = "bold", hjust = 0.5),
    plot.subtitle = element_text(size = 11, hjust = 0.5)
  )
#Mejora porcentual 


mejora_ph <- tibble(
  
  Modelo = c(
    "Random Forest",
    "MARS",
    "XGBoost"
  ),
  
  R2_externo = c(
    metricas_rf_ph_ext$R2[2],
    metricas_mars_ph_ext$R2[2],
    metricas_xgb_ph_ext$R2[2]
  ),
  
  R2_quimico = c(
    metricas_rf_ph_q$R2[2],
    metricas_mars_ph_q$R2[2],
    metricas_xgb_ph_q$R2[2]
  )
  
) %>%
  
  mutate(
    incremento = 100 * (R2_quimico - R2_externo) / R2_externo
  )

mejora_ph

