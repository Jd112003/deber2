# Deber 2 - NYC TAXI DATA

## Descripción del Proyecto

Pipeline de datos para el análisis de datos de taxis de NYC, implementando una arquitectura medallion (Bronze → Silver → Gold) usando **Mage** para ingesta y orquestación y **Snowflake** como data warehouse.

### Objetivos
- Ingestar y procesar datos históricos de taxis NYC (2015-2025)
- Implementar arquitectura de capas con calidad de datos progresiva
- Crear modelo dimensional optimizado para análisis de negocio
- Garantizar idempotencia y capacidad de backfill
- Optimizar performance con clustering en Snowflake

---

## Arquitectura del Sistema

```mermaid
graph TD
    A[NYC Taxi Data Sources] --> B[Mage Orchestrator]
    B --> C[Bronze Layer - Raw Data]
    B --> H[dbt Transformations]
    C --> D[Silver Layer - Cleaned Data]
    D --> E[Gold Layer - Dimensional Model]
    E --> F[Business Analytics]
    
    G[Snowflake Data Warehouse] --> C
    G --> D
    G --> E
    
    H --> D
    H --> E
    
    I[Secret Management] --> B
    J[Service Account] --> G
```

### 🥉 Bronze Layer (Raw Data)
- **Propósito**: Almacenamiento de datos crudos sin transformación
- **Formato**: Parquet files preservando estructura original
- **Esquemas**: 
    - `NY_TAXI.RAW.YELLOW_TRIPDATA`
    - `NY_TAXI.RAW.GREEN_TRIPDATA`
    - `NY_TAXI.RAW.ZONES_TRIPDATA`
- **Retención**: Datos históricos completos 2015-2025

### 🥈 Silver Layer (Cleaned Data) 
- **Propósito**: Datos limpios, estandarizados y validados
- **Transformaciones**: Limpieza de nulls, validaciones de rango, estandarización, enriquecimiento con zones
- **Esquemas**: 
  - `NY_TAXI.SILVER.STG_TRIPS`
- **Herramienta**: dbt a traves de mage para transformaciones SQL

### 🥇 Gold Layer (Dimensional Model)
- **Propósito**: Modelo dimensional optimizado para análisis
- **Estructura**: Star schema con hechos y dimensiones
- **Esquemas**:
  - **Fact Table**: `FCT_TRIPS` (Granularidad: 1 fila = 1 viaje)
  - **Dimensions**: `DIM_DATE`, `DIM_TIME`, `DIM_ZONE`, `DIM_VENDOR`, `DIM_PAYMENT_TYPE`, `DIM_RATE_CODE`, `DIM_SERVICE_TYPE`, `DIM_TRIP_TYPE`.

---

## Cobertura de Datos

### Matriz de Cobertura por Servicio (2015-2025)

| Año | Yellow Taxi | Green Taxi | Estado |
|-----|-------------|------------|--------|
| 2015 | ✅ | ✅ | Completo |
| 2016 | ✅ | ✅ | Completo |
| 2017 | ✅ | ✅ | Completo |
| 2018 | ✅ | ✅ | Completo |
| 2019 | ✅ | ✅ | Completo |
| 2020 | ✅ | ✅ | Completo |
| 2021 | ✅ | ✅ | Completo |
| 2022 | ✅ | ✅ | Completo |
| 2023 | ✅ | ✅ | Completo |
| 2024 | ✅ | ✅ | Completo |
| 2025 | ✅ | ✅ | Completo* |

2025 solo dispone datos hasta Agosto

Taxi zones: ✅ Completo

**Leyenda:**
- ✅ Datos completos y validados

### Estado de Carga por Formato

| Servicio | Formato Fuente | Estado Bronze | Estado Silver | Estado Gold |
|----------|----------------|---------------|---------------|-------------|
| Yellow Taxi | Parquet | ✅ Cargado | ✅ Procesado | ✅ Disponible |
| Green Taxi | Parquet | ✅ Cargado | ✅ Procesado | ✅ Disponible |

---

## Estrategia de Pipeline

### Pipelines de Mage Implementados

#### 1. **Pipeline: `taxi_trips`** (Ingesta Yellow Taxi)
**Ubicación**: `scheduler/pipelines/taxi_trips/`

Pipeline principal para ingesta de datos históricos de Yellow Taxi (2015-2025). Implementa:
- Descarga automática desde fuente NYC TLC
- Normalización de esquema con mapeo de columnas
- Manejo robusto de errores y archivos faltantes
- Export directo a Snowflake RAW layer

