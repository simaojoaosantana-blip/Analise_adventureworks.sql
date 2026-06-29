# 📊 Projeto de Portfólio: O que 3 anos de vendas da AdventureWorks revelam sobre o negócio

**Stack:** SQL Server + VS Code (extensão mssql)  
**Dataset:** AdventureWorksDW2014 (Microsoft) | Vendas de bicicletas e acessórios, 2010-2014  
**Objetivo:** Simular 5 análises de negócio reais (Financeiro, Compras, Marketing, CRM) e validar se cada query responde de fato à pergunta proposta

---

## 📖 O Contexto

Este projeto consiste em uma análise exploratória de dados em SQL Server, utilizando o banco de demonstração oficial da Microsoft (AdventureWorksDW2014). O objetivo não foi só escrever queries que rodam — foi validar, em cada etapa, se o resultado realmente responde à pergunta de negócio proposta no início da análise, e documentar honestamente quando não responde de primeira.

---

## 🔧 Fase 1: Correção e Refinamento das Queries

Antes de fechar a versão final, três problemas precisaram ser corrigidos:

### Problemas Encontrados:

❌ Bug de sintaxe no modelo RFM: `GROUP BY s CustomerKey` (um "s" sobrando, impedia a query de rodar)  
❌ `ORDER BY` em Produtos e Geografia ordenando por faturamento, quando a pergunta de negócio pedia margem e ticket médio  
❌ Coluna de e-mail exposta no resultado de RFM, sem necessidade

### Solução:

Corrigido o `GROUP BY`, ajustado o `ORDER BY` de cada análise para refletir a pergunta de negócio real, removido o e-mail do resultado final e adicionada uma camada de segmentação (`SegmentoCliente`) que traduz o score numérico do RFM em algo que a diretoria entende sem explicação.

✅ Script validado e pronto para gerar insights confiáveis

---

## 📊 Fase 2: Análises Exploratórias

### **1️⃣ Faturamento e Crescimento**

```sql
SELECT 
    D.CalendarYear AS Ano,
    D.MonthNumberOfYear AS NumeroMes,
    D.EnglishMonthName AS NomeMes,
    ROUND(SUM(S.SalesAmount), 2) AS FaturamentoTotal,
    COUNT(DISTINCT S.SalesOrderNumber) AS TotalPedidos,
    ROUND(SUM(S.SalesAmount) / COUNT(DISTINCT S.SalesOrderNumber), 2) AS TicketMedio
FROM FactInternetSales S
INNER JOIN DimDate D ON S.OrderDateKey = D.DateKey
GROUP BY D.CalendarYear, D.MonthNumberOfYear, D.EnglishMonthName
ORDER BY Ano ASC, NumeroMes ASC;
```

**Resultado (agregado por ano):**

| Ano | TotalPedidos | FaturamentoTotal | TicketMedioAnual |
|-----|-------------|-------------------|-----------------|
| 2011 | 2.216 | R$ 7.075.525,93 | R$ 3.192,93 |
| 2012 | 3.269 | R$ 5.842.485,20 | R$ 1.787,24 |
| 2013 | 21.289 | R$ 16.351.550,34 | R$ 768,08 |

**Insight:** Entre 2011 e 2013, o número de pedidos saltou **+861%**, e o faturamento cresceu **131%**. Só que o ticket médio despencou **76%** no mesmo período. A empresa não ficou mais fraca — vendeu muito mais — mas o mix de produto mudou bastante, passando a depender de itens mais baratos pra puxar volume.

**⚠️ Observação:** o último mês da base (janeiro/2014) aparece com ticket médio de só R$ 52,46 — provável corte de dado no meio do mês, não uma queda real de receita.

---

### **2️⃣ Produtos e Categorias**

