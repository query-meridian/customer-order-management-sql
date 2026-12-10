-- ============================================================
-- 03_order_cycle_and_bottlenecks.sql
-- Order Pipeline, Cycle Times, Warehouse & Carrier SLA Analysis
-- ============================================================

USE CustomerOrderManagement;
GO

-- ============================================================
-- QUERY 1: Order Status & Revenue Pipeline Summary (Revenue at Risk)
-- Business Question: How much revenue is completed vs. stuck in
-- backorders or lost to cancellations?
-- ============================================================
WITH OrderTotals AS (
    SELECT
        o.OrderID,
        o.OrderStatus,
        SUM(oi.Quantity * oi.UnitPrice * (1 - oi.DiscountPct)) AS OrderNetRevenue
    FROM dbo.Orders o
    JOIN dbo.Order_Items oi ON o.OrderID = oi.OrderID
    GROUP BY o.OrderID, o.OrderStatus
)
SELECT
    OrderStatus,
    COUNT(*)                                                                  AS TotalOrders,
    CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5, 2))           AS OrderSharePct,
    CAST(SUM(OrderNetRevenue) AS DECIMAL(14, 2))                              AS NetRevenue,
    CAST(100.0 * SUM(OrderNetRevenue) / SUM(SUM(OrderNetRevenue)) OVER ()
         AS DECIMAL(5, 2))                                                    AS RevenueSharePct
FROM OrderTotals
GROUP BY OrderStatus
ORDER BY NetRevenue DESC;
GO

-- ============================================================
-- QUERY 2: Warehouse Fulfillment Cycle Times & Backorder Bottlenecks
-- Business Question: Which warehouse is slowest to dispatch orders,
-- generates the most backorders, and breaches delivery SLAs?
-- ============================================================
WITH WarehouseOrders AS (
    SELECT
        w.WarehouseID,
        w.WarehouseName,
        w.Region,
        o.OrderID,
        o.OrderStatus,
        s.ShippedDate,
        s.PromisedDelivery,
        s.ActualDelivery,
        CASE
            WHEN o.OrderStatus = 'Completed'
            THEN DATEDIFF(HOUR, o.OrderDate, s.ShippedDate)
        END AS DispatchHours,
        CASE
            WHEN o.OrderStatus = 'Completed'
            THEN DATEDIFF(DAY, s.ShippedDate, s.ActualDelivery)
        END AS TransitDays,
        CASE
            WHEN o.OrderStatus = 'Completed'
            THEN DATEDIFF(DAY, o.OrderDate, s.ActualDelivery)
        END AS TotalCycleDays,
        CASE
            WHEN o.OrderStatus = 'Completed'
             AND CAST(s.ActualDelivery AS DATE) > s.PromisedDelivery
            THEN 1 ELSE 0
        END AS IsLateDelivery
    FROM dbo.Warehouses w
    JOIN dbo.Orders o     ON w.WarehouseID = o.WarehouseID
    LEFT JOIN dbo.Shipments s ON o.OrderID = s.OrderID
)
SELECT
    WarehouseName,
    Region,
    COUNT(*)                                                                  AS TotalOrders,
    SUM(CASE WHEN OrderStatus = 'Completed'   THEN 1 ELSE 0 END)              AS CompletedOrders,
    SUM(CASE WHEN OrderStatus = 'Backordered' THEN 1 ELSE 0 END)              AS BackorderedOrders,
    CAST(100.0 * SUM(CASE WHEN OrderStatus = 'Backordered' THEN 1 ELSE 0 END)
         / COUNT(*) AS DECIMAL(5, 2))                                         AS BackorderRatePct,
    CAST(AVG(CAST(DispatchHours  AS DECIMAL(10, 2))) AS DECIMAL(10, 1))       AS AvgDispatchHours,
    CAST(AVG(CAST(TransitDays    AS DECIMAL(10, 2))) AS DECIMAL(10, 1))       AS AvgTransitDays,
    CAST(AVG(CAST(TotalCycleDays AS DECIMAL(10, 2))) AS DECIMAL(10, 1))       AS AvgTotalCycleDays,
    CAST(100.0 * SUM(IsLateDelivery)
         / NULLIF(SUM(CASE WHEN OrderStatus = 'Completed' THEN 1 ELSE 0 END), 0)
         AS DECIMAL(5, 2))                                                    AS SLABreachRatePct
FROM WarehouseOrders
GROUP BY WarehouseName, Region
ORDER BY SLABreachRatePct DESC, BackorderRatePct DESC;
GO

