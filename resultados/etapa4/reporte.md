# Resultados de la Etapa 4 (generado automáticamente)

Generado por `etapa4/02_reporte.py` a partir de `resultados/etapa4/csv/`. La interpretación está en `docs/ETAPA_4.md`.


## Q01. Tendencia anual de la tasa de falla

![Q01. Tendencia anual de la tasa de falla](graficas/q01_tendencia_anual.png)

| anio | inspecciones | concluyentes | fallas | tasa_falla_pct | cambio_vs_anio_anterior_pp | violaciones_promedio | anio_incompleto |
|---|---|---|---|---|---|---|---|
| 2010 | 18068 | 17382 | 4503 | 25.91 |  | 3.13 | f |
| 2011 | 18747 | 17584 | 4355 | 24.77 | -1.14 | 3.43 | f |
| 2012 | 18866 | 16018 | 3642 | 22.74 | -2.03 | 3.56 | f |
| 2013 | 20947 | 17068 | 3349 | 19.62 | -3.12 | 3.43 | f |
| 2014 | 21540 | 18621 | 3719 | 19.97 | 0.35 | 3.59 | f |
| 2015 | 20911 | 17892 | 3607 | 20.16 | 0.19 | 3.63 | f |
| 2016 | 22818 | 19860 | 4298 | 21.64 | 1.48 | 3.41 | f |
| 2017 | 21587 | 18499 | 4121 | 22.28 | 0.64 | 3.34 | f |
| 2018 | 17191 | 14849 | 3318 | 22.34 | 0.06 | 4.41 | f |
| 2019 | 19052 | 16121 | 3612 | 22.41 | 0.07 | 5.50 | f |
| 2020 | 15123 | 12600 | 2935 | 23.29 | 0.88 | 4.32 | f |
| 2021 | 15868 | 13139 | 3035 | 23.10 | -0.19 | 4.11 | f |
| 2022 | 16936 | 14286 | 3554 | 24.88 | 1.78 | 3.81 | f |
| 2023 | 18261 | 15413 | 3835 | 24.88 | 0.00 | 3.88 | f |
| 2024 | 19228 | 15995 | 3481 | 21.76 | -3.12 | 3.76 | f |
| 2025 | 19205 | 16060 | 3391 | 21.11 | -0.65 | 3.53 | f |
| 2026 | 14757 | 12520 | 2671 | 21.33 | 0.22 | 3.36 | t |

CSV completo: `csv/q01_tendencia_anual.csv`


## Q02. Tasa de falla por categoría de establecimiento y nivel de riesgo

| categoria_establecimiento | riesgo_nivel | concluyentes | fallas | tasa_falla_pct | tasa_global_pct | diferencia_vs_global_pp | rank_en_su_riesgo |
|---|---|---|---|---|---|---|---|
| (sin tipo) | 1 | 377 | 186 | 49.34 | 22.43 | 26.91 | 1 |
| PANADERIA | 1 | 1902 | 464 | 24.40 | 22.43 | 1.97 | 2 |
| ESCUELA | 1 | 18410 | 4142 | 22.50 | 22.43 | 0.07 | 3 |
| RESTAURANTE | 1 | 153610 | 33659 | 21.91 | 22.43 | -0.51 | 4 |
| TIENDA / ABARROTES | 1 | 12069 | 2634 | 21.82 | 22.43 | -0.60 | 5 |
| HOSPITAL / CUIDADO | 1 | 3693 | 763 | 20.66 | 22.43 | -1.77 | 6 |
| GUARDERIA | 1 | 15093 | 2993 | 19.83 | 22.43 | -2.60 | 7 |
| OTRO | 1 | 1164 | 227 | 19.50 | 22.43 | -2.92 | 8 |
| CATERING / BANQUETES | 1 | 1782 | 340 | 19.08 | 22.43 | -3.35 | 9 |
| (sin tipo) | 2 | 163 | 88 | 53.99 | 22.43 | 31.56 | 1 |
| MAYORISTA | 2 | 167 | 66 | 39.52 | 22.43 | 17.10 | 2 |
| BAR / TABERNA | 2 | 129 | 39 | 30.23 | 22.43 | 7.81 | 3 |
| MOVIL | 2 | 1281 | 362 | 28.26 | 22.43 | 5.83 | 4 |
| TIENDA / ABARROTES | 2 | 10130 | 2846 | 28.09 | 22.43 | 5.67 | 5 |
| PANADERIA | 2 | 2082 | 514 | 24.69 | 22.43 | 2.26 | 6 |
| RESTAURANTE | 2 | 31333 | 6377 | 20.35 | 22.43 | -2.07 | 7 |
| ESCUELA | 2 | 1008 | 203 | 20.14 | 22.43 | -2.29 | 8 |
| OTRO | 2 | 1048 | 209 | 19.94 | 22.43 | -2.48 | 9 |
| CATERING / BANQUETES | 2 | 114 | 16 | 14.04 | 22.43 | -8.39 | 10 |
| HOSPITAL / CUIDADO | 2 | 146 | 3 | 2.05 | 22.43 | -20.37 | 11 |
| (sin tipo) | 3 | 180 | 102 | 56.67 | 22.43 | 34.24 | 1 |
| BAR / TABERNA | 3 | 1579 | 586 | 37.11 | 22.43 | 14.69 | 2 |
| MAYORISTA | 3 | 308 | 106 | 34.42 | 22.43 | 11.99 | 3 |
| OTRO | 3 | 314 | 108 | 34.39 | 22.43 | 11.97 | 4 |
| TIENDA / ABARROTES | 3 | 11514 | 3329 | 28.91 | 22.43 | 6.49 | 5 |
| MOVIL | 3 | 1034 | 255 | 24.66 | 22.43 | 2.24 | 6 |
| RESTAURANTE | 3 | 2233 | 545 | 24.41 | 22.43 | 1.98 | 7 |
| ESCUELA | 3 | 435 | 81 | 18.62 | 22.43 | -3.81 | 8 |