```sql
SELECT 
    PC.EnglishProductCategoryName AS Categoria,
    PS.EnglishProductSubcategoryName AS Subcategoria,
    COUNT(S.SalesOrderNumber) AS TotalItensVendidos,
    ROUND(SUM(S.SalesAmount), 2) AS FaturamentoTotal,
    ROUND(SUM(S.SalesAmount) - SUM(S.TotalProductCost), 2) AS LucroTotal,
    ROUND(((SUM(S.SalesAmount) - SUM(S.TotalProductCost)) / SUM(S.SalesAmount)) * 100, 2) AS MargemLucroPercentual
FROM FactInternetSales S
INNER JOIN DimProduct P ON S.ProductKey = P.ProductKey
INNER JOIN DimProductSubcategory PS ON P.ProductSubcategoryKey = PS.ProductSubcategoryKey
INNER JOIN DimProductCategory PC ON PS.ProductCategoryKey = PC.ProductCategoryKey
GROUP BY PC.EnglishProductCategoryName, PS.EnglishProductSubcategoryName
ORDER BY MargemLucroPercentual DESC;
```

**Resultado (destaques):**

| Categoria | Subcategoria | FaturamentoTotal | MargemLucroPercentual |
|-----------|--------------|-------------------|----------------------|
| Accessories | Tires and Tubes | R$ 245.529,32 | 62,59% |
| Bikes | Mountain Bikes | R$ 9.952.759,56 | 45,35% |
| Bikes | Road Bikes | R$ 14.520.584,04 | 38,13% |
| Bikes | Touring Bikes | R$ 3.844.801,05 | 37,83% |
| Clothing | Shorts | R$ 71.319,81 | 62,59% |
| Clothing | Jerseys | R$ 172.950,68 | 23,00% |
| Clothing | Caps | R$ 19.688,10 | 23,00% |

**Insight:** a verdadeira "mina de ouro" não é quem fatura mais — é quem combina faturamento relevante com margem alta. **Mountain Bikes** supera Road Bikes nesse critério, mesmo Road Bikes faturando mais com margem inferior. Do outro lado, **Jerseys e Caps** vendem bem, mas têm margem de apenas 23%, bem abaixo dos 62%+ do resto do catálogo.

**Achado extra:** quase todos os acessórios e roupas têm margem quase idêntica (62,59% a 62,60%) — sinal de que o dataset usa uma fórmula fixa de markup, não uma margem que varia organicamente por produto.

---

### **3️⃣ Perfil do Cliente**

```sql
SELECT 
    CASE WHEN C.Gender = 'M' THEN 'Masculino' WHEN C.Gender = 'F' THEN 'Feminino' ELSE 'Não Informado' END AS Genero,
    CASE WHEN C.MaritalStatus = 'M' THEN 'Casado(a)' WHEN C.MaritalStatus = 'S' THEN 'Solteiro(a)' ELSE 'Não Informado' END AS EstadoCivil,
    COUNT(DISTINCT S.CustomerKey) AS TotalClientesUnicos,
    COUNT(S.SalesOrderNumber) AS TotalOrdensVenda,
    ROUND(SUM(S.SalesAmount), 2) AS FaturamentoTotal,
    ROUND(SUM(S.SalesAmount) / COUNT(DISTINCT S.SalesOrderNumber), 2) AS TicketMedio
FROM FactInternetSales S
INNER JOIN DimCustomer C ON S.CustomerKey = C.CustomerKey
GROUP BY C.Gender, C.MaritalStatus
ORDER BY FaturamentoTotal DESC;
```

**Resultado:**

| Genero | EstadoCivil | TotalClientesUnicos | FaturamentoTotal | TicketMedio |
|--------|-------------|---------------------|-------------------|-------------|
| Masculino | Casado(a) | 5.266 | R$ 7.920.357,37 | R$ 991,41 |
| Feminino | Solteiro(a) | 4.388 | R$ 7.546.600,31 | R$ 1.148,12 |
| Feminino | Casado(a) | 4.745 | R$ 7.267.018,37 | R$ 1.013,67 |
| Masculino | Solteiro(a) | 4.085 | R$ 6.624.701,17 | R$ 1.117,53 |

**Insight:** mulheres gastam mais por pedido que homens, independente do estado civil. Quem puxa o volume, porém, é outro grupo: **Homens Casados** têm o maior número de clientes (5.266) e de pedidos — mas o **menor ticket médio** de todos. Campanhas de frequência fazem sentido pra esse grupo; produtos premium se encaixam melhor no público feminino solteiro.

---

### **4️⃣ Análise Geográfica**

