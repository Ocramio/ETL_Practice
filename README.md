# 📊 Documentação do Projeto ETL
**Pipeline de Preços de Combustíveis, Dólar, Petróleo e Produção de Etanol Anidro no Brasil**  
**Autor: Marco Antônio Portilho Vasconcellos**  
**Data: 21/01/2026**  
**Versão: 1.0**  

---

## 1. Visão Geral

### 1.1 Objetivo
Construir um pipeline de engenharia de dados robusto, escalável e confiável para integrar e analisar séries históricas relacionadas ao mercado de combustíveis no Brasil, permitindo análises econômicas e energéticas ao longo do período de 2001 a 2019.

### 1.2 Escopo
- Preços mensais de combustíveis (ANP)
- Preços mensais do dólar comercial (USD/BRL)
- Preços mensais do petróleo Brent (USD)
- Produção mensal/anual de etanol anidro por estado e região
- Modelagem dimensional para consumo analítico

### Fora do escopo:
- Camada de visualização (dashboards)

### 1.3 Stakeholders
- Analistas de mercado de energia
- Economistas
- Times de dados (Analytics / BI)

---

## 2. Arquitetura da Solução

### 2.1 Visão Geral da Arquitetura
```
Postgree Database → Python(Azure Function) → Azure SQL Database (Bronze) → Azure Data Factory → TSQL → Azure SQL Database (Silver) → Azure Data Factory → TSQL → Azure SQL Database (Gold) → BI / Analytics
```

A arquitetura do pipeline foi projetada seguindo princípios de separação de responsabilidades, escalabilidade e governança, adotando o padrão Medallion Architecture (Bronze, Silver e Gold) para organizar o ciclo de vida dos dados desde a ingestão até o consumo analítico.

O fluxo inicia-se em um banco de dados PostgreSQL, que atua como sistema de origem (source of truth). A extração dos dados é realizada por meio de scripts Python executados via Azure Function, responsáveis por estabelecer a conexão com o PostgreSQL, realizar validações iniciais e carregar os dados brutos no Azure SQL Database – camada Bronze. Nesta etapa, os dados são armazenados com mínima ou nenhuma transformação, preservando sua forma original para fins de rastreabilidade e auditoria.

A partir da camada Bronze, o Azure Data Factory (ADF) é utilizado como ferramenta de orquestração, controlando a execução das etapas de transformação e a dependência entre os processos. As transformações são implementadas por meio de stored procedures em T-SQL, que promovem os dados para a camada Silver no Azure SQL Database. Nesta camada, são aplicadas regras de limpeza, padronização de tipos, tratamento de valores nulos, deduplicação e enriquecimento, resultando em dados estruturados e confiáveis.

Em seguida, o ADF orquestra uma nova etapa de transformação em T-SQL, responsável por consolidar e modelar os dados na camada Gold. A camada Gold segue princípios de modelagem dimensional, com tabelas de fatos e dimensões otimizadas para consultas analíticas, agregações e alto desempenho. Os dados nesta camada estão prontos para consumo por ferramentas de BI e analytics, sem necessidade de transformações adicionais.

Por fim, a camada Gold alimenta diretamente soluções de BI / Analytics, possibilitando análises históricas, dashboards e indicadores de negócio de forma eficiente, consistente e governada.

### 2.2 Ferramentas e Tecnologias

| Camada | Tecnologia |
|------|-----------|
| Ingestão | Python |
| Armazenamento | Azure SQL Database|
| Transformações | TSQL |
| Orquestração | Azure Data factory (V2)|
| Versionamento | GitHub |

---

## 3. Fontes de Dados

### 3.1 Fonte 1
- Nome: preco-dolar-mensal
- Tipo: Banco
- Frequência: Mensal
- Observações: Não possui chave Unique

### 3.2 Fonte 2
- Nome: preco-gasolina-mensal-2001-2012
- Tipo: Banco
- Frequência: Mensal
- Observações: Não possui chave Unique

