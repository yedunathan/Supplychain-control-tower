#%%
from dotenv import load_dotenv
import os
from databricks import sql
from typing import Optional
from fastapi import HTTPException
load_dotenv('../.env')

#%%
# Database connection helper
def get_databricks_data(query: str, cache_key: Optional[str] = None, ttl_seconds=300):
    """Fetch data from Databricks with optional caching"""


    databricks_host = os.getenv("DATABRICKS_HOST")
    databricks_token = os.getenv("DATABRICKS_TOKEN")
    databricks_http_path = os.getenv("DATABRICKS_HTTP_PATH")
    print(databricks_host, databricks_token, databricks_http_path)

    if not all([databricks_host, databricks_token, databricks_http_path]):
        raise HTTPException(status_code=500, detail="Databricks credentials not configured")

    try:
        with sql.connect(
            server_hostname=databricks_host.replace("https://", ""),
            http_path=databricks_http_path,
            access_token=databricks_token
        ) as connection:
            with connection.cursor() as cursor:
                cursor.execute(query)
                df = cursor.fetchall_arrow().to_pandas()
                return df
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Database error: {str(e)}")

# COMMAND ----------
def get_batches():
    """Get list of unique batch IDs with product names (cached)"""
    catalog = os.getenv("DATABRICKS_CATALOG", "")
    schema = os.getenv("DATABRICKS_SCHEMA", "")

    table_name = f"{catalog}.{schema}.batch_events_v1"

    query = f"SELECT DISTINCT batch_id, product_name FROM {table_name}"
    df = get_databricks_data(query)
    return df.to_dict('records')
# COMMAND ----------
get_batches()

# COMMAND ----------