```sql
SELECT 
    G.EnglishCountryRegionName AS Pais,
    G.StateProvinceName AS Estado,
    G.City AS Cidade,
    COUNT(DISTINCT S.SalesOrderNumber) AS TotalPedidosUnicos,
    ROUND(SUM(S.SalesAmount), 2) AS FaturamentoTotal,
    ROUND(SUM(S.SalesAmount) / COUNT(DISTINCT S.SalesOrderNumber), 2) AS TicketMedio
FROM FactInternetSales S
INNER JOIN DimCustomer C ON S.CustomerKey = C.CustomerKey
INNER JOIN DimGeography G ON C.GeographyKey = G.GeographyKey
GROUP BY G.EnglishCountryRegionName, G.StateProvinceName, G.City
ORDER BY TicketMedio DESC;
```

**Resultado (Top 10):**

| Pais | Cidade | TotalPedidosUnicos | FaturamentoTotal | TicketMedio |
|------|--------|---------------------|-------------------|-------------|
| United Kingdom | London | 686 | R$ 802.810,30 | R$ 1.170,28 |
| France | Paris | 522 | R$ 539.725,80 | R$ 1.033,96 |
| Australia | Wollongong | 202 | R$ 338.913,47 | R$ 1.677,79 |
| Australia | Warrnambool | 203 | R$ 327.036,37 | R$ 1.611,02 |
| Australia | Bendigo | 201 | R$ 314.568,72 | R$ 1.565,02 |
| Australia | Goulburn | 200 | R$ 310.875,90 | R$ 1.554,38 |

**Insight:** Londres lidera em faturamento, mas cidades australianas menores como **Wollongong** e **Warrnambool** aparecem com ticket médio bem mais alto, mesmo com um décimo dos pedidos de Londres — exatamente o padrão de "poucas vendas, alto poder aquisitivo" que essa análise busca identificar.

**⚠️ Limitação:** este recorte está ordenado por faturamento total na extração original; o `ORDER BY TicketMedio DESC` da query corrigida pode revelar uma cidade com ticket ainda mais alto fora deste Top 10.

---

### **5️⃣ Segmentação RFM (Recência, Frequência, Valor Monetário)**

```sql
WITH BaseRFM AS (
    SELECT 
        CustomerKey,
        DATEDIFF(DAY, MAX(OrderDate), (SELECT MAX(OrderDate) FROM FactInternetSales)) AS Recencia,
        COUNT(DISTINCT SalesOrderNumber) AS Frequencia,
        SUM(SalesAmount) AS Monetario
    FROM FactInternetSales
    GROUP BY CustomerKey
),
ScoresRFM AS (
    SELECT 
        CustomerKey, Recencia, Frequencia, Monetario,
        NTILE(5) OVER (ORDER BY Recencia DESC) AS R_Score,
        NTILE(5) OVER (ORDER BY Frequencia ASC) AS F_Score,
        NTILE(5) OVER (ORDER BY Monetario ASC) AS M_Score
    FROM BaseRFM
)
SELECT TOP (100)
    C.FirstName + ' ' + ISNULL(C.LastName, '') AS NomeCliente,
    R.Recencia AS DiasDesdeAUltimaCompra,
    R.Frequencia AS TotalPedidos,
    ROUND(R.Monetario, 2) AS TotalGasto,
    (R.R_Score + R.F_Score + R.M_Score) AS ScoreTotalRFM,
    CASE 
        WHEN (R.R_Score + R.F_Score + R.M_Score) >= 12 THEN 'Cliente Campeao'
        WHEN (R.R_Score + R.F_Score + R.M_Score) >= 9  THEN 'Cliente Fiel'
        WHEN (R.R_Score + R.F_Score + R.M_Score) >= 6  THEN 'Cliente Atencao'
        ELSE 'Cliente em Risco'
    END AS SegmentoCliente
FROM ScoresRFM R
INNER JOIN DimCustomer C ON R.CustomerKey = C.CustomerKey
ORDER BY ScoreTotalRFM DESC, TotalGasto DESC;
```

**Resultado (Top 5 do ranking):**