CSV completo: `csv/q02_falla_categoria_riesgo.csv`


## Q03. Violaciones más citadas por versión del catálogo

![Q03. Violaciones más citadas por versión del catálogo](graficas/q03_top_violaciones.png)

| version_catalogo | rank_version | codigo | descripcion | citas | inspecciones | pct_citas | pct_acumulado |
|---|---|---|---|---|---|---|---|
| ANTES_2018_07 | 1 | 34 | FLOORS: CONSTRUCTED PER CODE, CLEANED, GOOD REPAIR, COVING INSTALLED, DUST-LESS CLEANING M | 71794 | 70775 | 13.75 | 13.75 |
| ANTES_2018_07 | 2 | 35 | WALLS, CEILINGS, ATTACHED EQUIPMENT CONSTRUCTED PER CODE: GOOD REPAIR, SURFACES CLEAN AND  | 64783 | 63709 | 12.41 | 26.16 |
| ANTES_2018_07 | 3 | 33 | FOOD AND NON-FOOD CONTACT EQUIPMENT UTENSILS CLEAN, FREE OF ABRASIVE DETERGENTS | 62915 | 62088 | 12.05 | 38.22 |
| ANTES_2018_07 | 4 | 32 | FOOD AND NON-FOOD CONTACT SURFACES PROPERLY DESIGNED, CONSTRUCTED AND MAINTAINED | 54851 | 53125 | 10.51 | 48.72 |
| ANTES_2018_07 | 5 | 38 | VENTILATION: ROOMS AND EQUIPMENT VENTED AS REQUIRED: PLUMBING: INSTALLED AND MAINTAINED | 54197 | 53045 | 10.38 | 59.11 |
| ANTES_2018_07 | 6 | 41 | PREMISES MAINTAINED FREE OF LITTER, UNNECESSARY ARTICLES, CLEANING EQUIPMENT PROPERLY STOR | 33319 | 33121 | 6.38 | 65.49 |
| ANTES_2018_07 | 7 | 36 | LIGHTING: REQUIRED MINIMUM FOOT-CANDLES OF LIGHT PROVIDED, FIXTURES SHIELDED | 25638 | 25568 | 4.91 | 70.40 |
| ANTES_2018_07 | 8 | 18 | NO EVIDENCE OF RODENT OR INSECT OUTER OPENINGS PROTECTED/RODENT PROOFED, A WRITTEN LOG SHA | 16992 | 16972 | 3.26 | 73.66 |
| ANTES_2018_07 | 9 | 30 | FOOD IN ORIGINAL CONTAINER, PROPERLY LABELED: CUSTOMER ADVISORY POSTED AS NEEDED | 16282 | 16229 | 3.12 | 76.78 |
| ANTES_2018_07 | 10 | 40 | REFRIGERATION AND METAL STEM THERMOMETERS PROVIDED AND CONSPICUOUS | 14969 | 14958 | 2.87 | 79.64 |
| ANTES_2018_07 | 11 | 31 | CLEAN MULTI-USE UTENSILS AND SINGLE SERVICE ARTICLES PROPERLY STORED: NO REUSE OF SINGLE S | 9921 | 9885 | 1.90 | 81.54 |
| ANTES_2018_07 | 12 | 21 | * CERTIFIED FOOD MANAGER ON SITE WHEN POTENTIALLY HAZARDOUS FOODS ARE PREPARED AND SERVED | 9383 | 9383 | 1.80 | 83.34 |
| ANTES_2018_07 | 13 | 3 | POTENTIALLY HAZARDOUS FOOD MEETS TEMPERATURE REQUIREMENT DURING STORAGE, PREPARATION DISPL | 9028 | 9025 | 1.73 | 85.07 |
| ANTES_2018_07 | 14 | 43 | FOOD (ICE) DISPENSING UTENSILS, WASH CLOTHS PROPERLY STORED | 8187 | 8154 | 1.57 | 86.64 |
| ANTES_2018_07 | 15 | 45 | FOOD HANDLER REQUIREMENTS MET | 7522 | 7522 | 1.44 | 88.08 |
| DESDE_2018_07 | 1 | 55 | PHYSICAL FACILITIES INSTALLED, MAINTAINED & CLEAN | 86741 | 58312 | 17.00 | 17.00 |
| DESDE_2018_07 | 2 | 47 | FOOD & NON-FOOD CONTACT SURFACES CLEANABLE, PROPERLY DESIGNED, CONSTRUCTED & USED | 39935 | 30827 | 7.82 | 24.82 |
| DESDE_2018_07 | 3 | 49 | NON-FOOD/FOOD CONTACT SURFACES CLEAN | 31495 | 29182 | 6.17 | 30.99 |
| DESDE_2018_07 | 4 | 10 | ADEQUATE HANDWASHING SINKS PROPERLY SUPPLIED AND ACCESSIBLE | 28994 | 23124 | 5.68 | 36.67 |
| DESDE_2018_07 | 5 | 51 | PLUMBING INSTALLED; PROPER BACKFLOW DEVICES | 28941 | 26707 | 5.67 | 42.34 |
| DESDE_2018_07 | 6 | 56 | ADEQUATE VENTILATION & LIGHTING; DESIGNATED AREAS USED | 25182 | 22057 | 4.93 | 47.28 |
| DESDE_2018_07 | 7 | 38 | INSECTS, RODENTS, & ANIMALS NOT PRESENT | 24113 | 20776 | 4.72 | 52.00 |
| DESDE_2018_07 | 8 | 58 | ALLERGEN TRAINING AS REQUIRED | 20638 | 20634 | 4.04 | 56.05 |
| DESDE_2018_07 | 9 | 5 | PROCEDURES FOR RESPONDING TO VOMITING AND DIARRHEAL EVENTS | 19470 | 19466 | 3.81 | 59.86 |
| DESDE_2018_07 | 10 | 3 | MANAGEMENT, FOOD EMPLOYEE AND CONDITIONAL EMPLOYEE; KNOWLEDGE, RESPONSIBILITIES AND REPORT | 18642 | 18639 | 3.65 | 63.51 |
| DESDE_2018_07 | 11 | 53 | TOILET FACILITIES: PROPERLY CONSTRUCTED, SUPPLIED, & CLEANED | 17563 | 16473 | 3.44 | 66.95 |
| DESDE_2018_07 | 12 | 57 | ALL FOOD EMPLOYEES HAVE FOOD HANDLER TRAINING | 15665 | 15662 | 3.07 | 70.02 |
| DESDE_2018_07 | 13 | 37 | FOOD PROPERLY LABELED; ORIGINAL CONTAINER | 14134 | 13583 | 2.77 | 72.79 |
| DESDE_2018_07 | 14 | 39 | CONTAMINATION PREVENTED DURING FOOD PREPARATION, STORAGE & DISPLAY | 12137 | 11386 | 2.38 | 75.17 |
| DESDE_2018_07 | 15 | 2 | CITY OF CHICAGO FOOD SERVICE SANITATION CERTIFICATE | 11064 | 11053 | 2.17 | 77.34 |

