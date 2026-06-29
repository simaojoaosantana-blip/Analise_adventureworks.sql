USE AdventureWorksDW2014;
GO


-- 1. Faturamento e crescimento mensal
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
GO


-- 2. Produtos e categorias (ordenado por margem, não faturamento)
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
GO


-- 3. Perfil e comportamento do cliente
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
GO


-- 4. Análise geográfica (ordenado por ticket médio)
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
GO


-- 5. RFM com segmentação de negócio 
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
GO