| NomeCliente | DiasDesdeAUltimaCompra | TotalPedidos | TotalGasto | ScoreTotalRFM | SegmentoCliente |
|-------------|------------------------|--------------|------------|----------------|------------------|
| Nichole Nara | 69 | 5 | R$ 13.295,38 | 15 | Cliente Campeao |
| Margaret He | 70 | 5 | R$ 13.269,27 | 15 | Cliente Campeao |
| Rosa Hu | 68 | 5 | R$ 13.215,65 | 15 | Cliente Campeao |
| Lacey Zheng | 44 | 7 | R$ 11.248,46 | 15 | Cliente Campeao |
| Jordan Turner | 60 | 7 | R$ 11.200,77 | 15 | Cliente Campeao |

**⚠️ Descoberta Crítica:** os 100 primeiros clientes do ranking têm **nota máxima (15/15)** — ou seja, esse recorte captura só "Clientes Campeões", sem nenhum cliente intermediário aparecer. Mecânica natural do `NTILE(5)`, que divide a base em quintis: existem mais de 100 clientes nesse nível mais alto.

**Padrão interessante:** o que define o cliente campeão não é a frequência (a maioria fez só 3 a 4 pedidos) — é o valor gasto por compra.

**✅ Bônus de validação:** o faturamento total bateu exatamente entre as queries de Produtos e Perfil do Cliente — **R$ 29.358.677,22** nas duas — checagem cruzada simples que dá confiança de que os JOINs estão corretos.

---

## 💡 Insights Principais

✅ **Volume cresceu 861%, mas ticket médio caiu 76%** — mudança real no mix de produtos, não fraqueza financeira

✅ **Mountain Bikes é a verdadeira "mina de ouro"**, não Road Bikes — margem mais alta compensa menor faturamento bruto

✅ **Mulheres solteiras têm o maior ticket médio**, mas Homens Casados puxam o volume — estratégias de marketing diferentes para cada segmento

✅ **Cidades pequenas da Austrália superam Londres em ticket médio** — sinal de público de alto poder aquisitivo fora dos grandes centros

✅ **Cliente "Campeão" se define pelo valor gasto, não pela frequência** — a maioria comprou só 3-4 vezes

---

## ⚠️ Limitações Documentadas

📌 **Janeiro/2014 parece incompleto** — ticket médio de R$ 52,46 destoa de todos os outros meses; tratado como corte de dado, não queda real

📌 **Ranking geográfico ordenado por faturamento** na extração original — pode existir cidade com ticket ainda mais alto fora do Top 10 mostrado

📌 **Margem quase idêntica entre a maioria dos acessórios (62,59%-62,60%)** — sinal de markup fixo no dataset, não variação orgânica real de margem

📌 **Coluna de e-mail removida do resultado RFM** antes da publicação — mesmo sendo dado fictício, não há motivo para expor essa informação publicamente

## 📁 Estrutura do Projeto

```
AdventureWorks-SQL-Analysis/
├── analise_adventureworks.sql   # Queries completas (5 análises + RFM)
└── README.md                    # Este arquivo
```

> ⚠️ O arquivo `AdventureWorksDW2014.bak` (banco de demonstração oficial) não está incluído neste repositório. Baixe direto da Microsoft no link abaixo.

## 🛠️ Como Reproduzir

1. **Baixar e restaurar o banco oficial:**
   ```
   https://github.com/Microsoft/sql-server-samples/releases/download/adventureworks/AdventureWorksDW2014.bak
   ```
   ```sql
   USE [master];
   RESTORE DATABASE AdventureWorksDW2014
   FROM DISK = 'CAMINHO\AdventureWorksDW2014.bak'
   WITH MOVE 'AdventureWorksDW2014_Data' TO 'CAMINHO\AdventureWorksDW2014.mdf',
        MOVE 'AdventureWorksDW2014_Log' TO 'CAMINHO\AdventureWorksDW2014.ldf';
   ```

## 📚 Referências

- **Dataset:** AdventureWorksDW2014, banco de demonstração oficial da Microsoft
- **Tecnologias:** SQL Server, VS Code (mssql extension), SSMS

---

*Projeto desenvolvido para portfólio de Análise de Dados | Junho 2026*

**Tags:** #SQLServer #AnaliseDeDados #BusinessIntelligence #Portfolio #DataAnalytics #SQL