CSV completo: `csv/q03_top_violaciones.csv`


## Q04. Recurrencia: resultado de la rutina anterior vs. tasa de falla

![Q04. Recurrencia: resultado de la rutina anterior vs. tasa de falla](graficas/q04_recurrencia.png)

| condicion | inspecciones | fallas | tasa_falla_pct | ic95_inf_pct | ic95_sup_pct | riesgo_relativo |
|---|---|---|---|---|---|---|
| primera rutina del negocio | 26797 | 6371 | 23.78 | 23.27 | 24.28 | 1.18 |
| rutina anterior: FAIL | 22826 | 6874 | 30.11 | 29.52 | 30.71 | 1.49 |
| rutina anterior: PASS / PASS W/ CONDITIONS | 83532 | 16886 | 20.22 | 19.94 | 20.49 | 1.00 |

CSV completo: `csv/q04_recurrencia.csv`


## Q05. Seguimiento después de una falla

![Q05. Seguimiento después de una falla](graficas/q05_seguimiento_fallas.png)

| anio | fallas | con_inspeccion_siguiente | mediana_dias_a_siguiente | p90_dias_a_siguiente | pct_siguiente_en_30_dias | pct_siguiente_es_reinspeccion | pct_siguiente_aprueba |
|---|---|---|---|---|---|---|---|
| 2010 | 4503 | 4161 | 8.0 | 59.0 | 77.84 | 79.96 | 81.66 |
| 2011 | 4355 | 4283 | 8.0 | 33.0 | 88.13 | 83.61 | 84.77 |
| 2012 | 3642 | 3590 | 8.0 | 23.0 | 90.28 | 87.02 | 88.32 |
| 2013 | 3349 | 3325 | 7.0 | 19.0 | 92.83 | 90.71 | 91.40 |
| 2014 | 3719 | 3696 | 7.0 | 20.0 | 92.77 | 90.69 | 91.00 |
| 2015 | 3607 | 3597 | 7.0 | 15.0 | 94.82 | 96.22 | 92.27 |
| 2016 | 4298 | 4283 | 7.0 | 13.0 | 95.74 | 97.88 | 92.03 |
| 2017 | 4121 | 4106 | 7.0 | 15.0 | 95.20 | 98.12 | 91.46 |
| 2018 | 3318 | 3293 | 7.0 | 18.0 | 93.79 | 97.15 | 88.13 |
| 2019 | 3612 | 3594 | 7.0 | 18.0 | 93.41 | 96.16 | 88.51 |
| 2020 | 2935 | 2928 | 7.0 | 22.0 | 91.69 | 95.53 | 87.47 |
| 2021 | 3035 | 3023 | 7.0 | 20.0 | 92.78 | 96.03 | 88.28 |
| 2022 | 3554 | 3547 | 7.0 | 20.0 | 93.22 | 95.21 | 85.42 |
| 2023 | 3835 | 3820 | 7.0 | 16.0 | 94.13 | 96.39 | 86.06 |
| 2024 | 3481 | 3473 | 7.0 | 15.0 | 95.52 | 96.60 | 88.30 |
| 2025 | 3391 | 3368 | 7.0 | 17.0 | 93.57 | 96.05 | 88.40 |
| 2026 | 2671 | 2544 | 7.0 | 14.0 | 92.47 | 98.47 | 88.38 |