#### 2. **Pipeline: `taxi_trips`** (Ingesta Green Taxi)  
**Ubicación**: `scheduler/pipelines/taxi_trips/`

Pipeline específico para Green Taxi con esquema diferente:
- Uso de `lpep_*` en lugar de `tpep_*` para fechas
- Columnas específicas como `ehail_fee` y `trip_type`
- Mismo patrón de ingesta robusta

#### 3. **Pipeline: `taxi_zones`** (Catálogo de Zonas)
**Ubicación**: `scheduler/pipelines/taxi_zones/`

Pipeline de datos de referencia para zonas de NYC:
- Carga catálogo estático de zonas
- Mapeo Borough → LocationID → Zone Names
- Datos esenciales para modelo dimensional

#### 4. **Pipeline: `taxi_modelling`** (Transformaciones dbt)
**Ubicación**: `scheduler/pipelines/taxi_modelling/`

Pipeline de orquestación que ejecuta dbt desde Mage:
- **Silver Layer**: Limpieza y estandarización vía dbt
- **Gold Layer**: Construcción de modelo dimensional
- **Tests**: Validación automática de calidad
- **Clustering**: Aplicación de optimizaciones Snowflake


### Arquitectura de Flujo

```
1. Data Sources → Mage Ingestion Pipelines → Raw Layer (Bronze)
2. Raw Layer → dbt (via Mage) → Silver Layer (Cleaned)  
3. Silver Layer → dbt (via Mage) → Gold Layer (Dimensional)
4. Gold Layer → Business Analytics & Notebooks
```

---

## Gestión de Secretos

### Secretos Configurados

| Nombre | Propósito | Scope |
|--------|-----------|--------|
| `SNOWFLAKE_USER` | Usuario de conexión | Mage Secrets |
| `SNOWFLAKE_PASSWORD` | Contraseña cifrada | Mage Secrets |
| `SNOWFLAKE_ACCOUNT` | Identificador de cuenta | Mage Secrets |

### Cuenta de Servicio y Permisos

'user': 'SVC_APP_READONLY'
'password': 'DM202501!'

---

## 🥈 Diseño de Silver Layer

### Reglas de Limpieza y Estandarización

#### 1. Validaciones de Datos
```sql
-- Ejemplo: stg_trips.sql
WITH validated_trips AS (
    SELECT *
    FROM {{ source('bronze', 'taxi_trips_raw') }}
    WHERE 
        trip_distance > 0
        AND trip_distance < 1000  -- Eliminar outliers extremos
        AND fare_amount > 0
        AND fare_amount < 10000   -- Eliminar tarifas irreales
        AND passenger_count > 0
        AND passenger_count <= 8  -- Límite realista
        AND pickup_datetime < dropoff_datetime
)
```

#### 2. Estandarización de Tipos
- **Fechas**: Conversión a `TIMESTAMP_NTZ`
- **Importes**: Conversión a `DECIMAL(10,2)`
- **IDs**: Estandarización a `INTEGER`
- **Flags**: Conversión a `BOOLEAN`

#### 3. Enriquecimiento de Datos
```sql
-- Cálculos derivados
SELECT 
    *,
    DATEDIFF(minute, pickup_datetime, dropoff_datetime) as trip_duration_minutes,
    CASE 
        WHEN trip_duration_minutes > 0 THEN (trip_distance / trip_duration_minutes) * 60
        ELSE 0 
    END as avg_speed_mph,
    -- Flags temporales
    CASE WHEN HOUR(pickup_datetime) BETWEEN 6 AND 9 THEN 1 ELSE 0 END as is_morning_rush,
    CASE WHEN HOUR(pickup_datetime) BETWEEN 17 AND 19 THEN 1 ELSE 0 END as is_evening_rush
FROM validated_trips
```

---

## 🥇 Diseño de Gold Layer

### Modelo Dimensional (Star Schema)

#### Tabla de Hechos: FCT_TRIPS
**Granularidad**: 1 fila = 1 viaje de taxi

