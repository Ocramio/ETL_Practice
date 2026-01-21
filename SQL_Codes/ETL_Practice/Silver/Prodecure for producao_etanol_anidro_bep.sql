CREATE OR ALTER PROCEDURE to_silver_producao_etanol_anidro_bep AS
BEGIN

    SET NOCOUNT ON;

    IF OBJECT_ID('silver.producao_etanol_anidro_bep','U') IS NULL
    BEGIN
        CREATE TABLE silver.producao_etanol_anidro_bep(
            producao_etanol_anidro_bep_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
            dt_producao_etanol_anidro_bep DATE NOT NULL,
            ano_producao_etanol_anidro_bep AS YEAR(dt_producao_etanol_anidro_bep) PERSISTED,
            mes_producao_etanol_anidro_bep AS MONTH(dt_producao_etanol_anidro_bep) PERSISTED,
            tx_produto VARCHAR(255) NOT NULL,
            tx_unidade VARCHAR(255) NOT NULL,
            tx_regiao VARCHAR(255) NOT NULL,
            tx_estado VARCHAR(255) NOT NULL,
            vl_producao_etanol_anidro_bep FLOAT,
            load_date DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
            hash_producao_etanol_anidro_bep VARBINARY(32) NOT NULL,
            hash_diff VARBINARY(32) NOT NULL,
			CONSTRAINT UQ_producao_etanol_anidro_bep UNIQUE (hash_producao_etanol_anidro_bep)
        );

        DECLARE @cols TABLE (
			coluna SYSNAME,
			descricao NVARCHAR(400)
		);

		INSERT INTO @cols VALUES
		('producao_etanol_anidro_bep_id', 'Identificador único da linha'),
        ('hash_producao_etanol_anidro_bep', 'Hash determinístico da chave de negócio da produção de etanol anidro'),
        ('dt_producao_etanol_anidro_bep', 'Data de referência da produção de etanol anidro'),
        ('ano_producao_etanol_anidro_bep', 'Ano de referência da produção de etanol anidro'),
        ('mes_producao_etanol_anidro_bep', 'Mês de referência da produção de etanol anidro'),
        ('tx_produto', 'Nome do produto produzido'),
        ('tx_unidade', 'Unidade de medida da produção de etanol anidro'),
        ('tx_regiao', 'Região geográfica da produção'),
        ('tx_estado', 'Estado onde ocorreu a produção'),
        ('vl_producao_etanol_anidro_bep', 'Volume de produção de etanol anidro no período'),
        ('load_date', 'Data e hora da carga do registro na camada Silver'),
        ('hash_diff', 'Hash para verificação de alterações nos atributos da linha')

		DECLARE @sql NVARCHAR(MAX) = N'';

		SELECT @sql += N'
		EXEC sys.sp_addextendedproperty 
			@name = N''MS_Description'',
			@value = N''' + descricao + ''',
			@level0type = N''SCHEMA'', @level0name = N''silver'',
			@level1type = N''TABLE'',  @level1name = N''producao_etanol_anidro_bep'',
			@level2type = N''COLUMN'', @level2name = N''' + coluna + ''';'
		FROM @cols;

		EXEC sp_executesql @sql;
    END;

    WITH bronze_union AS (
        SELECT
            PRODUTO, UNIDADE, ANO, REGIAO, ESTADO,
            [JAN], [FEV], [MAR], [ABR], [MAI], [JUN],
            [JUL], [AGO], [SET], [OUT], [NOV], [DEZ]
        FROM [BRONZE].[producao_etanol_anidro_bep_2012_2018]
        UNION ALL
        SELECT
            PRODUTO, UNIDADE, ANO, REGIAO, ESTADO,
            [JAN], [FEV], [MAR], [ABR], [MAI], [JUN],
            [JUL], [AGO], [SET], [OUT], [NOV], [DEZ]
        FROM [BRONZE].[producao_etanol_anidro_bep_2019]
    ),
    unpivot_table AS (
        SELECT
            DATEFROMPARTS(CAST([ANO] AS INT), 
                CASE mes
                    WHEN 'JAN' THEN 1
                    WHEN 'FEV' THEN 2
                    WHEN 'MAR' THEN 3
                    WHEN 'ABR' THEN 4
                    WHEN 'MAI' THEN 5
                    WHEN 'JUN' THEN 6
                    WHEN 'JUL' THEN 7
                    WHEN 'AGO' THEN 8
                    WHEN 'SET' THEN 9
                    WHEN 'OUT' THEN 10
                    WHEN 'NOV' THEN 11
                    WHEN 'DEZ' THEN 12
                END, 1
                ) AS dt_producao_etanol_anidro_bep,
            TRY_CAST(UPPER(LTRIM(RTRIM(PRODUTO))) AS VARCHAR(255)) AS tx_produto,
            TRY_CAST(UPPER(LTRIM(RTRIM(UNIDADE))) AS VARCHAR(255)) AS tx_unidade,
            TRY_CAST(REPLACE(UPPER(LTRIM(RTRIM(REGIAO))), 'REGIAO', '') AS VARCHAR(255)) AS tx_regiao,
            TRY_CAST(UPPER(LTRIM(RTRIM(ESTADO))) AS VARCHAR(255)) AS tx_estado,
            TRY_CAST(REPLACE(vl_producao_etanol_anidro_bep,',','.') AS FLOAT) AS vl_producao_etanol_anidro_bep
        FROM bronze_union
        UNPIVOT (
            vl_producao_etanol_anidro_bep FOR mes IN (
                [JAN], [FEV], [MAR], [ABR], [MAI], [JUN],
                [JUL], [AGO], [SET], [OUT], [NOV], [DEZ]
            )
        ) u
    ), 
    hashes AS (
        SELECT 
            *,
            HASHBYTES(
                'SHA2_256',
                CONCAT_WS(
                    '|',
                    ISNULL(dt_producao_etanol_anidro_bep, CAST('1500-01-01' AS DATE)),
                    ISNULL(tx_produto, ''),
                    ISNULL(tx_unidade, ''),
                    ISNULL(tx_regiao, ''),
                    ISNULL(tx_estado, '')
                )
            ) AS hash_producao_etanol_anidro_bep,
            HASHBYTES(
                'SHA2_256',
                CONCAT_WS(
                    '|',
                    ISNULL(dt_producao_etanol_anidro_bep, CAST('1500-01-01' AS DATE)),
                    ISNULL(tx_produto, ''),
                    ISNULL(tx_unidade, ''),
                    ISNULL(tx_regiao, ''),
                    ISNULL(tx_estado, ''),
                    ISNULL(vl_producao_etanol_anidro_bep, -9999.0)
                )
            ) AS hash_diff
        FROM unpivot_table
    )

    MERGE INTO silver.producao_etanol_anidro_bep AS target
    USING hashes as source
    ON target.hash_producao_etanol_anidro_bep = source.hash_producao_etanol_anidro_bep

    WHEN MATCHED AND (
        target.hash_diff <> source.hash_diff
    )

    THEN UPDATE SET
        target.vl_producao_etanol_anidro_bep = source.vl_producao_etanol_anidro_bep,
        target.load_date = SYSDATETIME(),
        target.hash_diff = source.hash_diff
    

    WHEN NOT MATCHED BY TARGET
    THEN INSERT(
        hash_producao_etanol_anidro_bep,
        dt_producao_etanol_anidro_bep,
        tx_produto,
        tx_unidade,
        tx_regiao,
        tx_estado,
        vl_producao_etanol_anidro_bep,
        hash_diff
    )
    VALUES(
        source.hash_producao_etanol_anidro_bep,
        source.dt_producao_etanol_anidro_bep,
        source.tx_produto,
        source.tx_unidade,
        source.tx_regiao,
        source.tx_estado,
        source.vl_producao_etanol_anidro_bep,
        source.hash_diff
    );
    
END;