CSV completo: `csv/q05_seguimiento_fallas.csv`


## Q06. Tasa de falla por motivo de inspección

![Q06. Tasa de falla por motivo de inspección](graficas/q06_falla_por_motivo.png)

| motivo | es_reinspeccion | concluyentes | fallas | tasa_falla_pct | ic95_inf_pct | ic95_sup_pct | violaciones_promedio | pct_de_inspecciones | rank_tasa |
|---|---|---|---|---|---|---|---|---|---|
| LICENSE-TASK FORCE | f | 602 | 366 | 60.80 | 56.90 | 64.70 | 2.72 | 0.22 | 1 |
| TASK FORCE LIQUOR 1475 | f | 252 | 131 | 51.98 | 45.82 | 58.15 | 1.69 | 0.09 | 2 |
| OUT OF BUSINESS | f | 287 | 120 | 41.81 | 36.11 | 47.52 | 0.00 | 0.10 | 3 |
| COMPLAINT-FIRE | f | 154 | 59 | 38.31 | 30.63 | 45.99 | 3.87 | 0.06 | 4 |
| COMPLAINT | f | 28632 | 10088 | 35.23 | 34.68 | 35.79 | 5.51 | 10.47 | 5 |
| LICENSE | f | 37507 | 12709 | 33.88 | 33.41 | 34.36 | 2.89 | 13.71 | 6 |
| SHORT FORM FIRE-COMPLAINT | f | 104 | 32 | 30.77 | 21.90 | 39.64 | 2.16 | 0.04 | 7 |
| SUSPECTED FOOD POISONING | f | 1012 | 265 | 26.19 | 23.48 | 28.89 | 5.24 | 0.37 | 8 |
| CANVASS | f | 133155 | 30131 | 22.63 | 22.40 | 22.85 | 4.27 | 48.68 | 9 |
| CONSULTATION | f | 663 | 113 | 17.04 | 14.18 | 19.91 | 2.48 | 0.24 | 10 |
| SHORT FORM COMPLAINT | f | 9263 | 1245 | 13.44 | 12.75 | 14.14 | 2.76 | 3.39 | 11 |
| RECENT INSPECTION | f | 518 | 60 | 11.58 | 8.83 | 14.34 | 3.23 | 0.19 | 12 |
| COMPLAINT | t | 12621 | 1456 | 11.54 | 10.98 | 12.09 | 3.03 | 4.61 | 13 |
| LICENSE | t | 12802 | 1384 | 10.81 | 10.27 | 11.35 | 1.51 | 4.68 | 14 |
| CANVASS | t | 35125 | 3081 | 8.77 | 8.48 | 9.07 | 2.68 | 12.84 | 15 |
| SUSPECTED FOOD POISONING | t | 232 | 16 | 6.90 | 3.64 | 10.16 | 2.93 | 0.08 | 16 |
| TAG REMOVAL | f | 603 | 27 | 4.48 | 2.83 | 6.13 | 3.47 | 0.22 | 17 |

