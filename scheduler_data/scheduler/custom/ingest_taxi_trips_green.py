# Bloque Custom (único bloque del pipeline)
import pandas as pd
import gc
from os import path
from mage_ai.settings.repo import get_repo_path
from mage_ai.io.config import ConfigFileLoader
from mage_ai.io.snowflake import Snowflake

if 'custom' not in globals():
    from mage_ai.data_preparation.decorators import custom


@custom
def run(*args, **kwargs):
    # 11 años: 2015..2025
    START_YEAR = 2015
    END_YEAR = 2025

    DATABASE = 'NY_TAXI'
    SCHEMA = 'RAW'
    TABLE = 'GREEN_TRIPDATA'
    CONFIG_PATH = path.join(get_repo_path(), 'io_config.yaml')
    CONFIG_PROFILE = 'default'

    # Esquema EXACTO para GREEN taxi data (con todas las columnas posibles)
    table_cols = [
        'VendorID',
        'lpep_pickup_datetime',
        'lpep_dropoff_datetime',
        'store_and_fwd_flag',
        'RatecodeID',
        'PULocationID',
        'DOLocationID',
        'passenger_count',
        'trip_distance',
        'fare_amount',
        'extra',
        'mta_tax',
        'tip_amount',
        'tolls_amount',
        'ehail_fee',
        'improvement_surcharge',
        'total_amount',
        'payment_type',
        'trip_type',
        'congestion_surcharge',
        'cbd_congestion_fee',
    ]

    # Mapeo corregido para GREEN taxi data (incluyendo cbd_congestion_fee)
    rename_map = {
        'vendorid': 'VendorID',
        'lpep_pickup_datetime': 'lpep_pickup_datetime',
        'lpep_dropoff_datetime': 'lpep_dropoff_datetime',
        'store_and_fwd_flag': 'store_and_fwd_flag',
        'ratecodeid': 'RatecodeID',
        'pulocationid': 'PULocationID',
        'dolocationid': 'DOLocationID',
        'passenger_count': 'passenger_count',
        'trip_distance': 'trip_distance',
        'fare_amount': 'fare_amount',
        'extra': 'extra',
        'mta_tax': 'mta_tax',
        'tip_amount': 'tip_amount',
        'tolls_amount': 'tolls_amount',
        'ehail_fee': 'ehail_fee',
        'improvement_surcharge': 'improvement_surcharge',
        'total_amount': 'total_amount',
        'payment_type': 'payment_type',
        'trip_type': 'trip_type',
        'congestion_surcharge': 'congestion_surcharge',
        'cbd_congestion_fee': 'cbd_congestion_fee',
    }

    int_cols = ['VendorID','passenger_count','RatecodeID','PULocationID','DOLocationID','payment_type','trip_type']
    float_cols = ['trip_distance','fare_amount','extra','mta_tax','tip_amount','tolls_amount','ehail_fee','improvement_surcharge','total_amount','congestion_surcharge','cbd_congestion_fee']
    dt_cols = ['lpep_pickup_datetime','lpep_dropoff_datetime']

    def to_table_schema(df):
        # a) normaliza a minúsculas
        df.columns = [c.lower() for c in df.columns]
        # b) agrega faltantes esperados por la tabla
        for src in rename_map.keys():
            if src not in df.columns:
                df[src] = pd.NA
        # c) renombra a EXACTO como en Snowflake
        df = df.rename(columns=rename_map)
        # d) casteos
        for c in dt_cols:
            if c in df.columns:
                df[c] = pd.to_datetime(df[c], errors='coerce')
        for c in int_cols:
            if c in df.columns:
                df[c] = pd.to_numeric(df[c], errors='coerce').astype('Int64')
        for c in float_cols:
            if c in df.columns:
                df[c] = pd.to_numeric(df[c], errors='coerce')
        # e) solo columnas de la tabla y en orden
        return df[[c for c in table_cols]]

    # ...existing code...

    total_rows = 0
    skipped = []

    months = [f'{m:02d}' for m in range(1, 13)]
    with Snowflake.with_config(ConfigFileLoader(CONFIG_PATH, CONFIG_PROFILE)) as loader:
        for year in range(START_YEAR, END_YEAR + 1):
            for month in months:
                url = f'https://d37ci6vzurychx.cloudfront.net/trip-data/green_tripdata_{year}-{month}.parquet'
                print(f'📥 {year}-{month} -> {url}')
                try:
                    df = pd.read_parquet(url)
                except Exception as e:
                    msg = f'{year}-{month} download skipped: {e}'
                    print(f'⚠️ {msg}')
                    skipped.append(msg)
                    continue

                try:
                    df = to_table_schema(df)
                except Exception as e:
                    msg = f'{year}-{month} schema mapping error: {e}'
                    print(f'❌ {msg}')
                    skipped.append(msg)
                    del df; gc.collect()
                    continue

                try:
                    loader.export(df, TABLE, DATABASE, SCHEMA, if_exists='append')
                    rows = len(df)
                    total_rows += rows
                    print(f'✅ Exportado {year}-{month}: {rows} filas')
                except Exception as e:
                    msg = f'{year}-{month} export error: {e}'
                    print(f'❌ {msg}')
                    skipped.append(msg)
                finally:
                    del df
                    gc.collect()

    print(f'Fin. Filas totales: {total_rows}. Particiones con error/omitidas: {len(skipped)}')
    if skipped:
        for s in skipped:
            print(' -', s)
    return f'OK: {total_rows} filas'