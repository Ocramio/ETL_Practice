CREATE OR ALTER PROCEDURE to_gold_fact_producao_etanol_anidro_bep AS 
BEGIN

    SET NOCOUNT ON;

    IF OBJECT_ID('gold.fact_producao_etanol_anidro_bep', 'U') IS NULL
    BEGIN
        CREATE TABLE gold.fact_producao_etanol_anidro_bep(
            producao_etanol_anidro_bep_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
            dt_producao_etanol_anidro_bep DATE NOT NULL,
            ano_producao_etanol_anidro_bep AS YEAR(dt_producao_etanol_anidro_bep) PERSISTED,
            mes_producao_etanol_anidro_bep AS MONTH(dt_producao_etanol_anidro_bep) PERSISTED,
            geo_id INT NOT NULL,
            tx_produto VARCHAR(255),
            tx_unidade VARCHAR(255),
            vl_producao_etanol_anidro_bep FLOAT,
            load_date DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
            hash_diff VARBINARY(32) NOT NULL,
            CONSTRAINT FK_regiao_producao_etanol_anidro_bep
                FOREIGN KEY (geo_id)
                REFERENCES gold.dim_geo(geo_id)
                ON DELETE CASCADE
                ON UPDATE CASCADE
        );

        DECLARE @cols TABLE (
			coluna SYSNAME,
			descricao NVARCHAR(400)
		);

		INSERT INTO @cols VALUES
		('producao_etanol_anidro_bep_id', 'Identificador único da linha da tabela fato de produção de etanol anidro'),
        ('dt_producao_etanol_anidro_bep', 'Data de referência da produção de etanol anidro (primeiro dia do mês)'),
        ('ano_producao_etanol_anidro_bep', 'Ano da data de referência da produção de etanol anidro'),
        ('mes_producao_etanol_anidro_bep', 'Mês da data de referência da produção de etanol anidro'),
        ('geo_id', 'Chave estrangeira para a dimensão geográfica (dim_geo), indicando nível nacional, regional ou estadual'),
        ('tx_produto', 'Nome do produto produzido (ex.: ETANOL ANIDRO)'),
        ('tx_unidade', 'Unidade de medida da produção (ex.: m³, m³ BEP)'),
        ('vl_producao_etanol_anidro_bep', 'Volume de produção bep de etanol anidro em barris equivalentes de petróleo (BEP)'),
        ('load_date', 'Data e hora em que o registro foi carregado ou atualizado na camada Gold'),
        ('hash_diff', 'Hash para verificação de alterações')

		DECLARE @sql NVARCHAR(MAX) = N'';

		SELECT @sql += N'
		EXEC sys.sp_addextendedproperty 
			@name = N''MS_Description'',
			@value = N''' + descricao + ''',
			@level0type = N''SCHEMA'', @level0name = N''gold'',
			@level1type = N''TABLE'',  @level1name = N''fact_producao_etanol_anidro_bep'',
			@level2type = N''COLUMN'', @level2name = N''' + coluna + ''';'
		FROM @cols;

		EXEC sp_executesql @sql;
    END;
    
    DECLARE @last_update DATETIME2;
    SELECT @last_update = MAX(load_date) FROM gold.fact_producao_etanol_anidro_bep;
    SET @last_update = ISNULL(@last_update, '1500-01-01');

    WITH silver_data AS (
        SELECT  
            producao_etanol_anidro_bep_id,
            dt_producao_etanol_anidro_bep,
            ano_producao_etanol_anidro_bep,
            mes_producao_etanol_anidro_bep,
            tx_produto,
            tx_unidade,
            tx_regiao,
            tx_estado,
            vl_producao_etanol_anidro_bep,
            load_date 
        FROM SILVER.producao_etanol_anidro_bep
    ), regiao_data AS (
        SELECT * FROM gold.dim_geo    
    ), gold_data AS (
        SELECT  
            s.producao_etanol_anidro_bep_id,
            s.dt_producao_etanol_anidro_bep,
            s.ano_producao_etanol_anidro_bep,
            s.mes_producao_etanol_anidro_bep,
            s.tx_produto,
            s.tx_unidade,
            r.geo_id,
            s.vl_producao_etanol_anidro_bep, 
            SYSDATETIME() AS load_date,
            HASHBYTES(
                'SHA2_256',
                CONCAT_WS(
                    '|',
                    ISNULL(dt_producao_etanol_anidro_bep, CAST('1500-01-01' AS DATE)),
                    ISNULL(tx_produto, ''),
                    ISNULL(tx_unidade, ''),
                    ISNULL(vl_producao_etanol_anidro_bep, -9999)
                )
            ) AS hash_diff
        FROM silver_data s
        LEFT JOIN regiao_data r 
        ON r.tx_regiao = s.tx_regiao AND r.tx_estado = s.tx_estado
        WHERE s.load_date > @last_update
    )

    MERGE INTO gold.fact_producao_etanol_anidro_bep AS target
    USING gold_data AS source
    ON target.producao_etanol_anidro_bep_id = source.producao_etanol_anidro_bep_id

    WHEN MATCHED AND (
        target.hash_diff <> source.hash_diff
    )

    THEN UPDATE SET
        target.dt_producao_etanol_anidro_bep = source.dt_producao_etanol_anidro_bep,
        target.tx_produto = source.tx_produto,
        target.tx_unidade = source.tx_unidade,
        target.geo_id = source.geo_id,
        target.vl_producao_etanol_anidro_bep = source.vl_producao_etanol_anidro_bep,
        target.load_date = SYSDATETIME(),
        target.hash_diff = source.hash_diff 

    WHEN NOT MATCHED BY TARGET
    THEN INSERT (
        dt_producao_etanol_anidro_bep,
        tx_produto,
        tx_unidade,
        geo_id,
        vl_producao_etanol_anidro_bep,
        load_date,
        hash_diff 
    )
    VALUES(
        source.dt_producao_etanol_anidro_bep,
        source.tx_produto,
        source.tx_unidade,
        source.geo_id,
        source.vl_producao_etanol_anidro_bep,
        source.load_date,
        source.hash_diff 
    );

END;