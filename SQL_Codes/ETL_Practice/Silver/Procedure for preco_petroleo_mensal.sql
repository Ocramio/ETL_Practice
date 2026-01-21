CREATE OR ALTER PROCEDURE to_silver_preco_petroleo_mensal AS 
BEGIN

	SET NOCOUNT ON;

	IF OBJECT_ID('silver.preco_petroleo_mensal','U') IS NULL
	BEGIN
		CREATE TABLE silver.preco_petroleo_mensal(
		    preco_petroleo_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
			dt_preco_petroleo DATE NOT NULL,
			ano_preco_petroleo AS YEAR(dt_preco_petroleo) PERSISTED,
		    mes_preco_petroleo AS MONTH(dt_preco_petroleo) PERSISTED,
		    vl_ultimo_preco_petroleo FLOAT,
		    vl_abertura_preco_petroleo FLOAT,
		    mx_preco_petroleo FLOAT,
		    mn_preco_petroleo FLOAT,
            vl_volume_contratos_milhoes FLOAT,
		    pc_variacao FLOAT,
			load_date DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
			hash_diff VARBINARY(32) NOT NULL,
			CONSTRAINT UQ_preco_petroleo_mensal UNIQUE (dt_preco_petroleo)
		);

		DECLARE @cols TABLE (
			coluna SYSNAME,
			descricao NVARCHAR(400)
		);

		INSERT INTO @cols VALUES
		('preco_petroleo_id', 'Identificador único da linha'),
		('dt_preco_petroleo', 'Data de referência do preço do dólar'),
		('ano_preco_petroleo', 'Ano de referência do preço do dólar'),
		('mes_preco_petroleo', 'Mês de referência do preço do dólar'),
		('vl_ultimo_preco_petroleo', 'Último preço do dólar no período'),
		('vl_abertura_preco_petroleo', 'Preço de abertura do dólar no período'),
		('mx_preco_petroleo', 'Preço máximo do dólar no período'),
		('mn_preco_petroleo', 'Preço mínimo do dólar no período'),
        ('vl_volume_contratos_milhoes', 'Volume de negociação do ativo no mercado financeiro no período. Os valores são apresentados em milhões., 
        correspondente à quantidade de contratos negociados. Os valores são apresentados em milhões.'),
		('pc_variacao', 'Variação percentual do dólar no período'),
		('load_date', 'Data e hora da carga na camada Silver'),
		('hash_diff', 'Hash para verificação de alterações');

		DECLARE @sql NVARCHAR(MAX) = N'';

		SELECT @sql += N'
		EXEC sys.sp_addextendedproperty 
			@name = N''MS_Description'',
			@value = N''' + descricao + ''',
			@level0type = N''SCHEMA'', @level0name = N''silver'',
			@level1type = N''TABLE'',  @level1name = N''preco_petroleo_mensal'',
			@level2type = N''COLUMN'', @level2name = N''' + coluna + ''';'
		FROM @cols;

		EXEC sp_executesql @sql;
		
	END;
	
	WITH bronze_transformation AS (
		SELECT  
		    DATEFROMPARTS(
		        2000 + TRY_CAST(RIGHT([Data], 2) AS INT),
		        CASE UPPER(LEFT([Data], 3))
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
		    ) AS dt_preco_petroleo,
		    TRY_CAST(REPLACE([Último], ',', '.') AS FLOAT) AS vl_ultimo_preco_petroleo,
		    TRY_CAST(REPLACE([Abertura], ',', '.') AS FLOAT) AS vl_abertura_preco_petroleo,
		    TRY_CAST(REPLACE([Máxima], ',', '.') AS FLOAT) AS mx_preco_petroleo,
		    TRY_CAST(REPLACE([Mínima], ',', '.') AS FLOAT) AS mn_preco_petroleo,
            CASE
        		WHEN [Vol.] LIKE '%M' THEN TRY_CAST(REPLACE(REPLACE([Vol.], 'M', ''), ',', '.') AS FLOAT)
       			WHEN [Vol.] LIKE '%K' THEN (TRY_CAST(REPLACE(REPLACE([Vol.], 'K', ''), ',', '.') AS FLOAT) * 1000)/ 1000000
    		END AS vl_volume_contratos_milhoes, 
		    TRY_CAST(REPLACE(REPLACE([Var%], ',', '.'), '%', '') AS FLOAT) AS pc_variacao
		FROM bronze.preco_petroleo_mensal
	), hashes AS (
		SELECT
			*,
			HASHBYTES(
				'SHA2_256',
				CONCAT_WS(
					'|',
					ISNULL(dt_preco_petroleo, CAST('1500-01-01' AS DATE)),
					ISNULL(vl_ultimo_preco_petroleo,-9999.0),
					ISNULL(vl_abertura_preco_petroleo,-9999.0),
					ISNULL(mx_preco_petroleo,-9999.0),
					ISNULL(mn_preco_petroleo,-9999.0),
                    ISNULL(vl_volume_contratos_milhoes, -9999.0),
					ISNULL(pc_variacao,-9999.0)
				)
			) AS hash_diff
		FROM bronze_transformation
	)

	MERGE INTO silver.preco_petroleo_mensal AS target
	USING hashes AS source
	ON target.dt_preco_petroleo = source.dt_preco_petroleo 
	
	WHEN MATCHED AND( 
		target.hash_diff <> source.hash_diff
	)
	THEN UPDATE SET
		target.vl_ultimo_preco_petroleo = source.vl_ultimo_preco_petroleo,
		target.vl_abertura_preco_petroleo = source.vl_abertura_preco_petroleo,
		target.mx_preco_petroleo = source.mx_preco_petroleo,
		target.mn_preco_petroleo = source.mn_preco_petroleo,
		target.vl_volume_contratos_milhoes = source.vl_volume_contratos_milhoes,
		target.pc_variacao = source.pc_variacao,
		target.load_date = SYSDATETIME(),
		target.hash_diff = source.hash_diff

	WHEN NOT MATCHED BY TARGET
	THEN INSERT (
        dt_preco_petroleo,
        vl_ultimo_preco_petroleo,
        vl_abertura_preco_petroleo,
        mx_preco_petroleo,
        mn_preco_petroleo,
		vl_volume_contratos_milhoes,
        pc_variacao,
		hash_diff
    )
    VALUES (
        source.dt_preco_petroleo,
        source.vl_ultimo_preco_petroleo,
        source.vl_abertura_preco_petroleo,
        source.mx_preco_petroleo,
        source.mn_preco_petroleo,
		source.vl_volume_contratos_milhoes,
        source.pc_variacao,
		source.hash_diff
    );
		
	
END;