CSV completo: `csv/q06_falla_por_motivo.csv`


## Q07. Tasa de falla por código postal

![Q07. Tasa de falla por código postal](graficas/q07_codigo_postal.png)

| codigo_postal | concluyentes | negocios | fallas | tasa_falla_pct | violaciones_promedio | cuartil_tasa | percentil |
|---|---|---|---|---|---|---|---|
| 60827 | 234 | 23 | 72 | 30.77 | 3.28 | 4 | 1.000 |
| 60619 | 5380 | 889 | 1599 | 29.72 | 4.42 | 4 | 0.983 |
| 60628 | 4904 | 746 | 1392 | 28.38 | 4.27 | 4 | 0.966 |
| 60620 | 5217 | 804 | 1474 | 28.25 | 4.77 | 4 | 0.948 |
| 60651 | 3812 | 804 | 1076 | 28.23 | 3.92 | 4 | 0.931 |
| 60636 | 3109 | 538 | 868 | 27.92 | 4.04 | 4 | 0.914 |
| 60621 | 2359 | 419 | 652 | 27.64 | 4.02 | 4 | 0.897 |
| 60644 | 3290 | 595 | 894 | 27.17 | 4.05 | 4 | 0.879 |
| 60624 | 2870 | 529 | 777 | 27.07 | 3.73 | 4 | 0.862 |
| 60639 | 7249 | 1222 | 1926 | 26.57 | 4.22 | 4 | 0.845 |
| 60623 | 6384 | 997 | 1683 | 26.36 | 4.34 | 4 | 0.828 |
| 60637 | 3310 | 549 | 866 | 26.16 | 3.81 | 4 | 0.810 |
| 60617 | 5493 | 837 | 1413 | 25.72 | 4.17 | 4 | 0.793 |
| 60615 | 3267 | 429 | 840 | 25.71 | 4.01 | 4 | 0.776 |
| 60659 | 5439 | 813 | 1382 | 25.41 | 4.63 | 3 | 0.759 |
| 60645 | 1873 | 289 | 470 | 25.09 | 4.09 | 3 | 0.741 |
| 60625 | 7440 | 1112 | 1865 | 25.07 | 4.42 | 3 | 0.724 |
| 60633 | 518 | 77 | 129 | 24.90 | 4.59 | 3 | 0.707 |
| 60660 | 4049 | 563 | 999 | 24.67 | 3.88 | 3 | 0.690 |
| 60626 | 4099 | 639 | 1007 | 24.57 | 4.15 | 3 | 0.672 |
| 60649 | 3278 | 541 | 798 | 24.34 | 3.84 | 3 | 0.655 |
| 60608 | 8336 | 1504 | 2003 | 24.03 | 3.40 | 3 | 0.638 |
| 60653 | 2445 | 356 | 584 | 23.89 | 3.77 | 3 | 0.621 |
| 60707 | 1474 | 231 | 350 | 23.74 | 3.99 | 3 | 0.603 |
| 60616 | 7262 | 1080 | 1724 | 23.74 | 3.88 | 3 | 0.586 |
| 60647 | 9688 | 1778 | 2295 | 23.69 | 3.75 | 3 | 0.569 |
| 60640 | 7262 | 1069 | 1711 | 23.56 | 3.95 | 3 | 0.552 |
| 60632 | 6661 | 987 | 1558 | 23.39 | 3.82 | 3 | 0.534 |
| 60614 | 9923 | 1700 | 2315 | 23.33 | 4.37 | 3 | 0.517 |
| 60622 | 8275 | 1401 | 1924 | 23.25 | 3.62 | 2 | 0.500 |

