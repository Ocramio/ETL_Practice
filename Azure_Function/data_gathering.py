import database as db
import pandas as pd
import datetime as dt

def transform_data():
    db_price = db.Database(database="price")
    db_production = db.Database(database="production")

    db_price_conn = db_price.set_connection()
    db_production_conn = db_production.set_connection()

    # Extracting data from on-premisses database
    df_preco_dolar_mensal = pd.read_sql(sql="SELECT * FROM public.preco_dolar_mensal;", con=db_price_conn)
    df_preco_gasolina_mensal_2001_2012 = pd.read_sql(sql="SELECT * FROM public.preco_gasolina_mensal_2001_2012;", con=db_price_conn)
    df_preco_gasolina_mensal_2013_2019 = pd.read_sql(sql="SELECT * FROM public.preco_gasolina_mensal_2013_2019;", con=db_price_conn)
    df_preco_petroleo_mensal = pd.read_sql(sql="SELECT * FROM public.preco_petroleo_mensal;", con=db_price_conn)
    df_producao_etanol_anidro_bep_2012_2018 = pd.read_sql(sql="SELECT * FROM public.producao_etanol_anidro_bep_2012_2018;", con=db_production_conn)
    df_producao_etanol_anidro_bep_2019 = pd.read_sql(sql="SELECT * FROM public.producao_etanol_anidro_bep_2019;", con=db_production_conn)

    # Transforming all columns to string 
    df_preco_dolar_mensal = df_preco_dolar_mensal.astype(str)
    df_preco_gasolina_mensal_2001_2012 = df_preco_gasolina_mensal_2001_2012.astype(str)
    df_preco_gasolina_mensal_2013_2019 = df_preco_gasolina_mensal_2013_2019.astype(str)
    df_preco_petroleo_mensal = df_preco_petroleo_mensal.astype(str)
    df_producao_etanol_anidro_bep_2012_2018 = df_producao_etanol_anidro_bep_2012_2018.astype(str)
    df_producao_etanol_anidro_bep_2019 = df_producao_etanol_anidro_bep_2019.astype(str)

    # Adding column source_file
    df_preco_dolar_mensal['source_file'] = "preco_dolar_mensal"
    df_preco_gasolina_mensal_2001_2012['source_file'] = "preco_gasolina_mensal_2001_2012"
    df_preco_gasolina_mensal_2013_2019['source_file'] = "preco_gasolina_mensal_2013_2019"
    df_preco_petroleo_mensal['source_file'] = "preco_petroleo_mensal"
    df_producao_etanol_anidro_bep_2012_2018['source_file'] = "producao_etanol_anidro_bep_2012_2018"
    df_producao_etanol_anidro_bep_2019['source_file'] = "producao_etanol_anidro_bep_2019"

    # Adding column ingestion_timestamp
    right_now = dt.datetime.now(dt.timezone.utc)

    df_preco_dolar_mensal['ingestion_timestamp'] = right_now
    df_preco_gasolina_mensal_2001_2012['ingestion_timestamp'] = right_now
    df_preco_gasolina_mensal_2013_2019['ingestion_timestamp'] = right_now
    df_preco_petroleo_mensal['ingestion_timestamp'] = right_now
    df_producao_etanol_anidro_bep_2012_2018['ingestion_timestamp'] = right_now
    df_producao_etanol_anidro_bep_2019['ingestion_timestamp'] = right_now

    # Removing duplicates
    df_preco_dolar_mensal = df_preco_dolar_mensal.drop_duplicates()
    df_preco_gasolina_mensal_2001_2012 = df_preco_gasolina_mensal_2001_2012.drop_duplicates(subset=["MÊS", "PRODUTO", "REGIÃO"])
    df_preco_gasolina_mensal_2013_2019 = df_preco_gasolina_mensal_2013_2019.drop_duplicates(subset=["MÊS", "PRODUTO", "REGIÃO"])
    df_preco_petroleo_mensal = df_preco_petroleo_mensal.drop_duplicates()
    df_producao_etanol_anidro_bep_2012_2018 = df_producao_etanol_anidro_bep_2012_2018.drop_duplicates(subset=["PRODUTO", "UNIDADE", "ANO", "REGIAO", "ESTADO"])
    df_producao_etanol_anidro_bep_2019 = df_producao_etanol_anidro_bep_2019.drop_duplicates(subset=["PRODUTO", "UNIDADE", "ANO", "REGIAO", "ESTADO"])


    # Creating a dictionary of tables
    tables_dict = {
        "preco_dolar_mensal" : df_preco_dolar_mensal, 
        "preco_gasolina_mensal_2001_2012" : df_preco_gasolina_mensal_2001_2012, 
        "preco_gasolina_mensal_2013_2019" : df_preco_gasolina_mensal_2013_2019, 
        "preco_petroleo_mensal" : df_preco_petroleo_mensal, 
        "producao_etanol_anidro_bep_2012_2018" : df_producao_etanol_anidro_bep_2012_2018, 
        "producao_etanol_anidro_bep_2019" : df_producao_etanol_anidro_bep_2019 
    }

    return tables_dict