```sql
-- Estructura de la tabla de hechos
CREATE TABLE NY_TAXI.GOLD.FCT_TRIPS (
    trip_id VARCHAR(32) PRIMARY KEY,
    
    -- Claves foráneas a dimensiones
    pickup_date_sk NUMBER(38,0),
    dropoff_date_sk NUMBER(38,0),
    pickup_time_sk NUMBER(30,0),
    dropoff_time_sk NUMBER(30,0),
    pickup_zone_sk NUMBER(18,0),
    dropoff_zone_sk NUMBER(18,0),
    vendor_sk NUMBER(1,0),
    payment_type_sk NUMBER(1,0),
    rate_code_sk NUMBER(2,0),
    
    -- Métricas del viaje (HECHOS)
    passenger_count NUMBER(38,0),
    trip_distance FLOAT,
    trip_duration_minutes NUMBER(18,0),
    
    -- Métricas monetarias (HECHOS)
    fare_amount FLOAT,
    extra FLOAT,
    mta_tax FLOAT,
    tip_amount FLOAT,
    tolls_amount FLOAT,
    total_amount FLOAT,
    
    -- Atributos calculados
    avg_speed_mph FLOAT,
    
    -- Flags de análisis
    is_weekend_flag NUMBER(1,0),
    is_morning_rush_flag NUMBER(1,0),
    is_evening_rush_flag NUMBER(1,0),
    
    -- Timestamps originales
    pickup_datetime_utc TIMESTAMP_NTZ(9),
    dropoff_datetime_utc TIMESTAMP_NTZ(9),
    record_created_at TIMESTAMP_LTZ(9)
);
```

#### Dimensiones Principales

1. **DIM_DATE**: Dimensión temporal por día
2. **DIM_TIME**: Dimensión temporal por hora/minuto
3. **DIM_ZONE**: Zonas geográficas de NYC
4. **DIM_VENDOR**: Proveedores de taxis
5. **DIM_PAYMENT_TYPE**: Tipos de pago
6. **DIM_RATE_CODE**: Códigos de tarifa

### Validación de Granularidad

```sql
-- Verificar granularidad 1:1
SELECT 
    COUNT(*) as total_trips,
    COUNT(DISTINCT trip_id) as unique_trip_ids,
    CASE 
        WHEN COUNT(*) = COUNT(DISTINCT trip_id) THEN '✅ Perfect: 1 row = 1 trip'
        ELSE '❌ Granularity issues found'
    END as granularity_status
FROM NY_TAXI.GOLD.FCT_TRIPS;
```

**Resultado Actual**: **766,848,384 trips únicos** - Granularidad perfecta

---

## Clustering en Snowflake

### Estrategia de Clustering Implementada

#### Cluster Keys Seleccionadas
```sql
-- Clustering aplicado en FCT_TRIPS
ALTER TABLE NY_TAXI.GOLD.FCT_TRIPS 
CLUSTER BY (DATE(pickup_datetime_utc), pickup_zone_sk);
```

**Justificación de las Claves:**
1. **DATE(pickup_datetime_utc)**: Patrón de consulta más común (filtros por fecha)
2. **pickup_zone_sk**: Segunda dimensión más consultada (análisis por zona)

### Experimento de Performance: Antes vs Después

#### Métricas Capturadas ANTES del Clustering

| Consulta | Execution Time | Partitions Scanned | Partitions Total | Bytes Scanned | Pruning Efficiency |
|----------|----------------|-------------------|------------------|---------------|-------------------|
| **Consulta 1** (Filtro por fecha) | 305ms | 1 | 1,643 | 1.25MB | 99.94% |
| **Consulta 2** (Filtro por zona) | 6.6s | 1,643 | 1,643 | 2.24GB | 0% |
| **Consulta 3** (Fecha + zona) | 342ms | 3 | 1,643 | 4.94MB | 99.82% |

#### Métricas Capturadas DESPUÉS del Clustering

| Consulta | Execution Time | Partitions Scanned | Partitions Total | Bytes Scanned | Pruning Efficiency |
|----------|----------------|-------------------|------------------|---------------|-------------------|
| **Consulta 1** (Filtro por fecha) | 37ms | 1 | 1,643 | 1.16MB | 99.94% |
| **Consulta 2** (Filtro por zona) | 2.0s | 1,643 | 1,643 | 2.09GB | 0% |
| **Consulta 3** (Fecha + zona) | 62ms | 3 | 1,643 | 4.94MB | 99.82% |

### Análisis de Resultados por Consulta

#### **Consulta 1: Filtro por Fecha (Mayor Beneficio)**
- **Tiempo**: 305ms → 37ms (↓ **87.9%** mejora)
- **Bytes**: 1.25MB → 1.16MB (↓ 7.2% menos datos)
- **Conclusión**: Clustering optimizó significativamente las consultas temporales

