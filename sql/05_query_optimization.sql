-- 05_query_optimization.sql
-- Indexing and I/O benchmarks for core reporting queries

USE CustomerOrderManagement;
GO

-- Drop custom indexes if re-running benchmark
DROP INDEX IF EXISTS IX_Orders_Status_OrderDate       ON dbo.Orders;
DROP INDEX IF EXISTS IX_Orders_Backordered            ON dbo.Orders;
DROP INDEX IF EXISTS IX_Shipments_Carrier_OrderID     ON dbo.Shipments;
DROP INDEX IF EXISTS IX_OrderItems_ProductID_Covering ON dbo.Order_Items;
GO

SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

-- ============================================================
-- 1. Baseline runs (no non-clustered indexes)
-- ============================================================

-- Query A: H2 2026 DTDC delivery performance by warehouse
SELECT
    o.WarehouseID,
    COUNT(*)                                                                  AS CompletedOrders,
    AVG(CAST(DATEDIFF(DAY, s.ShippedDate, s.ActualDelivery) AS DECIMAL(10,2))) AS AvgTransitDays,
    SUM(CASE WHEN CAST(s.ActualDelivery AS DATE) > s.PromisedDelivery THEN 1 ELSE 0 END) AS LateDeliveries
FROM dbo.Orders o
JOIN dbo.Shipments s ON o.OrderID = s.OrderID
WHERE o.OrderStatus = 'Completed'
  AND o.OrderDate  >= '2026-07-01'
  AND s.Carrier     = 'DTDC'
GROUP BY o.WarehouseID;
GO

-- Query B: Open backorders at WH-East-Kolkata
SELECT
    o.OrderID,
    o.CustomerID,
    o.OrderDate
FROM dbo.Orders o
WHERE o.OrderStatus = 'Backordered'
  AND o.WarehouseID = 4
ORDER BY o.OrderDate DESC;
GO

-- Query C: Single-SKU sales rollup (ProductID = 101)
SELECT
    oi.ProductID,
    COUNT(DISTINCT oi.OrderID)                                                AS OrderCount,
    SUM(oi.Quantity)                                                          AS TotalUnits,
    CAST(SUM(oi.Quantity * oi.UnitPrice * (1 - oi.DiscountPct)) AS DECIMAL(14,2)) AS NetRevenue
FROM dbo.Order_Items oi
WHERE oi.ProductID = 101
GROUP BY oi.ProductID;
GO

-- ============================================================
-- 2. Non-clustered covering and filtered indexes
-- ============================================================

-- Equality predicate (OrderStatus) first, range predicate (OrderDate) second
CREATE NONCLUSTERED INDEX IX_Orders_Status_OrderDate
ON dbo.Orders (OrderStatus, OrderDate)
INCLUDE (WarehouseID, CustomerID);

-- Filtered index targeting ~6% backordered subset
CREATE NONCLUSTERED INDEX IX_Orders_Backordered
ON dbo.Orders (WarehouseID, OrderDate DESC)
INCLUDE (CustomerID)
WHERE OrderStatus = 'Backordered';

-- Covers carrier SLA aggregations without key lookups
CREATE NONCLUSTERED INDEX IX_Shipments_Carrier_OrderID
ON dbo.Shipments (Carrier, OrderID)
INCLUDE (ShippedDate, PromisedDelivery, ActualDelivery, ShippingCost);

-- Supports ProductID-led lookups (unique constraint leads with OrderID)
CREATE NONCLUSTERED INDEX IX_OrderItems_ProductID_Covering
ON dbo.Order_Items (ProductID)
INCLUDE (OrderID, Quantity, UnitPrice, DiscountPct);
GO

-- ============================================================
-- 3. Post-index runs
-- ============================================================

-- Query A (indexed)
SELECT
    o.WarehouseID,
    COUNT(*)                                                                  AS CompletedOrders,
    AVG(CAST(DATEDIFF(DAY, s.ShippedDate, s.ActualDelivery) AS DECIMAL(10,2))) AS AvgTransitDays,
    SUM(CASE WHEN CAST(s.ActualDelivery AS DATE) > s.PromisedDelivery THEN 1 ELSE 0 END) AS LateDeliveries
FROM dbo.Orders o
JOIN dbo.Shipments s ON o.OrderID = s.OrderID
WHERE o.OrderStatus = 'Completed'
  AND o.OrderDate  >= '2026-07-01'
  AND s.Carrier     = 'DTDC'
GROUP BY o.WarehouseID;
GO

-- Query B (indexed)
SELECT
    o.OrderID,
    o.CustomerID,
    o.OrderDate
FROM dbo.Orders o
WHERE o.OrderStatus = 'Backordered'
  AND o.WarehouseID = 4
ORDER BY o.OrderDate DESC;
GO

-- Query C (indexed)
SELECT
    oi.ProductID,
    COUNT(DISTINCT oi.OrderID)                                                AS OrderCount,
    SUM(oi.Quantity)                                                          AS TotalUnits,
    CAST(SUM(oi.Quantity * oi.UnitPrice * (1 - oi.DiscountPct)) AS DECIMAL(14,2)) AS NetRevenue
FROM dbo.Order_Items oi
WHERE oi.ProductID = 101
GROUP BY oi.ProductID;
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

-- Confirm custom indexes
SELECT
    OBJECT_NAME(i.object_id) AS TableName,
    i.name                   AS IndexName,
    i.type_desc              AS IndexType,
    i.has_filter             AS IsFiltered,
    i.filter_definition      AS FilterDefinition
FROM sys.indexes i
WHERE i.name LIKE 'IX_%'
ORDER BY TableName, IndexName;
GO