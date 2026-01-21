CREATE OR ALTER PROCEDURE to_silver_preco_gasolina_mensal AS 
BEGIN

    SET NOCOUNT ON;

    IF OBJECT_ID('silver.preco_gasolina_mensal') IS NULL
    BEGIN
        CREATE TABLE silver.preco_gasolina_mensal(
            preco_gasolina_mensal_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
            dt_preco_gasolina_mensal DATE NOT NULL,
            ano_preco_gasolina_mensal AS YEAR(dt_preco_gasolina_mensal) PERSISTED,
            mes_preco_gasolina_mensal AS MONTH(dt_preco_gasolina_mensal) PERSISTED,
            tx_produto VARCHAR(255),
            tx_regiao VARCHAR(255),
            qt_postos_pesquisados INT,
            tx_unidade_de_medida VARCHAR(50),
            vl_preco_medio_revenda FLOAT,
            ds_revenda FLOAT,
            mn_preco_revenda FLOAT,
            mx_preco_revenda FLOAT,
            mg_media_revenda FLOAT,
            pc_coef_variacao_revenda FLOAT,
            vl_preco_medio_distribuicao FLOAT,
            ds_distribuicao FLOAT,
            mn_preco_distribuicao FLOAT,
            mx_preco_distribuicao FLOAT,
            pc_coef_variacao_distribuicao FLOAT,
            load_date DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
            hash_preco_gasolina_mensal VARBINARY(32) NOT NULL,
            hash_diff VARBINARY(32) NOT NULL,
			CONSTRAINT UQ_preco_gasolina_mensal UNIQUE (hash_preco_gasolina_mensal)
        );

        DECLARE @cols TABLE (
			coluna SYSNAME,
			descricao NVARCHAR(400)
		);

		INSERT INTO @cols VALUES
		('preco_gasolina_mensal_id', 'Identificador único da linha'),
        ('hash_preco_gasolina_mensal', 'Hash determinístico da linha para controle incremental'),
        ('dt_preco_gasolina_mensal', 'Data de referência do preço da gasolina'),
        ('ano_preco_gasolina_mensal', 'Ano da referência do preço da gasolina'),
        ('mes_preco_gasolina_mensal', 'Mês da referência do preço da gasolina'),
        ('tx_produto', 'Nome do produto pesquisado'),
        ('tx_regiao', 'Nome da região pesquisada'),
        ('qt_postos_pesquisados', 'Quantidade de postos pesquisados'),
        ('tx_unidade_de_medida', 'Unidade de medida do preço'),
        ('vl_preco_medio_revenda', 'Preço médio de revenda da gasolina'),
        ('ds_revenda', 'Desvio padrão do preço de revenda'),
        ('mn_preco_revenda', 'Preço mínimo de revenda'),
        ('mx_preco_revenda', 'Preço máximo de revenda'),
        ('mg_media_revenda', 'Margem média de revenda'),
        ('pc_coef_variacao_revenda', 'Coeficiente de variação de revenda'),
        ('vl_preco_medio_distribuicao', 'Preço médio de distribuição'),
        ('ds_distribuicao', 'Desvio padrão do preço de distribuição'),
        ('mn_preco_distribuicao', 'Preço mínimo de distribuição'),
        ('mx_preco_distribuicao', 'Preço máximo de distribuição'),
        ('pc_coef_variacao_distribuicao', 'Coeficiente de variação da distribuição'),
        ('load_date', 'Data e hora da carga na camada Silver'),
        ('hash_diff', 'Hash para verificação de alterações')

		DECLARE @sql NVARCHAR(MAX) = N'';

		SELECT @sql += N'
		EXEC sys.sp_addextendedproperty 
			@name = N''MS_Description'',
			@value = N''' + descricao + ''',
			@level0type = N''SCHEMA'', @level0name = N''silver'',
			@level1type = N''TABLE'',  @level1name = N''preco_gasolina_mensal'',
			@level2type = N''COLUMN'', @level2name = N''' + coluna + ''';'
		FROM @cols;

		EXEC sp_executesql @sql;
    END;
    
    WITH bronze_union AS (
        SELECT 
            DATEFROMPARTS(YEAR([MÊS]), MONTH([MÊS]), DAY([MÊS])) AS dt_preco_gasolina_mensal,
            CAST(UPPER(LTRIM(RTRIM([PRODUTO]))) AS VARCHAR(255)) AS tx_produto,
            CAST(UPPER(LTRIM(RTRIM([REGIÃO]))) AS VARCHAR(255)) AS tx_regiao,
            CAST([NÚMERO DE POSTOS PESQUISADOS] AS INT) AS qt_postos_pesquisados,
            CAST(UPPER(LTRIM(RTRIM([UNIDADE DE MEDIDA]))) AS VARCHAR(50)) AS tx_unidade_de_medida,
            TRY_CAST(REPLACE([PRECO MÉDIO REVENDA], ',', '.') AS FLOAT) AS vl_preco_medio_revenda,
            TRY_CAST(REPLACE([DESVIO PADRÃO REVENDA], ',', '.') AS FLOAT) AS ds_revenda,
            TRY_CAST(REPLACE([PRECO MÍNIMO REVENDA], ',', '.') AS FLOAT) AS mn_preco_revenda,
            TRY_CAST(REPLACE([PRECO MÁXIMO REVENDA], ',', '.') AS FLOAT) AS mx_preco_revenda,
            TRY_CAST(REPLACE([MARGEM MÉDIA REVENDA], ',', '.') AS FLOAT) AS mg_media_revenda,
            TRY_CAST(REPLACE([COEF DE VARIAÇÃO REVENDA], ',', '.') AS FLOAT) AS pc_coef_variacao_revenda,
            TRY_CAST(REPLACE([PRECO MÉDIO DISTRIBUIÇÃO], ',', '.') AS FLOAT) AS vl_preco_medio_distribuicao,
            TRY_CAST(REPLACE([DESVIO PADRÃO DISTRIBUIÇÃO], ',', '.') AS FLOAT) AS ds_distribuicao,
            TRY_CAST(REPLACE([PRECO MÍNIMO DISTRIBUIÇÃO], ',', '.') AS FLOAT) AS mn_preco_distribuicao,
            TRY_CAST(REPLACE([PRECO MÁXIMO DISTRIBUIÇÃO], ',', '.') AS FLOAT) AS mx_preco_distribuicao,
            TRY_CAST(REPLACE([COEF DE VARIAÇÃO DISTRIBUIÇÃO], ',', '.') AS FLOAT) AS pc_coef_variacao_distribuicao 
        FROM [BRONZE].[preco_gasolina_mensal_2001_2012]
        UNION ALL
        SELECT  
            DATEFROMPARTS(YEAR([MÊS]), MONTH([MÊS]), DAY([MÊS])) AS dt_preco_gasolina_mensal,
            CAST(UPPER(LTRIM(RTRIM([PRODUTO]))) AS VARCHAR(255)) AS tx_produto,
            CAST(UPPER(LTRIM(RTRIM([REGIÃO]))) AS VARCHAR(255)) AS tx_regiao,
            CAST([NÚMERO DE POSTOS PESQUISADOS] AS INT) AS qt_postos_pesquisados,
            CAST(UPPER(LTRIM(RTRIM([UNIDADE DE MEDIDA]))) AS VARCHAR(50)) AS tx_unidade_de_medida,
            TRY_CAST(REPLACE([PREÇO MÉDIO REVENDA], ',', '.') AS FLOAT) AS vl_preco_medio_revenda,
            TRY_CAST(REPLACE([DESVIO PADRÃO REVENDA], ',', '.') AS FLOAT) AS ds_revenda,
            TRY_CAST(REPLACE([PREÇO MÍNIMO REVENDA], ',', '.') AS FLOAT) AS mn_preco_revenda,
            TRY_CAST(REPLACE([PREÇO MÁXIMO REVENDA], ',', '.') AS FLOAT) AS mx_preco_revenda,
            TRY_CAST(REPLACE([MARGEM MÉDIA REVENDA], ',', '.') AS FLOAT) AS mg_media_revenda,
            TRY_CAST(REPLACE([COEF DE VARIAÇÃO REVENDA], ',', '.') AS FLOAT) AS pc_coef_variacao_revenda,
            TRY_CAST(REPLACE([PREÇO MÉDIO DISTRIBUIÇÃO], ',', '.') AS FLOAT) AS vl_preco_medio_distribuicao,
            TRY_CAST(REPLACE([DESVIO PADRÃO DISTRIBUIÇÃO], ',', '.') AS FLOAT) AS ds_distribuicao,
            TRY_CAST(REPLACE([PREÇO MÍNIMO DISTRIBUIÇÃO], ',', '.') AS FLOAT) AS mn_preco_distribuicao,
            TRY_CAST(REPLACE([PREÇO MÁXIMO DISTRIBUIÇÃO], ',', '.') AS FLOAT) AS mx_preco_distribuicao,
            TRY_CAST(REPLACE([COEF DE VARIAÇÃO DISTRIBUIÇÃO], ',', '.') AS FLOAT) AS pc_coef_variacao_distribuicao
        FROM [BRONZE].[preco_gasolina_mensal_2013_2019]
    ), 
    hashes AS (
        SELECT
            *,
            HASHBYTES(
                'SHA2_256',
                CONCAT_WS(
                    '|',
                    YEAR(dt_preco_gasolina_mensal),
                    MONTH(dt_preco_gasolina_mensal),
                    tx_produto,
                    tx_regiao
                )
            ) AS hash_preco_gasolina_mensal,
            HASHBYTES(
                'SHA2_256',
                CONCAT_WS(
                    '|',
                    ISNULL(dt_preco_gasolina_mensal, CAST('1500-01-01' AS DATE)),
                    ISNULL(tx_produto, ''),
                    ISNULL(tx_regiao, ''), 
                    ISNULL(qt_postos_pesquisados, -9999),
                    ISNULL(tx_unidade_de_medida, ''),
                    ISNULL(vl_preco_medio_revenda, -9999.0),
                    ISNULL(ds_revenda, -9999.0),
                    ISNULL(mn_preco_revenda, -9999.0),
                    ISNULL(mx_preco_revenda, -9999.0),
                    ISNULL(mg_media_revenda, -9999.0),
                    ISNULL(pc_coef_variacao_revenda, -9999.0),
                    ISNULL(vl_preco_medio_distribuicao, -9999.0),
                    ISNULL(ds_distribuicao, -9999.0),
                    ISNULL(mn_preco_distribuicao, -9999.0),
                    ISNULL(mx_preco_distribuicao, -9999.0),
                    ISNULL(pc_coef_variacao_distribuicao, -9999.0)
                )
            ) AS hash_diff
        FROM bronze_union
    )

    MERGE INTO silver.preco_gasolina_mensal AS target
    USING hashes AS source
    ON target.hash_preco_gasolina_mensal = source.hash_preco_gasolina_mensal

    WHEN MATCHED AND( 
        target.hash_diff <> source.hash_diff
	)
	THEN UPDATE SET
        target.qt_postos_pesquisados = source.qt_postos_pesquisados, 
        target.tx_unidade_de_medida = source.tx_unidade_de_medida, 
        target.vl_preco_medio_revenda = source.vl_preco_medio_revenda, 
        target.ds_revenda = source.ds_revenda, 
        target.mn_preco_revenda = source.mn_preco_revenda, 
        target.mx_preco_revenda = source.mx_preco_revenda, 
        target.mg_media_revenda = source.mg_media_revenda, 
        target.pc_coef_variacao_revenda = source.pc_coef_variacao_revenda, 
        target.vl_preco_medio_distribuicao = source.vl_preco_medio_distribuicao, 
        target.ds_distribuicao = source.ds_distribuicao, 
        target.mn_preco_distribuicao = source.mn_preco_distribuicao, 
        target.mx_preco_distribuicao = source.mx_preco_distribuicao, 
        target.pc_coef_variacao_distribuicao = source.pc_coef_variacao_distribuicao,
		target.load_date = SYSDATETIME(),
        target.hash_diff = source.hash_diff

	WHEN NOT MATCHED BY TARGET
	THEN INSERT (
        hash_preco_gasolina_mensal,
        dt_preco_gasolina_mensal,
        tx_produto, 
        tx_regiao, 
        qt_postos_pesquisados, 
        tx_unidade_de_medida, 
        vl_preco_medio_revenda, 
        ds_revenda, 
        mn_preco_revenda, 
        mx_preco_revenda, 
        mg_media_revenda, 
        pc_coef_variacao_revenda, 
        vl_preco_medio_distribuicao, 
        ds_distribuicao, 
        mn_preco_distribuicao, 
        mx_preco_distribuicao, 
        pc_coef_variacao_distribuicao,
        hash_diff
    )
    VALUES (
        source.hash_preco_gasolina_mensal,
        source.dt_preco_gasolina_mensal,
        source.tx_produto, 
        source.tx_regiao, 
        source.qt_postos_pesquisados, 
        source.tx_unidade_de_medida, 
        source.vl_preco_medio_revenda, 
        source.ds_revenda, 
        source.mn_preco_revenda, 
        source.mx_preco_revenda, 
        source.mg_media_revenda, 
        source.pc_coef_variacao_revenda, 
        source.vl_preco_medio_distribuicao, 
        source.ds_distribuicao, 
        source.mn_preco_distribuicao, 
        source.mx_preco_distribuicao, 
        source.pc_coef_variacao_distribuicao,
        source.hash_diff
    );
END;


