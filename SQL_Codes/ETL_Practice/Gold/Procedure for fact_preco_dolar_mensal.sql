CREATE OR ALTER PROCEDURE to_gold_fact_preco_dolar_mensal AS 
BEGIN

    SET NOCOUNT ON;

    IF OBJECT_ID('gold.fact_preco_dolar_mensal', 'U') IS NULL
    BEGIN
        CREATE TABLE gold.fact_preco_dolar_mensal(
            preco_dolar_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
			dt_preco_dolar DATE NOT NULL,
			ano_preco_dolar AS YEAR(dt_preco_dolar) PERSISTED,
		    mes_preco_dolar AS MONTH(dt_preco_dolar) PERSISTED,
		    vl_ultimo_preco_dolar FLOAT,
		    vl_abertura_preco_dolar FLOAT,
		    mx_preco_dolar FLOAT,
		    mn_preco_dolar FLOAT,
		    pc_variacao FLOAT,
			load_date DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
			hash_diff VARBINARY(32) NOT NULL
        );

        DECLARE @cols TABLE (
			coluna SYSNAME,
			descricao NVARCHAR(400)
		);

		INSERT INTO @cols VALUES
		('preco_dolar_id', 'Identificador único da linha da tabela fato de preços de dolar'),
        ('dt_preco_dolar', 'Data de referência do preço do dolar (primeiro dia do mês ou dia específico de cotação)'),
        ('ano_preco_dolar', 'Ano da data de referência do preço do dolar'),
        ('mes_preco_dolar', 'Mês da data de referência do preço do dolar'),
        ('vl_ultimo_preco_dolar', 'Último preço do dolar registrado no período'),
        ('vl_abertura_preco_dolar', 'Preço de abertura do dolar no período'),
        ('mx_preco_dolar', 'Preço máximo do dolar registrado no período'),
        ('mn_preco_dolar', 'Preço mínimo do dolar registrado no período'),
        ('pc_variacao', 'Variação percentual do preço do dolar em relação ao período anterior'),
        ('load_date', 'Data e hora em que o registro foi carregado ou atualizado na camada Gold'),
        ('hash_diff', 'Hash para verificação de alterações, gerado a partir dos valores da linha');

		DECLARE @sql NVARCHAR(MAX) = N'';

		SELECT @sql += N'
		EXEC sys.sp_addextendedproperty 
			@name = N''MS_Description'',
			@value = N''' + descricao + ''',
			@level0type = N''SCHEMA'', @level0name = N''gold'',
			@level1type = N''TABLE'',  @level1name = N''fact_preco_dolar_mensal'',
			@level2type = N''COLUMN'', @level2name = N''' + coluna + ''';'
		FROM @cols;

		EXEC sp_executesql @sql;
    END;
    
    DECLARE @last_update DATETIME2;
    SELECT @last_update = MAX(load_date) FROM gold.fact_preco_dolar_mensal;
    SET @last_update = ISNULL(@last_update, '1500-01-01');

    WITH gold_data AS (
        SELECT  
            s.preco_dolar_id,
			s.dt_preco_dolar,
			s.ano_preco_dolar,
		    s.mes_preco_dolar,
		    s.vl_ultimo_preco_dolar,
		    s.vl_abertura_preco_dolar,
		    s.mx_preco_dolar,
		    s.mn_preco_dolar,
		    s.pc_variacao,
			SYSDATETIME() AS load_date,
            HASHBYTES(
                'SHA2_256',
                CONCAT_WS(
                    '|',
                    ISNULL(dt_preco_dolar, CAST('1500-01-01' AS DATE)),
                    ISNULL(ano_preco_dolar, -9999),
                    ISNULL(mes_preco_dolar, -9999),
                    ISNULL(vl_ultimo_preco_dolar, -9999.0),
                    ISNULL(vl_abertura_preco_dolar, -9999.0),
                    ISNULL(mx_preco_dolar, -9999.0),
                    ISNULL(mn_preco_dolar, -9999.0),
                    ISNULL(pc_variacao, -9999.0)
                )
            ) AS hash_diff
        FROM SILVER.preco_dolar_mensal s
        WHERE s.load_date > @last_update
    )

    MERGE INTO gold.fact_preco_dolar_mensal AS target
    USING gold_data AS source
    ON target.preco_dolar_id = source.preco_dolar_id

    WHEN MATCHED AND (
        target.hash_diff <> source.hash_diff
    )

    THEN UPDATE SET
        target.dt_preco_dolar = source.dt_preco_dolar, 
        target.vl_ultimo_preco_dolar = source.vl_ultimo_preco_dolar, 
        target.vl_abertura_preco_dolar = source.vl_abertura_preco_dolar, 
        target.mx_preco_dolar = source.mx_preco_dolar, 
        target.mn_preco_dolar = source.mn_preco_dolar, 
        target.pc_variacao = source.pc_variacao, 
        target.load_date = SYSDATETIME(),
        target.hash_diff = source.hash_diff 

    WHEN NOT MATCHED BY TARGET
    THEN INSERT (
        dt_preco_dolar, 
        vl_ultimo_preco_dolar, 
        vl_abertura_preco_dolar, 
        mx_preco_dolar, 
        mn_preco_dolar, 
        pc_variacao, 
        load_date,
        hash_diff 
    )
    VALUES(
        source.dt_preco_dolar, 
        source.vl_ultimo_preco_dolar, 
        source.vl_abertura_preco_dolar,
        source.mx_preco_dolar, 
        source.mn_preco_dolar, 
        source.pc_variacao, 
        source.load_date,
        source.hash_diff 
    );

END;