### 3.3 Fonte 3
- Nome: preco-gasolina-mensal-2013-2019
- Tipo: Banco
- Frequência: Mensal
- Observações: Não possui chave Unique

### 3.4 Fonte 4
- Nome: preco-petroleo-mensal
- Tipo: Banco
- Frequência: Mensal
- Observações: Não possui chave Unique

### 3.5 Fonte 5
- Nome: producao-etanol-anidro-bep-2012-2018
- Tipo: Banco
- Frequência: Mensal
- Observações: Não possui chave Unique

### 3.6 Fonte 6
- Nome: producao-etanol-anidro-bep-2019
- Tipo: Banco
- Frequência: Mensal
- Observações: Não possui chave Unique

---

## 4. Camadas do Pipeline

### 4.1 Bronze (Raw Data)
- Objetivo: Armazenar dados brutos sem transformação
- Tipo de carga: Full
- Tratamentos aplicados: Todas as colunas armazenadas como STRING
- Metadados: source_file, raw_line, ingestion_timestamp

### 4.2 Silver (Dados Tratados)
- Conversão de tipos (STRING → NUMERIC / DATE)
- Padronização de datas e separadores decimais
- Limpeza de caracteres especiais (%, vírgulas)
- Inclusão de colunas ano, mes, load_date

### 4.3 Gold (Modelo Analítico)
- Modelo dimensional (fato e dimensão)
- Dados prontos para consumo analítico
- Otimizado para consultas OLAP

---

## 5. Modelagem de Dados

### 5.1 Diagrama de Dados
https://drive.google.com/file/d/1rB3FZ4YUUazy3dx15R7j5CwMqFqhSr0y/view?usp=sharing

### 5.2 Dicionário de Dados SILVER

#### Tabela: `preco_dolar_mensal`

| Coluna | Tipo | Descrição |
|------|-----|----------|
|preco_dolar_id|int|Identificador único da linha|
|dt_preco_dolar|date|Data de referência do preço do dólar|
|ano_preco_dolar|int|Ano de referência do preço do dólar|
|mes_preco_dolar|int|Mês de referência do preço do dólar|
|vl_ultimo_preco_dolar|float|Último preço do dólar no período|
|vl_abertura_preco_dolar|float|Preço de abertura do dólar no período|
|mx_preco_dolar|float|Preço máximo do dólar no período|
|mn_preco_dolar|float|Preço mínimo do dólar no período|
|pc_variacao|float|Variação percentual do dólar no período|
|load_date|datetime2|Data e hora da carga na camada Silver|
|hash_diff|varbinary|Hash para verificação de alterações|

#### Tabela: `preco_petroleo_mensal`

| Coluna|Tipo|Descrição|
|-------|----|---------|
|preco_petroleo_id|int|Identificador único da linha|
|dt_preco_petroleo|date|Data de referência do preço do dólar|
|ano_preco_petroleo|int|Ano de referência do preço do dólar|
|mes_preco_petroleo|int|Mês de referência do preço do dólar|
|vl_ultimo_preco_petroleo|float|Último preço do dólar no período|
|vl_abertura_preco_petroleo|float|Preço de abertura do dólar no período|
|mx_preco_petroleo|float|Preço máximo do dólar no período|
|mn_preco_petroleo|float|Preço mínimo do dólar no período|
|vl_volume_contratos_milhoes|float|Volume de negociação do ativo no mercado financeiro no período. Valores em milhões, correspondente à quantidade de contratos negociados.|
|pc_variacao|float|Variação percentual do dólar no período|
|load_date|datetime2|Data e hora da carga na camada Silver|
|hash_diff|varbinary|Hash para verificação de alterações|


#### Tabela: `preco_gasolina_mensal`