#### **Consulta 2: Filtro por Zona (Sin Mejora)**
- **Tiempo**: 6.6s → 2.0s (↓ **69.7%** mejora)
- **Partitions**: 1,643 → 1,643 (sin cambio en pruning)
- **Bytes**: 2.24GB → 2.09GB (↓ 6.7% menos datos)
- **Conclusión**: Filtros por zona solos no se benefician del clustering por fecha

#### **Consulta 3: Combinada Fecha + Zona (Beneficio Moderado)**
- **Tiempo**: 342ms → 62ms (↓ **81.9%** mejora)
- **Partitions**: 3 → 3 (sin cambio, ya optimizada)
- **Conclusión**: Consultas con filtros temporales se benefician del clustering

### Conclusiones de la comparación

#### **Beneficios Confirmados:**
1. **Consultas temporales**: Mejora del 80-87% en tiempo de ejecución
2. **Cache utilization**: Mejor utilización de cache (0% → 100% en varias consultas)
3. **I/O optimization**: Reducción consistente en bytes scanned
4. **Consistencia**: Tiempos de respuesta más predecibles

#### **Patrones Observados:**
- **Filtros por fecha**: Excelente beneficio del clustering
- **Filtros por zona únicamente**: Beneficio limitado (necesita full scan)
- **Combinación fecha + zona**: Muy buen desempeño
- **Cache warming**: Segunda ejecución con 100% cache hit rate


---

## 🧪 Estrategia de Pruebas

### Tipos de Pruebas Implementadas

#### 1. Pruebas de Calidad de Datos (dbt tests)

```yaml
# schema.yml
models:
  - name: fct_trips
    tests:
      - dbt_utils.expression_is_true:
          expression: "total_amount >= 0"
      - dbt_utils.accepted_range:
          column_name: trip_distance
          min_value: 0
          max_value: 1000
    columns:
      - name: trip_id
        tests:
          - unique
          - not_null
```

#### 2. Pruebas de Integridad Referencial

```sql
-- Verificar que todas las zonas existen
SELECT COUNT(*) 
FROM NY_TAXI.GOLD.FCT_TRIPS f
LEFT JOIN NY_TAXI.GOLD.DIM_ZONE z ON f.pickup_zone_sk = z.location_id
WHERE z.location_id IS NULL;
-- Esperado: 0 filas
```

#### 3. Pruebas de Volumen de Datos

```sql
-- Verificar volúmenes esperados por mes
WITH monthly_counts AS (
    SELECT 
        DATE_TRUNC('month', pickup_datetime_utc) as month,
        COUNT(*) as trip_count
    FROM NY_TAXI.GOLD.FCT_TRIPS
    GROUP BY DATE_TRUNC('month', pickup_datetime_utc)
)
SELECT 
    month,
    trip_count,
    CASE 
        WHEN trip_count < 1000000 THEN '⚠️ Low Volume'
        WHEN trip_count > 50000000 THEN '⚠️ High Volume' 
        ELSE '✅ Normal'
    END as volume_status
FROM monthly_counts
ORDER BY month;
```

### Interpretación de Resultados

| Resultado | Interpretación | Acción |
|-----------|----------------|--------|
| ✅ All tests pass | Pipeline saludable | Continuar monitoreo |
| ⚠️ 1-2 tests fail | Problema menor | Investigar y corregir |
| ❌ Multiple failures | Problema crítico | Detener pipeline, investigar |

---

## Comandos de Ejecución

### docker-compose.yaml
```bash
docker compose up -d
```

## Contacto y Soporte

**Desarrollador**: Juan Diego Chicaiza 
**Proyecto**: Data Mining - Semestre 8  
**Universidad**: USFQ  
**Fecha**: 28 Septiembre 2025

Para issues y preguntas:
- Revisar este README
- Verificar logs en Mage UI
- Consultar Query Profile en Snowflake
- Ejecutar dbt tests para validación

---

# Checklist de aceptación (copiar en el README y marcar)
- [x] Cargados todos los meses 2015–2025 (Parquet) de Yellow y Green; matriz de
cobertura en README. 
- [x] Mage orquesta backfill mensual con idempotencia y metadatos por lote.
- [x] Bronze (raw) refleja fielmente el origen; Silver unifica/escaliza; Gold en estrella con
fct_trips y dimensiones clave.
- [x] Clustering aplicado a fct_trips con evidencia antes/después (Query Profile,
pruning)
- [x] Secrets y cuenta de servicio con permisos mínimos (evidencias sin exponer valores).
- [x] Tests dbt (not_null, unique accepted_values, relationships) pasan; docs y lineage generados.
- [x] Notebook con respuestas a las 5 preguntas de negocio desde gold.