_Se muestran 30 de 59 filas; ver el CSV completo._

CSV completo: `csv/q07_codigo_postal.csv`


## Q08. Serie mensual y promedio móvil de 12 meses

![Q08. Serie mensual y promedio móvil de 12 meses](graficas/q08_tendencia_mensual.png)

| mes_inicio | concluyentes | fallas | tasa_falla_pct | tasa_movil_12m_pct | ventana_completa |
|---|---|---|---|---|---|
| 2010-01-01 | 1278 | 330 | 25.82 | 25.82 | f |
| 2010-02-01 | 1400 | 342 | 24.43 | 25.09 | f |
| 2010-03-01 | 1478 | 350 | 23.68 | 24.59 | f |
| 2010-04-01 | 1437 | 400 | 27.84 | 25.42 | f |
| 2010-05-01 | 1541 | 389 | 25.24 | 25.39 | f |
| 2010-06-01 | 1754 | 455 | 25.94 | 25.50 | f |
| 2010-07-01 | 1276 | 367 | 28.76 | 25.91 | f |
| 2010-08-01 | 1541 | 407 | 26.41 | 25.97 | f |
| 2010-09-01 | 1640 | 427 | 26.04 | 25.98 | f |
| 2010-10-01 | 1649 | 437 | 26.50 | 26.04 | f |
| 2010-11-01 | 1202 | 308 | 25.62 | 26.01 | f |
| 2010-12-01 | 1186 | 291 | 24.54 | 25.91 | t |
| 2011-01-01 | 1260 | 288 | 22.86 | 25.69 | t |
| 2011-02-01 | 1272 | 255 | 20.05 | 25.38 | t |
| 2011-03-01 | 1693 | 380 | 22.45 | 25.24 | t |
| 2011-04-01 | 1421 | 345 | 24.28 | 24.94 | t |
| 2011-05-01 | 1645 | 362 | 22.01 | 24.64 | t |
| 2011-06-01 | 1681 | 419 | 24.93 | 24.54 | t |
| 2011-07-01 | 1311 | 346 | 26.39 | 24.37 | t |
| 2011-08-01 | 1548 | 442 | 28.55 | 24.56 | t |
| 2011-09-01 | 1481 | 417 | 28.16 | 24.73 | t |
| 2011-10-01 | 1494 | 396 | 26.51 | 24.71 | t |
| 2011-11-01 | 1551 | 395 | 25.47 | 24.72 | t |
| 2011-12-01 | 1227 | 310 | 25.26 | 24.77 | t |

_Se muestran 24 de 203 filas; ver el CSV completo._

CSV completo: `csv/q08_tendencia_mensual.csv`


## Q09. Rachas de fallas consecutivas

![Q09. Rachas de fallas consecutivas](graficas/q09_rachas_fallas.png)

