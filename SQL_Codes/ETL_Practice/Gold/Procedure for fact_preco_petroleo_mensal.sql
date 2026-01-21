CREATE OR ALTER PROCEDURE to_gold_fact_preco_petroleo_mensal AS 
BEGIN

    SET NOCOUNT ON;

    IF OBJECT_ID('gold.fact_preco_petroleo_mensal', 'U') IS NULL
    BEGIN
        CREATE TABLE gold.fact_preco_petroleo_mensal(
            preco_petroleo_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
			dt_preco_petroleo DATE NOT NULL,
			ano_preco_petroleo AS YEAR(dt_preco_petroleo) PERSISTED,
		    mes_preco_petroleo AS MONTH(dt_preco_petroleo) PERSISTED,
		    vl_ultimo_preco_petroleo FLOAT,
		    vl_abertura_preco_petroleo FLOAT,
            vl_volume_contratos_milhoes FLOAT,
		    mx_preco_petroleo FLOAT,
		    mn_preco_petroleo FLOAT,
		    pc_variacao FLOAT,
			load_date DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
			hash_diff VARBINARY(32) NOT NULL
        );

        DECLARE @cols TABLE (
			coluna SYSNAME,
			descricao NVARCHAR(400)
		);

		INSERT INTO @cols VALUES
		('preco_petroleo_id', 'Identificador único da linha da tabela fato de preços de petróleo'),
        ('dt_preco_petroleo', 'Data de referência do preço do petróleo (primeiro dia do mês ou dia específico de cotação)'),
        ('ano_preco_petroleo', 'Ano da data de referência do preço do petróleo'),
        ('mes_preco_petroleo', 'Mês da data de referência do preço do petróleo'),
        ('vl_ultimo_preco_petroleo', 'Último preço do petróleo registrado no período'),
        ('vl_abertura_preco_petroleo', 'Preço de abertura do petróleo no período'),
        ('vl_volume_contratos_milhoes', 'Volume total de contratos negociados em milhões'),
        ('mx_preco_petroleo', 'Preço máximo do petróleo registrado no período'),
        ('mn_preco_petroleo', 'Preço mínimo do petróleo registrado no período'),
        ('pc_variacao', 'Variação percentual do preço do petróleo em relação ao período anterior'),
        ('load_date', 'Data e hora em que o registro foi carregado ou atualizado na camada Gold'),
        ('hash_diff', 'Hash para verificação de alterações, gerado a partir dos valores da linha');

		DECLARE @sql NVARCHAR(MAX) = N'';

		SELECT @sql += N'
		EXEC sys.sp_addextendedproperty 
			@name = N''MS_Description'',
			@value = N''' + descricao + ''',
			@level0type = N''SCHEMA'', @level0name = N''gold'',
			@level1type = N''TABLE'',  @level1name = N''fact_preco_petroleo_mensal'',
			@level2type = N''COLUMN'', @level2name = N''' + coluna + ''';'
		FROM @cols;

		EXEC sp_executesql @sql;
    END;
    
    DECLARE @last_update DATETIME2;
    SELECT @last_update = MAX(load_date) FROM gold.fact_preco_petroleo_mensal;
    SET @last_update = ISNULL(@last_update, '1500-01-01');

    WITH gold_data AS (
        SELECT  
            s.preco_petroleo_id,
			s.dt_preco_petroleo,
			s.ano_preco_petroleo,
		    s.mes_preco_petroleo,
		    s.vl_ultimo_preco_petroleo,
		    s.vl_abertura_preco_petroleo,
            s.vl_volume_contratos_milhoes,
		    s.mx_preco_petroleo,
		    s.mn_preco_petroleo,
		    s.pc_variacao,
			SYSDATETIME() AS load_date,
            HASHBYTES(
                'SHA2_256',
                CONCAT_WS(
                    '|',
                    ISNULL(dt_preco_petroleo, CAST('1500-01-01' AS DATE)),
                    ISNULL(ano_preco_petroleo, -9999),
                    ISNULL(mes_preco_petroleo, -9999),
                    ISNULL(vl_ultimo_preco_petroleo, -9999.0),
                    ISNULL(vl_abertura_preco_petroleo, -9999.0),
                    ISNULL(vl_volume_contratos_milhoes, -9999.0),
                    ISNULL(mx_preco_petroleo, -9999.0),
                    ISNULL(mn_preco_petroleo, -9999.0),
                    ISNULL(pc_variacao, -9999.0)
                )
            ) AS hash_diff
        FROM SILVER.preco_petroleo_mensal s
        WHERE s.load_date > @last_update
    )

    MERGE INTO gold.fact_preco_petroleo_mensal AS target
    USING gold_data AS source
    ON target.preco_petroleo_id = source.preco_petroleo_id

    WHEN MATCHED AND (
        target.hash_diff <> source.hash_diff
    )

    THEN UPDATE SET
        target.dt_preco_petroleo = source.dt_preco_petroleo, 
        target.vl_ultimo_preco_petroleo = source.vl_ultimo_preco_petroleo, 
        target.vl_abertura_preco_petroleo = source.vl_abertura_preco_petroleo, 
        target.vl_volume_contratos_milhoes = source.vl_volume_contratos_milhoes, 
        target.mx_preco_petroleo = source.mx_preco_petroleo, 
        target.mn_preco_petroleo = source.mn_preco_petroleo, 
        target.pc_variacao = source.pc_variacao, 
        target.load_date = SYSDATETIME(),
        target.hash_diff = source.hash_diff 

    WHEN NOT MATCHED BY TARGET
    THEN INSERT (
        dt_preco_petroleo, 
        vl_ultimo_preco_petroleo, 
        vl_abertura_preco_petroleo, 
        vl_volume_contratos_milhoes, 
        mx_preco_petroleo, 
        mn_preco_petroleo, 
        pc_variacao, 
        load_date,
        hash_diff 
    )
    VALUES(
        source.dt_preco_petroleo, 
        source.vl_ultimo_preco_petroleo, 
        source.vl_abertura_preco_petroleo, 
        source.vl_volume_contratos_milhoes, 
        source.mx_preco_petroleo, 
        source.mn_preco_petroleo, 
        source.pc_variacao, 
        source.load_date,
        source.hash_diff 
    );

END;