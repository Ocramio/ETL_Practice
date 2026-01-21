
import azure.functions as func
from secret import get_secret
import logging as lg
from data_gathering import transform_data
from sqlalchemy import create_engine
import urllib
from sqlalchemy.dialects.mssql import DATETIME2

app = func.FunctionApp(http_auth_level=func.AuthLevel.FUNCTION)

@app.route(route="data_ingest_bronze")
def data_ingest_bronze(req: func.HttpRequest) -> func.HttpResponse:
    lg.info("Initializing the function")

    # Buscando variáveis de acesso no Key Vault
    lg.info("Getting information from Key Vault")
    server = get_secret("SqlServer")
    database = get_secret("SqlDatabasePrice")
    username = get_secret("SqlUser")
    password = get_secret("SqlPassword")
    driver = "{ODBC Driver 18 for SQL Server}"
    
    lg.info("Transforming data to load on Azure")
    tables_dict = transform_data()

    # Conectando ao Azure SQL Database
    lg.info("Connecting to Azure SQL Database")
    try:
        params = urllib.parse.quote_plus(
            f"DRIVER={driver}; SERVER={server}; DATABASE={database}; UID={username};PWD={password}"
        )

        engine = create_engine(f"mssql+pyodbc:///?odbc_connect={params}", fast_executemany=True)
        
        dtype = {
            "ingestion_timestamp": DATETIME2(precision=3)
        }
    
        lg.info("Inserting data on Azure SQL Database")
        for name_table, table in list(tables_dict.items()):
            table.to_sql(name_table, con=engine, if_exists="replace",dtype= dtype, index= False, schema="bronze")

        return func.HttpResponse("Connection and tables creation successfully executed!", status_code=200)
    except Exception as e:
        return func.HttpResponse(f"Error: {e}", status_code=500)

