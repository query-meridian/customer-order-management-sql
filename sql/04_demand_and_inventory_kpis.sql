-- ============================================================
-- 04_demand_and_inventory_kpis.sql
-- Window Functions: Revenue Trends, Top SKUs, Repeat Cadence,
-- ABC Pareto Classification & Warehouse Stockout Risk Alerts
-- ============================================================

USE CustomerOrderManagement;
GO

-- ============================================================
-- QUERY 1: Monthly Revenue, MoM Growth % (LAG) & Running YTD Total
-- Business Question: How is monthly net revenue trending, and how
-- does cumulative YTD revenue build across each year?
-- ============================================================
WITH MonthlyRevenue AS (
    SELECT
        YEAR(o.OrderDate)                                                         AS OrderYear,
        MONTH(o.OrderDate)                                                        AS OrderMonth,
        CONCAT(YEAR(o.OrderDate), '-', RIGHT('0' + CAST(MONTH(o.OrderDate) AS VARCHAR(2)), 2)) AS YearMonth,
        COUNT(DISTINCT o.OrderID)                                                 AS TotalOrders,
        CAST(SUM(oi.Quantity * oi.UnitPrice * (1 - oi.DiscountPct))
             AS DECIMAL(14, 2))                                                   AS NetRevenue
    FROM dbo.Orders o
    JOIN dbo.Order_Items oi ON o.OrderID = oi.OrderID
    WHERE o.OrderStatus <> 'Cancelled'
    GROUP BY YEAR(o.OrderDate), MONTH(o.OrderDate)
)
SELECT
    YearMonth,
    TotalOrders,
    NetRevenue,
    LAG(NetRevenue) OVER (ORDER BY OrderYear, OrderMonth)                         AS PrevMonthRevenue,
    CAST(
        100.0 * (NetRevenue - LAG(NetRevenue) OVER (ORDER BY OrderYear, OrderMonth))
        / NULLIF(LAG(NetRevenue) OVER (ORDER BY OrderYear, OrderMonth), 0)
        AS DECIMAL(6, 2)
    )                                                                             AS MoMGrowthPct,
    SUM(NetRevenue) OVER (
        PARTITION BY OrderYear
        ORDER BY OrderMonth
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    )                                                                             AS RunningYTDRevenue
FROM MonthlyRevenue
ORDER BY OrderYear, OrderMonth;
GO

-- ============================================================
-- QUERY 2: Top 3 Products per Category by Net Revenue & Margin (DENSE_RANK)
-- Business Question: Which SKUs drive revenue inside each category,
-- and how do their gross margins compare?
-- ============================================================
WITH ProductPerformance AS (
    SELECT
        p.Category,
        p.SKU,
        p.ProductName,
        SUM(oi.Quantity)                                                          AS UnitsSold,
        CAST(SUM(oi.Quantity * oi.UnitPrice * (1 - oi.DiscountPct))
             AS DECIMAL(14, 2))                                                   AS NetRevenue,
        CAST(SUM(oi.Quantity * ((oi.UnitPrice * (1 - oi.DiscountPct)) - p.UnitCost))
             AS DECIMAL(14, 2))                                                   AS GrossProfit
    FROM dbo.Order_Items oi
    JOIN dbo.Orders o   ON oi.OrderID   = o.OrderID
    JOIN dbo.Products p ON oi.ProductID = p.ProductID
    WHERE o.OrderStatus <> 'Cancelled'
    GROUP BY p.Category, p.SKU, p.ProductName
),
RankedProducts AS (
    SELECT
        Category,
        SKU,
        ProductName,
        UnitsSold,
        NetRevenue,
        GrossProfit,
        CAST(100.0 * GrossProfit / NULLIF(NetRevenue, 0) AS DECIMAL(5, 2))        AS GrossMarginPct,
        DENSE_RANK() OVER (PARTITION BY Category ORDER BY NetRevenue DESC)        AS CategoryRank
    FROM ProductPerformance
)
SELECT
    Category,
    CategoryRank,
    SKU,
    ProductName,
    UnitsSold,
    NetRevenue,
    GrossProfit,
    GrossMarginPct
FROM RankedProducts
WHERE CategoryRank <= 3
ORDER BY Category, CategoryRank;
GO