|Coluna|Tipo|Descrição|
|-------|----|---------|
|preco_gasolina_mensal_id|int|Identificador único da linha|
|dt_preco_gasolina_mensal|date|Data de referência do preço da gasolina|
|ano_preco_gasolina_mensal|int|Ano da referência do preço da gasolina|
|mes_preco_gasolina_mensal|int|Mês da referência do preço da gasolina|
|tx_produto|varchar|Nome do produto pesquisado|
|tx_regiao|varchar|Nome da região pesquisada|
|qt_postos_pesquisados|int|Quantidade de postos pesquisados|
|tx_unidade_de_medida|varchar|Unidade de medida do preço|
|vl_preco_medio_revenda|float|Preço médio de revenda da gasolina|
|ds_revenda|float|Desvio padrão do preço de revenda|
|mn_preco_revenda|float|Preço mínimo de revenda|
|mx_preco_revenda|float|Preço máximo de revenda|
|mg_media_revenda|float|Margem média de revenda|
|pc_coef_variacao_revenda|float|Coeficiente de variação de revenda|
|vl_preco_medio_distribuicao|float|Preço médio de distribuição|
|ds_distribuicao|float|Desvio padrão do preço de distribuição|
|mn_preco_distribuicao|float|Preço mínimo de distribuição|
|mx_preco_distribuicao|float|Preço máximo de distribuição|
|pc_coef_variacao_distribuicao|float|Coeficiente de variação da distribuição|
|load_date|datetime2|Data e hora da carga na camada Silver|
|hash_preco_gasolina_mensal|varbinary|Hash determinístico da linha para controle incremental|
|hash_diff|varbinary|Hash para verificação de alterações|


#### Tabela: `producao_etanol_anidro_bep`

|Coluna|Tipo|Descrição|
|-------|----|---------|
|producao_etanol_anidro_bep_id|int|Identificador único da linha|
|dt_producao_etanol_anidro_bep|date|Data de referência da produção de etanol anidro|
|ano_producao_etanol_anidro_bep|int|Ano de referência da produção de etanol anidro|
|mes_producao_etanol_anidro_bep|int|Mês de referência da produção de etanol anidro|
|tx_produto|varchar|Nome do produto produzido|
|tx_unidade|varchar|Unidade de medida da produção de etanol anidro|
|tx_regiao|varchar|Região geográfica da produção|
|tx_estado|varchar|Estado onde ocorreu a produção|
|vl_producao_etanol_anidro_bep|float|Volume de produção de etanol anidro no período|
|load_date|datetime2|Data e hora da carga do registro na camada Silver|
|hash_producao_etanol_anidro_bep|varbinary|Hash determinístico da chave de negócio da produção de etanol anidro|
|hash_diff|varbinary|Hash para verificação de alterações nos atributos da linha|

### 5.3 Dicionário de Dados GOLD

#### Tabela: `dim_geo`

|Coluna|Tipo|Descrição|
|-------|----|---------|
|geo_id|int|Identificador único da linha da dimensão geográfica|
|tx_regiao|varchar|Nome da região geográfica (ex.: NORTE, SUDESTE)|
|tx_estado|varchar|Sigla ou nome do estado correspondente, quando aplicável|
|tx_nivel_geo|varchar|Nível geográfico da linha: NACIONAL, REGIONAL ou ESTADUAL|

#### Tabela: `fact_precos_combustiveis_mensal`