| racha_maxima_de_fallas | negocios | pct_negocios | pct_acumulado |
|---|---|---|---|
| 0 | 18234 | 41.08 | 41.08 |
| 1 | 21110 | 47.56 | 88.65 |
| 2 | 4187 | 9.43 | 98.08 |
| 3 | 668 | 1.51 | 99.59 |
| 4 | 144 | 0.32 | 99.91 |
| 5+ | 39 | 0.09 | 100.00 |

CSV completo: `csv/q09_rachas_fallas.csv`


## Q10. Estacionalidad (mes del año y día de la semana; 1 = lunes)

| dimension | valor | concluyentes | tasa_falla_pct | diferencia_vs_promedio_pp |
|---|---|---|---|---|
| dia_semana | 1 | 45855 | 22.95 | 0.52 |
| dia_semana | 2 | 62282 | 23.13 | 0.70 |
| dia_semana | 3 | 52017 | 21.86 | -0.57 |
| dia_semana | 4 | 60978 | 22.64 | 0.21 |
| dia_semana | 5 | 52648 | 21.44 | -0.99 |
| dia_semana | 6 | 115 | 23.48 | 1.05 |
| dia_semana | 7 | 12 | 25.00 | 2.57 |
| mes | 1 | 21688 | 22.38 | -0.05 |
| mes | 2 | 20485 | 22.46 | 0.03 |
| mes | 3 | 24595 | 21.99 | -0.44 |
| mes | 4 | 24229 | 22.33 | -0.10 |
| mes | 5 | 25419 | 21.83 | -0.60 |
| mes | 6 | 24741 | 22.71 | 0.28 |
| mes | 7 | 20858 | 23.26 | 0.83 |
| mes | 8 | 24061 | 23.98 | 1.55 |
| mes | 9 | 24089 | 23.44 | 1.01 |
| mes | 10 | 24763 | 22.83 | 0.40 |
| mes | 11 | 20786 | 21.38 | -1.05 |
| mes | 12 | 18193 | 19.90 | -2.53 |

CSV completo: `csv/q10_estacionalidad.csv`


## Q11. Las 3 violaciones más citadas por categoría (catálogo desde 2018-07)