-- ============================================================
-- QUERY 3: Top 3 Customers per Segment & Repeat Purchase Cadence (ROW_NUMBER + LAG)
-- Business Question: Who are our highest-value accounts per segment,
-- and how frequently do they place repeat orders?
-- ============================================================
WITH CustomerOrders AS (
    SELECT
        c.CustomerID,
        c.CustomerName,
        c.Segment,
        o.OrderID,
        o.OrderDate,
        SUM(oi.Quantity * oi.UnitPrice * (1 - oi.DiscountPct))                    AS OrderValue,
        LAG(o.OrderDate) OVER (
            PARTITION BY c.CustomerID
            ORDER BY o.OrderDate, o.OrderID
        )                                                                         AS PrevOrderDate
    FROM dbo.Customers c
    JOIN dbo.Orders o       ON c.CustomerID = o.CustomerID
    JOIN dbo.Order_Items oi ON o.OrderID    = oi.OrderID
    WHERE o.OrderStatus <> 'Cancelled'
    GROUP BY c.CustomerID, c.CustomerName, c.Segment, o.OrderID, o.OrderDate
),
CustomerKPIs AS (
    SELECT
        CustomerID,
        CustomerName,
        Segment,
        COUNT(*)                                                                  AS TotalOrders,
        CAST(SUM(OrderValue) AS DECIMAL(14, 2))                                   AS LifetimeRevenue,
        CAST(AVG(OrderValue) AS DECIMAL(12, 2))                                   AS AvgOrderValue,
        CAST(AVG(CAST(DATEDIFF(DAY, PrevOrderDate, OrderDate) AS DECIMAL(10, 2)))
             AS DECIMAL(6, 1))                                                    AS AvgDaysBetweenOrders
    FROM CustomerOrders
    GROUP BY CustomerID, CustomerName, Segment
),
RankedCustomers AS (
    SELECT
        Segment,
        ROW_NUMBER() OVER (PARTITION BY Segment ORDER BY LifetimeRevenue DESC)    AS SegmentRank,
        CustomerName,
        TotalOrders,
        LifetimeRevenue,
        AvgOrderValue,
        AvgDaysBetweenOrders
    FROM CustomerKPIs
)
SELECT
    Segment,
    SegmentRank,
    CustomerName,
    TotalOrders,
    LifetimeRevenue,
    AvgOrderValue,
    AvgDaysBetweenOrders
FROM RankedCustomers
WHERE SegmentRank <= 3
ORDER BY Segment, SegmentRank;
GO

-- ============================================================
-- QUERY 4: ABC Pareto Inventory Classification (Cumulative Revenue Share)
-- Business Question: Which SKUs make up the top ~70% of revenue
-- (Class A) and require strict safety-stock protection?
-- ============================================================
WITH SkuRevenue AS (
    SELECT
        p.SKU,
        p.ProductName,
        p.Category,
        SUM(oi.Quantity)                                                          AS TotalUnitsSold,
        CAST(SUM(oi.Quantity * oi.UnitPrice * (1 - oi.DiscountPct))
             AS DECIMAL(14, 2))                                                   AS NetRevenue
    FROM dbo.Order_Items oi
    JOIN dbo.Orders o   ON oi.OrderID   = o.OrderID
    JOIN dbo.Products p ON oi.ProductID = p.ProductID
    WHERE o.OrderStatus <> 'Cancelled'
    GROUP BY p.SKU, p.ProductName, p.Category
),
ParetoCalc AS (
    SELECT
        SKU,
        ProductName,
        Category,
        TotalUnitsSold,
        NetRevenue,
        CAST(100.0 * NetRevenue / SUM(NetRevenue) OVER () AS DECIMAL(5, 2))       AS RevenueSharePct,
        CAST(
            100.0 * SUM(NetRevenue) OVER (
                ORDER BY NetRevenue DESC
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
            ) / SUM(NetRevenue) OVER ()
            AS DECIMAL(5, 2)
        )                                                                         AS CumulativeRevPct
    FROM SkuRevenue
)
SELECT
    SKU,
    ProductName,
    Category,
    TotalUnitsSold,
    NetRevenue,
    RevenueSharePct,
    CumulativeRevPct,
    CASE
        WHEN CumulativeRevPct <= 70.00 THEN 'A - High Impact'
        WHEN CumulativeRevPct <= 90.00 THEN 'B - Moderate'
        ELSE 'C - Low Impact'
    END                                                                           AS ABC_Class
FROM ParetoCalc
ORDER BY NetRevenue DESC;
GO

-- ============================================================
-- QUERY 5: Warehouse Stockout & Reorder Risk Alert
-- Business Question: Which warehouse-SKU pairs are out of stock or
-- below reorder threshold right now, prioritized by backorder impact?
-- ============================================================
WITH SkuDemand AS (
    SELECT
        o.WarehouseID,
        oi.ProductID,
        SUM(oi.Quantity)                                                          AS TotalUnitsOrdered,
        SUM(CASE WHEN o.OrderStatus = 'Backordered' THEN oi.Quantity ELSE 0 END)  AS BackorderedUnits
    FROM dbo.Orders o
    JOIN dbo.Order_Items oi ON o.OrderID = oi.OrderID
    WHERE o.OrderStatus <> 'Cancelled'
    GROUP BY o.WarehouseID, oi.ProductID
)
SELECT
    w.WarehouseName,
    p.SKU,
    p.ProductName,
    i.StockOnHand,
    i.ReorderLevel,
    p.LeadTimeDays,
    COALESCE(d.TotalUnitsOrdered, 0)                                              AS TotalUnitsOrdered,
    COALESCE(d.BackorderedUnits, 0)                                               AS BackorderedUnits,
    CASE
        WHEN i.StockOnHand = 0               THEN 'CRITICAL - Stockout'
        WHEN i.StockOnHand < i.ReorderLevel  THEN 'WARNING - Below Reorder'
        ELSE 'Healthy'
    END                                                                           AS StockStatus
FROM dbo.Inventory i
JOIN dbo.Warehouses w ON i.WarehouseID = w.WarehouseID
JOIN dbo.Products p   ON i.ProductID   = p.ProductID
LEFT JOIN SkuDemand d ON i.WarehouseID = d.WarehouseID AND i.ProductID = d.ProductID
WHERE i.StockOnHand < i.ReorderLevel
ORDER BY i.StockOnHand ASC, BackorderedUnits DESC, TotalUnitsOrdered DESC;
GO