|Coluna|Tipo|Descrição|
|-------|----|---------|
|preco_combustivel_mensal_id|int|Identificador único da linha da tabela de preços mensais de combustíveis|
|dt_preco_combustivel_mensal|date|Data de referência do preço do combustível (primeiro dia do mês)|
|ano_preco_combustivel_mensal|int|Ano da data de referência do preço|
|mes_preco_combustivel_mensal|int|Mês da data de referência do preço|
|tx_produto|varchar|Nome do produto pesquisado (ex.: GASOLINA COMUM, ETANOL HIDRATADO, DIESEL)|
|geo_id|int|Chave estrangeira para a dimensão geográfica (dim_geo) que indica região/estado/nacional|
|qt_postos_pesquisados|int|Quantidade de postos pesquisados para o preço do combustível|
|tx_unidade_de_medida|varchar|Unidade de medida do preço (ex.: R$/L, R$/m³)|
|vl_preco_medio_revenda|float|Preço médio de revenda do combustível|
|ds_revenda|float|Desvio padrão do preço de revenda|
|mn_preco_revenda|float|Preço mínimo de revenda registrado|
|mx_preco_revenda|float|Preço máximo de revenda registrado|
|mg_media_revenda|float|Margem média de revenda do combustível|
|pc_coef_variacao_revenda|float|Coeficiente de variação do preço de revenda|
|vl_preco_medio_distribuicao|float|Preço médio de distribuição do combustível|
|ds_distribuicao|float|Desvio padrão do preço de distribuição|
|mn_preco_distribuicao|float|Preço mínimo de distribuição registrado|
|mx_preco_distribuicao|float|Preço máximo de distribuição registrado|
|pc_coef_variacao_distribuicao|float|Coeficiente de variação do preço de distribuição|
|load_date|datetime2|Data e hora em que a linha foi carregada na camada Gold|
|hash_diff|varbinary|Hash para verificação de alterações|

#### Tabela: `fact_preco_dolar_mensal`

|Coluna|Tipo|Descrição|
|-------|----|---------|
|preco_dolar_id|int|Identificador único da linha da tabela fato de preços de dolar|
|dt_preco_dolar|date|Data de referência do preço do dolar (primeiro dia do mês ou dia específico de cotação)|
|ano_preco_dolar|int|Ano da data de referência do preço do dolar|
|mes_preco_dolar|int|Mês da data de referência do preço do dolar|
|vl_ultimo_preco_dolar|float|Último preço do dolar registrado no período|
|vl_abertura_preco_dolar|float|Preço de abertura do dolar no período|
|mx_preco_dolar|float|Preço máximo do dolar registrado no período|
|mn_preco_dolar|float|Preço mínimo do dolar registrado no período|
|pc_variacao|float|Variação percentual do preço do dolar em relação ao período anterior|
|load_date|datetime2|Data e hora em que o registro foi carregado ou atualizado na camada Gold|
|hash_diff|varbinary|Hash para verificação de alterações, gerado a partir dos valores da linha|

#### Tabela: `fact_preco_petroleo_mensal`

|Coluna|Tipo|Descrição|
|-------|----|---------|
|preco_petroleo_id|int|Identificador único da linha da tabela fato de preços de petróleo|
|dt_preco_petroleo|date|Data de referência do preço do petróleo (primeiro dia do mês ou dia específico de cotação)|
|ano_preco_petroleo|int|Ano da data de referência do preço do petróleo|
|mes_preco_petroleo|int|Mês da data de referência do preço do petróleo|
|vl_ultimo_preco_petroleo|float|Último preço do petróleo registrado no período|
|vl_abertura_preco_petroleo|float|Preço de abertura do petróleo no período|
|vl_volume_contratos_milhoes|float|Volume total de contratos negociados em milhões|
|mx_preco_petroleo|float|Preço máximo do petróleo registrado no período|
|mn_preco_petroleo|float|Preço mínimo do petróleo registrado no período|
|pc_variacao|float|Variação percentual do preço do petróleo em relação ao período anterior|
|load_date|datetime2|Data e hora em que o registro foi carregado ou atualizado na camada Gold|
|hash_diff|varbinary|Hash para verificação de alterações, gerado a partir dos valores da linha|

#### Tabela: `fact_producao_etanol_anidro_bep`

