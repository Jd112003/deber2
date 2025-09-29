# data_exporter.py
from mage_ai.settings.repo import get_repo_path
from mage_ai.io.config import ConfigFileLoader
from mage_ai.io.snowflake import Snowflake
from pandas import DataFrame
from os import path

if 'data_exporter' not in globals():
    from mage_ai.data_preparation.decorators import data_exporter


@data_exporter
def export_data_to_snowflake(df: DataFrame, **kwargs) -> None:
    """
    Exporta el DataFrame recibido a Snowflake.
    Configuración tomada de io_config.yaml
    """
    table_name = 'ZONES_TRIPDATA'
    database = 'NY_TAXI'
    schema = 'RAW'
    config_path = path.join(get_repo_path(), 'io_config.yaml')
    config_profile = 'default'

    with Snowflake.with_config(ConfigFileLoader(config_path, config_profile)) as loader:
        loader.export(
            df,
            table_name,
            database,
            schema,
            if_exists='append',  # 🔑 agregamos mes a mes
        )
    print(f"✅ Exportado {len(df)} filas a {database}.{schema}.{table_name}")
