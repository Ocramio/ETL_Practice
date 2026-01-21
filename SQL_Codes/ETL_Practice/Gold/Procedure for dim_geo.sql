CREATE OR ALTER PROCEDURE to_gold_dim_geo AS 
BEGIN

    SET NOCOUNT ON;

    IF OBJECT_ID('gold.dim_geo','U') IS NULL
    BEGIN
        CREATE TABLE GOLD.dim_geo(
            geo_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
            tx_regiao VARCHAR(255),
            tx_estado VARCHAR(255),
            tx_nivel_geo VARCHAR(255) DEFAULT 'REGIONAL',
            CONSTRAINT chk_nivel_geo
                CHECK (tx_nivel_geo IN ('NACIONAL', 'REGIONAL', 'ESTADUAL'))
        )

        DECLARE @cols TABLE (
			coluna SYSNAME,
			descricao NVARCHAR(400)
		);

		INSERT INTO @cols VALUES
		('geo_id', 'Identificador único da linha da dimensão geográfica'),
        ('tx_regiao', 'Nome da região geográfica (ex.: NORTE, SUDESTE)'),
        ('tx_estado', 'Sigla ou nome do estado correspondente, quando aplicável'),
        ('tx_nivel_geo', 'Nível geográfico da linha: NACIONAL, REGIONAL ou ESTADUAL')

		DECLARE @sql NVARCHAR(MAX) = N'';

		SELECT @sql += N'
		EXEC sys.sp_addextendedproperty 
			@name = N''MS_Description'',
			@value = N''' + descricao + ''',
			@level0type = N''SCHEMA'', @level0name = N''gold'',
			@level1type = N''TABLE'',  @level1name = N''dim_geo'',
			@level2type = N''COLUMN'', @level2name = N''' + coluna + ''';'
		FROM @cols;

		EXEC sp_executesql @sql;

    END;

    WITH regions AS (
        SELECT DISTINCT tx_regiao, tx_estado
        FROM SILVER.producao_etanol_anidro_bep
        UNION
        SELECT DISTINCT tx_regiao, NULL AS tx_estado
        FROM SILVER.preco_gasolina_mensal
    ), geo_missing AS (
        SELECT 
            r.tx_regiao, 
            r.tx_estado,
            CASE 
                WHEN r.tx_estado IS NULL AND r.tx_regiao IS NULL THEN 'NACIONAL'
                WHEN r.tx_estado IS NULL THEN 'REGIONAL'
                ELSE 'ESTADUAL'
            END AS tx_nivel_geo
        FROM regions r
        LEFT JOIN GOLD.dim_geo d
            ON r.tx_regiao = d.tx_regiao
            AND ((r.tx_estado = d.tx_estado) OR (r.tx_estado IS NULL AND d.tx_estado IS NULL))
        WHERE d.geo_id IS NULL
    )

    INSERT INTO GOLD.dim_geo(tx_regiao, tx_estado, tx_nivel_geo)
    SELECT tx_regiao, tx_estado, tx_nivel_geo
    FROM geo_missing;
END;