|Coluna|Tipo|Descrição|
|-------|----|---------|
|producao_etanol_anidro_bep_id|int|Identificador único da linha da tabela fato de produção de etanol anidro|
|dt_producao_etanol_anidro_bep|date|Data de referência da produção de etanol anidro (primeiro dia do mês)|
|ano_producao_etanol_anidro_bep|int|Ano da data de referência da produção de etanol anidro|
|mes_producao_etanol_anidro_bep|int|Mês da data de referência da produção de etanol anidro|
|geo_id|int|Chave estrangeira para a dimensão geográfica (dim_geo), indicando nível nacional, regional ou estadual|
|tx_produto|varchar|Nome do produto produzido (ex.: ETANOL ANIDRO)|
|tx_unidade|varchar|Unidade de medida da produção (ex.: m³, m³ BEP)|
|vl_producao_etanol_anidro_bep|float|Volume de produção BEP de etanol anidro em barris equivalentes de petróleo (BEP)|
|load_date|datetime2|Data e hora em que o registro foi carregado ou atualizado na camada Gold|
|hash_diff|varbinary|Hash para verificação de alterações|

---

## 6. Regras de Negócio e Transformações

### 6.1 Regras Gerais do Pipeline

O pipeline segue o modelo Medallion Architecture, onde cada camada tem responsabilidade bem definida.

Nenhuma transformação de negócio é aplicada na camada Bronze.

Todas as regras de limpeza, padronização e enriquecimento são determinísticas e reproduzíveis.

A integridade histórica dos dados é preservada (não há sobrescrita indevida).

### 6.2 Camada Bronze — Regras de Negócio

Os dados são ingeridos sem alterações semânticas em relação à origem.

Todas as colunas são armazenadas conforme recebidas da fonte.

Cada carga registra:

data/hora de carga (load_date)

origem do dado (source_system ou source_file)

Não é realizada deduplicação nesta camada.

Valores nulos, inconsistentes ou fora de padrão não são tratados na Bronze.

📌 Objetivo: rastreabilidade e auditoria.

### 6.3 Camada Silver — Regras de Negócio

Conversão explícita de tipos de dados (ex.: texto → numérico, texto → data).

Padronização de datas para o primeiro dia do mês quando a granularidade é mensal.

Tratamento de valores nulos:

- Campos métricos permanecem NULL quando o valor é desconhecido.

Remoção de duplicidades com base na chave natural da entidade.

Normalização de textos (produto, região, estado).

Criação de colunas derivadas:

- ano

- mês

Registros inválidos (datas ou valores impossíveis) são descartados ou corrigidos conforme regra explícita.

📌 Objetivo: dados limpos, consistentes e estruturados.

### 6.4 Camada Gold — Regras de Negócio

A camada Gold segue modelagem dimensional (fatos e dimensões).

Cada tabela fato possui granularidade claramente definida.

As cargas utilizam MERGE para garantir:

- Inserção de novos registros

- Atualização apenas quando há alteração relevante

O controle de mudanças é realizado por:

- Comparação direta de campos

- Hash de colunas de negócio (quando aplicável)

Valores nulos são preservados semanticamente (NULL ≠ 0).

Métricas calculadas seguem regras explícitas:

- Médias, variações e coeficientes são calculados apenas quando há dados suficientes.

As tabelas Gold são otimizadas para leitura analítica, não para escrita frequente.

📌 Objetivo: consumo analítico direto por BI e Analytics.

### 6.5 Regras Específicas de Carga Incremental

A carga incremental considera como critério:

Chave natural + período de referência

Um registro é atualizado apenas se:

- Algum campo de negócio for diferente do existente

- Registros idênticos não são reprocessados.

- A data de carga (load_date) é atualizada apenas em caso de alteração.

### 6.6 Regras de Qualidade de Dados

Chaves primárias não podem ser nulas.

Não são permitidos registros duplicados na camada Gold.

Métricas financeiras não podem assumir valores negativos, salvo exceções explícitas.

Validações de volume são realizadas entre Silver e Gold.

---

## 7. Próximos Passos e Melhorias

- Automatizar orquestração
- Criar testes automatizados
- Monitoramento do pipeline

---

## 8. Referências
- Pandas Documentation
- SQLAlchemy Documentation
- PostgreSQL Documentation
- Microsoft Azure Documentation
- Azure Data Factory Documentation
- Transact-SQL Reference