# data_loader.py
import pandas as pd

if 'data_loader' not in globals():
    from mage_ai.data_preparation.decorators import data_loader
if 'test' not in globals():
    from mage_ai.data_preparation.decorators import test


@data_loader
def load_data(*args, **kwargs):
    """
    Carga y EMITE (yield) un DataFrame por cada mes entre start_year y end_year.
    Ejemplo de kwargs:
      {'start_year': 2015, 'end_year': 2024}
    """
    start_year = int(kwargs.get('start_year', 2015))
    end_year = int(kwargs.get('end_year', 2025))
    months = [f'{m:02d}' for m in range(1, 13)]

    # Definimos un esquema “canónico” que funciona para 2015–2025.
    # Incluye columnas que existen en unos años y faltan en otros.
    canonical_cols = [
        'vendorid',
        'tpep_pickup_datetime',
        'tpep_dropoff_datetime',
        'passenger_count',
        'trip_distance',
        'ratecodeid',
        'store_and_fwd_flag',
        'pulocationid', 'dolocationid',               # En años recientes
        'pickup_longitude', 'pickup_latitude',        # En años antiguos
        'dropoff_longitude', 'dropoff_latitude',      # En años antiguos
        'payment_type',
        'fare_amount', 'extra', 'mta_tax',
        'tip_amount', 'tolls_amount',
        'improvement_surcharge', 'total_amount',
        'congestion_surcharge', 'airport_fee',
        'year', 'month',
    ]

    int_cols = ['vendorid','passenger_count','ratecodeid','pulocationid','dolocationid','payment_type']
    float_cols = [
        'trip_distance','fare_amount','extra','mta_tax','tip_amount',
        'tolls_amount','improvement_surcharge','total_amount',
        'congestion_surcharge','airport_fee',
        'pickup_longitude','pickup_latitude','dropoff_longitude','dropoff_latitude'
    ]
    dt_cols = ['tpep_pickup_datetime', 'tpep_dropoff_datetime']

    def normalize(df, year, month):
        df = df.copy()
        df.columns = [c.lower() for c in df.columns]

        # Asegura todas las columnas canónicas (excepto year/month que agregamos abajo)
        for c in canonical_cols:
            if c not in ('year', 'month') and c not in df.columns:
                df[c] = pd.NA

        # Tipos
        for c in dt_cols:
            if c in df.columns:
                df[c] = pd.to_datetime(df[c], errors='coerce')
        for c in int_cols:
            if c in df.columns:
                df[c] = pd.to_numeric(df[c], errors='coerce').astype('Int64')
        for c in float_cols:
            if c in df.columns:
                df[c] = pd.to_numeric(df[c], errors='coerce')

        df['year'] = int(year)
        df['month'] = int(month)

        # Orden consistente
        keep = [c for c in canonical_cols if c in df.columns]
        return df[keep]

    for year in range(start_year, end_year + 1):
        for month in months:
            url = f'https://d37ci6vzurychx.cloudfront.net/trip-data/yellow_tripdata_{year}-{month}.parquet'
            print(f"📥 Cargando {url}...")
            try:
                df = pd.read_parquet(url)
            except Exception as e:
                print(f"⚠️ Saltando {year}-{month}: {e}")
                continue

            df = normalize(df, year, month)
            print(f"✅ {year}-{month}: {df.shape[0]} filas")
            yield df


@test
def test_output(output, *args) -> None:
    # Este test se ejecuta por cada DataFrame emitido por el loader.
    assert output is not None, '❌ El DataFrame está vacío'
    assert not output.empty, '❌ No se cargaron filas'