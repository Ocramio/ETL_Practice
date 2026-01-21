CREATE OR ALTER PROCEDURE to_gold_preco_gasolina_mensal AS 
BEGIN

    SET NOCOUNT ON;

    IF OBJECT_ID('gold.fact_precos_combustiveis_mensal', 'U') IS NULL
    BEGIN
        CREATE TABLE gold.fact_precos_combustiveis_mensal(
            preco_combustivel_mensal_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
            dt_preco_combustivel_mensal DATE NOT NULL,
            ano_preco_combustivel_mensal AS YEAR(dt_preco_combustivel_mensal) PERSISTED,
            mes_preco_combustivel_mensal AS MONTH(dt_preco_combustivel_mensal) PERSISTED,
            tx_produto VARCHAR(255),
            geo_id INT NOT NULL,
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
            hash_diff VARBINARY(32) NOT NULL,
            CONSTRAINT FK_precos_combustiveis_mensal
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
		('preco_combustivel_mensal_id', 'Identificador único da linha da tabela de preços mensais de combustíveis'),
        ('dt_preco_combustivel_mensal', 'Data de referência do preço do combustível (primeiro dia do mês)'),
        ('ano_preco_combustivel_mensal', 'Ano da data de referência do preço'),
        ('mes_preco_combustivel_mensal', 'Mês da data de referência do preço'),
        ('tx_produto', 'Nome do produto pesquisado (ex.: GASOLINA COMUM, ETANOL HIDRATADO, DIESEL)'),
        ('geo_id', 'Chave estrangeira para a dimensão geográfica (dim_geo) que indica região/estado/nacional'),
        ('qt_postos_pesquisados', 'Quantidade de postos pesquisados para o preço do combustível'),
        ('tx_unidade_de_medida', 'Unidade de medida do preço (ex.: R$/L, R$/m³)'),
        ('vl_preco_medio_revenda', 'Preço médio de revenda do combustível'),
        ('ds_revenda', 'Desvio padrão do preço de revenda'),
        ('mn_preco_revenda', 'Preço mínimo de revenda registrado'),
        ('mx_preco_revenda', 'Preço máximo de revenda registrado'),
        ('mg_media_revenda', 'Margem média de revenda do combustível'),
        ('pc_coef_variacao_revenda', 'Coeficiente de variação do preço de revenda'),
        ('vl_preco_medio_distribuicao', 'Preço médio de distribuição do combustível'),
        ('ds_distribuicao', 'Desvio padrão do preço de distribuição'),
        ('mn_preco_distribuicao', 'Preço mínimo de distribuição registrado'),
        ('mx_preco_distribuicao', 'Preço máximo de distribuição registrado'),
        ('pc_coef_variacao_distribuicao', 'Coeficiente de variação do preço de distribuição'),
        ('load_date', 'Data e hora em que a linha foi carregada na camada Gold'),
        ('hash_diff', 'Hash para verificação de alterações')

		DECLARE @sql NVARCHAR(MAX) = N'';

		SELECT @sql += N'
		EXEC sys.sp_addextendedproperty 
			@name = N''MS_Description'',
			@value = N''' + descricao + ''',
			@level0type = N''SCHEMA'', @level0name = N''gold'',
			@level1type = N''TABLE'',  @level1name = N''fact_precos_combustiveis_mensal'',
			@level2type = N''COLUMN'', @level2name = N''' + coluna + ''';'
		FROM @cols;

		EXEC sp_executesql @sql;
    END;
    
    DECLARE @last_update DATETIME2;
    SELECT @last_update = MAX(load_date) FROM gold.fact_precos_combustiveis_mensal;
    SET @last_update = ISNULL(@last_update, '1500-01-01');

    WITH silver_data AS (
        SELECT  
            preco_gasolina_mensal_id,
            dt_preco_gasolina_mensal,
            ano_preco_gasolina_mensal,
            mes_preco_gasolina_mensal,
            tx_produto,
            tx_regiao,
            NULL AS tx_estado,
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
            load_date
        FROM SILVER.preco_gasolina_mensal
    ), regiao_data AS (
        SELECT * FROM gold.dim_geo    
    ), gold_data AS (
        SELECT  
            s.preco_gasolina_mensal_id AS preco_combustivel_mensal_id,
            s.dt_preco_gasolina_mensal AS dt_preco_combustivel_mensal,
            s.ano_preco_gasolina_mensal AS ano_preco_combustivel_mensal,
            s.mes_preco_gasolina_mensal AS mes_preco_combustivel_mensal,
            s.tx_produto,
            r.geo_id,
            s.qt_postos_pesquisados,
            s.tx_unidade_de_medida,
            s.vl_preco_medio_revenda,
            s.ds_revenda,
            s.mn_preco_revenda,
            s.mx_preco_revenda,
            s.mg_media_revenda,
            s.pc_coef_variacao_revenda,
            s.vl_preco_medio_distribuicao,
            s.ds_distribuicao,
            s.mn_preco_distribuicao,
            s.mx_preco_distribuicao,
            s.pc_coef_variacao_distribuicao,
            SYSDATETIME() AS load_date,
            HASHBYTES(
                'SHA2_256',
                CONCAT_WS(
                    '|',
                    ISNULL(s.dt_preco_gasolina_mensal, CAST('1500-01-01' AS DATE)),
                    ISNULL(s.tx_produto, ''),
                    ISNULL(s.qt_postos_pesquisados, -9999),
                    ISNULL(s.tx_unidade_de_medida, ''),
                    ISNULL(s.vl_preco_medio_revenda, -9999.0),
                    ISNULL(s.ds_revenda, -9999.0),
                    ISNULL(s.mn_preco_revenda, -9999.0),
                    ISNULL(s.mx_preco_revenda, -9999.0),
                    ISNULL(s.mg_media_revenda, -9999.0),
                    ISNULL(s.pc_coef_variacao_revenda, -9999.0),
                    ISNULL(s.vl_preco_medio_distribuicao, -9999.0),
                    ISNULL(s.ds_distribuicao, -9999.0),
                    ISNULL(s.mn_preco_distribuicao, -9999.0),
                    ISNULL(s.mx_preco_distribuicao, -9999.0),
                    ISNULL(s.pc_coef_variacao_distribuicao, -9999.0)
                )
            ) AS hash_diff
        FROM silver_data s
        LEFT JOIN regiao_data r 
        ON r.tx_regiao = s.tx_regiao AND r.tx_estado IS NULL
        WHERE s.load_date > @last_update
    )

    MERGE INTO gold.fact_precos_combustiveis_mensal AS target
    USING gold_data AS source
    ON target.preco_combustivel_mensal_id = source.preco_combustivel_mensal_id

    WHEN MATCHED AND (
        target.hash_diff <> source.hash_diff
    )

    THEN UPDATE SET
        target.dt_preco_combustivel_mensal = source.dt_preco_combustivel_mensal,
        target.tx_produto = source.tx_produto,
        target.geo_id = source.geo_id,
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
        dt_preco_combustivel_mensal,
        tx_produto,
        geo_id,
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
        load_date,
        hash_diff
    )
    VALUES(
        source.dt_preco_combustivel_mensal,
        source.tx_produto,
        source.geo_id,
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
        source.load_date,
        source.hash_diff
    );

END;