| categoria_establecimiento | posicion | codigo | descripcion | citas | pct_en_categoria |
|---|---|---|---|---|---|
| BAR / TABERNA | 1 | 55 | PHYSICAL FACILITIES INSTALLED, MAINTAINED & CLEAN | 412 | 17.61 |
| BAR / TABERNA | 2 | 38 | INSECTS, RODENTS, & ANIMALS NOT PRESENT | 270 | 11.54 |
| BAR / TABERNA | 3 | 5 | PROCEDURES FOR RESPONDING TO VOMITING AND DIARRHEAL EVENTS | 256 | 10.94 |
| CAFE | 1 | 55 | PHYSICAL FACILITIES INSTALLED, MAINTAINED & CLEAN | 35 | 19.55 |
| CAFE | 2 | 51 | PLUMBING INSTALLED; PROPER BACKFLOW DEVICES | 17 | 9.50 |
| CAFE | 3 | 10 | ADEQUATE HANDWASHING SINKS PROPERLY SUPPLIED AND ACCESSIBLE | 15 | 8.38 |
| CATERING / BANQUETES | 1 | 55 | PHYSICAL FACILITIES INSTALLED, MAINTAINED & CLEAN | 606 | 19.21 |
| CATERING / BANQUETES | 2 | 47 | FOOD & NON-FOOD CONTACT SURFACES CLEANABLE, PROPERLY DESIGNED, CONSTRUCTED & USED | 216 | 6.85 |
| CATERING / BANQUETES | 3 | 51 | PLUMBING INSTALLED; PROPER BACKFLOW DEVICES | 204 | 6.47 |
| ESCUELA | 1 | 55 | PHYSICAL FACILITIES INSTALLED, MAINTAINED & CLEAN | 5141 | 22.11 |
| ESCUELA | 2 | 10 | ADEQUATE HANDWASHING SINKS PROPERLY SUPPLIED AND ACCESSIBLE | 3190 | 13.72 |
| ESCUELA | 3 | 51 | PLUMBING INSTALLED; PROPER BACKFLOW DEVICES | 2248 | 9.67 |
| GUARDERIA | 1 | 55 | PHYSICAL FACILITIES INSTALLED, MAINTAINED & CLEAN | 5248 | 25.91 |
| GUARDERIA | 2 | 51 | PLUMBING INSTALLED; PROPER BACKFLOW DEVICES | 1504 | 7.43 |
| GUARDERIA | 3 | 38 | INSECTS, RODENTS, & ANIMALS NOT PRESENT | 1411 | 6.97 |
| HOSPITAL / CUIDADO | 1 | 55 | PHYSICAL FACILITIES INSTALLED, MAINTAINED & CLEAN | 1507 | 20.35 |
| HOSPITAL / CUIDADO | 2 | 47 | FOOD & NON-FOOD CONTACT SURFACES CLEANABLE, PROPERLY DESIGNED, CONSTRUCTED & USED | 675 | 9.12 |
| HOSPITAL / CUIDADO | 3 | 51 | PLUMBING INSTALLED; PROPER BACKFLOW DEVICES | 654 | 8.83 |
| MAYORISTA | 1 | 55 | PHYSICAL FACILITIES INSTALLED, MAINTAINED & CLEAN | 60 | 23.62 |
| MAYORISTA | 2 | 38 | INSECTS, RODENTS, & ANIMALS NOT PRESENT | 20 | 7.87 |
| MAYORISTA | 3 | 53 | TOILET FACILITIES: PROPERLY CONSTRUCTED, SUPPLIED, & CLEANED | 17 | 6.69 |
| MOVIL | 1 | 37 | FOOD PROPERLY LABELED; ORIGINAL CONTAINER | 195 | 9.62 |
| MOVIL | 2 | 3 | MANAGEMENT, FOOD EMPLOYEE AND CONDITIONAL EMPLOYEE; KNOWLEDGE, RESPONSIBILITIES AND REPORT | 189 | 9.33 |
| MOVIL | 3 | 38 | INSECTS, RODENTS, & ANIMALS NOT PRESENT | 187 | 9.23 |
| OTRO | 1 | 55 | PHYSICAL FACILITIES INSTALLED, MAINTAINED & CLEAN | 585 | 16.53 |
| OTRO | 2 | 10 | ADEQUATE HANDWASHING SINKS PROPERLY SUPPLIED AND ACCESSIBLE | 290 | 8.20 |
| OTRO | 3 | 38 | INSECTS, RODENTS, & ANIMALS NOT PRESENT | 235 | 6.64 |
| PANADERIA | 1 | 55 | PHYSICAL FACILITIES INSTALLED, MAINTAINED & CLEAN | 1384 | 16.08 |
| PANADERIA | 2 | 47 | FOOD & NON-FOOD CONTACT SURFACES CLEANABLE, PROPERLY DESIGNED, CONSTRUCTED & USED | 634 | 7.37 |
| PANADERIA | 3 | 49 | NON-FOOD/FOOD CONTACT SURFACES CLEAN | 516 | 6.00 |
| RESTAURANTE | 1 | 55 | PHYSICAL FACILITIES INSTALLED, MAINTAINED & CLEAN | 59442 | 15.69 |
| RESTAURANTE | 2 | 47 | FOOD & NON-FOOD CONTACT SURFACES CLEANABLE, PROPERLY DESIGNED, CONSTRUCTED & USED | 30659 | 8.09 |
| RESTAURANTE | 3 | 49 | NON-FOOD/FOOD CONTACT SURFACES CLEAN | 24214 | 6.39 |
| (sin tipo) | 1 | 55 | PHYSICAL FACILITIES INSTALLED, MAINTAINED & CLEAN | 57 | 12.28 |
| (sin tipo) | 2 | 5 | PROCEDURES FOR RESPONDING TO VOMITING AND DIARRHEAL EVENTS | 32 | 6.90 |
| (sin tipo) | 3 | 10 | ADEQUATE HANDWASHING SINKS PROPERLY SUPPLIED AND ACCESSIBLE | 32 | 6.90 |
| TIENDA / ABARROTES | 1 | 55 | PHYSICAL FACILITIES INSTALLED, MAINTAINED & CLEAN | 12077 | 20.13 |
| TIENDA / ABARROTES | 2 | 47 | FOOD & NON-FOOD CONTACT SURFACES CLEANABLE, PROPERLY DESIGNED, CONSTRUCTED & USED | 5012 | 8.35 |
| TIENDA / ABARROTES | 3 | 49 | NON-FOOD/FOOD CONTACT SURFACES CLEAN | 3871 | 6.45 |

CSV completo: `csv/q11_violaciones_por_categoria.csv`