-- ============================================================
-- QUERY 3: Carrier SLA Scorecard & Cost Efficiency
-- Business Question: Which shipping carrier breaches SLAs most often,
-- and are we paying more for slower service?
-- ============================================================
WITH CompletedShipments AS (
    SELECT
        s.Carrier,
        s.ShippingCost,
        DATEDIFF(DAY, s.ShippedDate, s.ActualDelivery) AS TransitDays,
        CASE
            WHEN CAST(s.ActualDelivery AS DATE) > s.PromisedDelivery THEN 1
            ELSE 0
        END AS IsLate,
        CASE
            WHEN CAST(s.ActualDelivery AS DATE) > s.PromisedDelivery
            THEN DATEDIFF(DAY, s.PromisedDelivery, CAST(s.ActualDelivery AS DATE))
            ELSE 0
        END AS DaysPastSLA
    FROM dbo.Shipments s
    JOIN dbo.Orders o ON s.OrderID = o.OrderID
    WHERE o.OrderStatus = 'Completed'
)
SELECT
    Carrier,
    COUNT(*)                                                                  AS DeliveredOrders,
    SUM(IsLate)                                                               AS LateDeliveries,
    CAST(100.0 * SUM(IsLate) / COUNT(*) AS DECIMAL(5, 2))                     AS SLABreachRatePct,
    CAST(AVG(CAST(TransitDays AS DECIMAL(10, 2))) AS DECIMAL(10, 2))          AS AvgTransitDays,
    CAST(AVG(CAST(CASE WHEN IsLate = 1 THEN DaysPastSLA END AS DECIMAL(10, 2)))
         AS DECIMAL(10, 2))                                                   AS AvgDaysLateWhenBreached,
    CAST(AVG(ShippingCost) AS DECIMAL(10, 2))                                 AS AvgShippingCost
FROM CompletedShipments
GROUP BY Carrier
ORDER BY SLABreachRatePct DESC;
GO

-- ============================================================
-- QUERY 4: Root-Cause Isolation (Warehouse x Carrier Matrix)
-- Business Question: Is DTDC slow everywhere, or only because
-- it handles heavy volume from WH-East-Kolkata?
-- ============================================================
SELECT
    w.WarehouseName,
    s.Carrier,
    COUNT(*)                                                                  AS DeliveredOrders,
    CAST(AVG(CAST(DATEDIFF(HOUR, o.OrderDate, s.ShippedDate) AS DECIMAL(10, 2)))
         AS DECIMAL(10, 1))                                                   AS AvgDispatchHours,
    CAST(AVG(CAST(DATEDIFF(DAY, s.ShippedDate, s.ActualDelivery) AS DECIMAL(10, 2)))
         AS DECIMAL(10, 2))                                                   AS AvgTransitDays,
    CAST(100.0 * SUM(CASE WHEN CAST(s.ActualDelivery AS DATE) > s.PromisedDelivery THEN 1 ELSE 0 END)
         / COUNT(*) AS DECIMAL(5, 2))                                         AS SLABreachRatePct
FROM dbo.Orders o
JOIN dbo.Warehouses w ON o.WarehouseID = w.WarehouseID
JOIN dbo.Shipments s  ON o.OrderID     = s.OrderID
WHERE o.OrderStatus = 'Completed'
GROUP BY w.WarehouseName, s.Carrier
ORDER BY SLABreachRatePct DESC, DeliveredOrders DESC;
GO

-- ============================================================
-- QUERY 5: Quarterly SLA Breach & Order Cycle Trend (2024-2026)
-- Business Question: Are fulfillment delays seasonal or systemic
-- across every quarter?
-- ============================================================
SELECT
    YEAR(o.OrderDate)                                                         AS OrderYear,
    CONCAT('Q', DATEPART(QUARTER, o.OrderDate))                               AS OrderQuarter,
    COUNT(*)                                                                  AS CompletedOrders,
    CAST(AVG(CAST(DATEDIFF(DAY, o.OrderDate, s.ActualDelivery) AS DECIMAL(10, 2)))
         AS DECIMAL(10, 2))                                                   AS AvgCycleDays,
    CAST(100.0 * SUM(CASE WHEN CAST(s.ActualDelivery AS DATE) > s.PromisedDelivery THEN 1 ELSE 0 END)
         / COUNT(*) AS DECIMAL(5, 2))                                         AS SLABreachRatePct
FROM dbo.Orders o
JOIN dbo.Shipments s ON o.OrderID = s.OrderID
WHERE o.OrderStatus = 'Completed'
GROUP BY YEAR(o.OrderDate), DATEPART(QUARTER, o.OrderDate)
ORDER BY OrderYear, DATEPART(QUARTER, o.OrderDate);
GO