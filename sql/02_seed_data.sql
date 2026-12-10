-- ============================================================
-- 02_seed_data.sql
-- Populate CustomerOrderManagement with realistic 2024-2026 data
-- Safe to re-run: clears child tables before reloading
-- ============================================================

SET NOCOUNT ON;
GO

USE CustomerOrderManagement;
GO

-- Clear existing data (child tables first)
DELETE FROM dbo.Shipments;
DELETE FROM dbo.Order_Items;
DELETE FROM dbo.Orders;
DELETE FROM dbo.Inventory;
DELETE FROM dbo.Products;
DELETE FROM dbo.Warehouses;
DELETE FROM dbo.Customers;
GO

-- 1. Warehouses (5 regional fulfillment hubs)
SET IDENTITY_INSERT dbo.Warehouses ON;
INSERT INTO dbo.Warehouses (WarehouseID, WarehouseName, City, Region, CapacityUnits)
VALUES
    (1, 'WH-West-Mumbai',     'Mumbai',    'West',    50000),
    (2, 'WH-North-Delhi',     'New Delhi', 'North',   45000),
    (3, 'WH-South-Bengaluru', 'Bengaluru', 'South',   48000),
    (4, 'WH-East-Kolkata',    'Kolkata',   'East',    30000),
    (5, 'WH-Central-Nagpur',  'Nagpur',    'Central', 35000);
SET IDENTITY_INSERT dbo.Warehouses OFF;
GO

-- 2. Products (15 B2B hardware, networking, accessory & software SKUs)
SET IDENTITY_INSERT dbo.Products ON;
INSERT INTO dbo.Products (ProductID, SKU, ProductName, Category, UnitCost, UnitPrice, LeadTimeDays)
VALUES
    (101, 'HW-LAP-01', 'ProBook 14 Business Laptop',       'Hardware',    42000.00, 62000.00, 10),
    (102, 'HW-WRK-02', 'WorkStation X1 Mobile Rig',        'Hardware',    78000.00, 115000.00, 14),
    (103, 'HW-MON-03', 'UltraView 27 4K Monitor',          'Hardware',    16500.00, 26000.00, 7),
    (104, 'HW-TAB-04', 'FieldTab Pro 11 Rugged Tablet',    'Hardware',    21000.00, 34000.00, 9),
    (105, 'NW-RTR-05', 'CoreLink Enterprise Router',       'Networking',  18000.00, 29500.00, 12),
    (106, 'NW-SWT-06', 'NetScale 24-Port Managed Switch',  'Networking',  14000.00, 23000.00, 11),
    (107, 'NW-AP-07',  'AirMesh Wi-Fi 6E Access Point',    'Networking',   7500.00, 13500.00, 8),
    (108, 'NW-FW-08',  'ShieldGate Hardware Firewall',     'Networking',  31000.00, 49000.00, 15),
    (109, 'AC-DCK-09', 'ThunderDock USB-C Pro Hub',        'Accessories',  4200.00,  7800.00, 5),
    (110, 'AC-KBD-10', 'ErgoType Wireless Combo',          'Accessories',  1800.00,  3600.00, 4),
    (111, 'AC-CAM-11', 'ClearMeet 4K Conference Cam',      'Accessories',  5500.00,  9900.00, 6),
    (112, 'AC-UPS-12', 'VoltGuard 1500VA Smart UPS',       'Accessories',  6800.00, 11500.00, 7),
    (113, 'SW-CRM-13', 'Enterprise CRM Suite (5 Seats)',   'Software',     8000.00, 32000.00, 1),
    (114, 'SW-SEC-14', 'Endpoint Security Shield (10 PC)', 'Software',     4500.00, 18500.00, 1),
    (115, 'SW-BI-15',  'Analytics Pro Connector Pack',     'Software',     5000.00, 22000.00, 1);
SET IDENTITY_INSERT dbo.Products OFF;
GO

-- 3. Customers (30 B2B accounts across all segments and regions)
SET IDENTITY_INSERT dbo.Customers ON;
INSERT INTO dbo.Customers (CustomerID, CustomerName, Segment, City, Region, SignupDate)
VALUES
    (1001, 'Apex FinTech Solutions',     'Enterprise', 'Mumbai',     'West',    '2022-03-15'),
    (1002, 'Meridian Logistics Pvt Ltd', 'Enterprise', 'New Delhi',  'North',   '2022-05-20'),
    (1003, 'Deccan Cloud Systems',       'Enterprise', 'Bengaluru',  'South',   '2022-06-10'),
    (1004, 'Eastern Steel & Infra',      'Enterprise', 'Kolkata',    'East',    '2022-07-04'),
    (1005, 'Vidarbha Agro Industries',   'Enterprise', 'Nagpur',     'Central', '2022-08-19'),
    (1006, 'Zenith Pharma Corp',         'Enterprise', 'Pune',       'West',    '2022-09-12'),
    (1007, 'Kaveri Manufacturing',       'Enterprise', 'Chennai',    'South',   '2022-10-28'),
    (1008, 'Summit Retail Holdings',     'Enterprise', 'Gurugram',   'North',   '2022-11-15'),
    (1009, 'Orbital MedTech',            'Mid-Market', 'Hyderabad',  'South',   '2023-01-10'),
    (1010, 'WestCoast Textiles',         'Mid-Market', 'Ahmedabad',  'West',    '2023-01-24'),
    (1011, 'Central Freight Carriers',   'Mid-Market', 'Indore',     'Central', '2023-02-08'),
    (1012, 'Bengal Paper Mills',         'Mid-Market', 'Kolkata',    'East',    '2023-02-19'),
    (1013, 'Northern Grid Electricals',  'Mid-Market', 'Jaipur',     'North',   '2023-03-05'),
    (1014, 'Sahyadri Auto Parts',        'Mid-Market', 'Pune',       'West',    '2023-03-22'),
    (1015, 'Malabar Spice Exports',      'Mid-Market', 'Kochi',      'South',   '2023-04-11'),
    (1016, 'Narmada Cold Chain',         'Mid-Market', 'Bhopal',     'Central', '2023-04-29'),
    (1017, 'Hooghly Packaging Co',       'Mid-Market', 'Howrah',     'East',    '2023-05-14'),
    (1018, 'Capital EdTech Labs',        'Mid-Market', 'Noida',      'North',   '2023-06-03'),
    (1019, 'MetroPrint Studios',         'SMB',        'Mumbai',     'West',    '2023-06-21'),
    (1020, 'OrangeCity Diagnostics',     'SMB',        'Nagpur',     'Central', '2023-07-09'),
    (1021, 'PixelCraft Design Agency',   'SMB',        'Bengaluru',  'South',   '2023-07-25'),
    (1022, 'Ganga Hardware Traders',     'SMB',        'Patna',      'East',    '2023-08-12'),
    (1023, 'NorthStar Accounting',       'SMB',        'Chandigarh', 'North',   '2023-08-30'),
    (1024, 'Surat Diamond Tools',        'SMB',        'Surat',      'West',    '2023-09-14'),
    (1025, 'Bhubaneswar Solar Tech',     'SMB',        'Bhubaneswar','East',    '2023-09-28'),
    (1026, 'Raipur Builders Supply',     'SMB',        'Raipur',     'Central', '2023-10-10'),
    (1027, 'Coimbatore Precision Works', 'SMB',        'Coimbatore', 'South',   '2023-10-22'),
    (1028, 'Lucknow Dental Care Group',  'SMB',        'Lucknow',    'North',   '2023-11-05'),
    (1029, 'Nashik Fresh Foods',         'SMB',        'Nashik',     'West',    '2023-11-18'),
    (1030, 'Mysuru Handicrafts Export',  'SMB',        'Mysuru',     'South',   '2023-12-02');
SET IDENTITY_INSERT dbo.Customers OFF;
GO

-- 4. Inventory (5 warehouses x 15 products = 75 records, with intentional stockouts)
INSERT INTO dbo.Inventory (WarehouseID, ProductID, StockOnHand, ReorderLevel, LastRestockedOn)
SELECT
    w.WarehouseID,
    p.ProductID,
    CASE
        -- Intentional stockouts at Kolkata & high-demand Hardware/Networking SKUs
        WHEN w.WarehouseID = 4 AND p.ProductID IN (101, 102, 105, 106) THEN 0
        WHEN w.WarehouseID = 2 AND p.ProductID IN (102, 108)           THEN 0
        -- Low stock below reorder threshold
        WHEN (w.WarehouseID + p.ProductID) % 5 = 0                     THEN 8
        -- Healthy stock levels
        ELSE 30 + ((w.WarehouseID * 19 + p.ProductID * 13) % 120)
    END AS StockOnHand,
    CASE
        WHEN p.Category = 'Hardware'   THEN 25
        WHEN p.Category = 'Networking' THEN 20
        WHEN p.Category = 'Software'   THEN 10
        ELSE 30
    END AS ReorderLevel,
    DATEADD(DAY, -((w.WarehouseID * 7 + p.ProductID * 3) % 45), CAST('2026-12-01' AS DATE)) AS LastRestockedOn
FROM dbo.Warehouses w
CROSS JOIN dbo.Products p;
GO

-- 5. Orders (1,500 multi-year orders from Jan 2024 to Nov 2026)
SET IDENTITY_INSERT dbo.Orders ON;
WITH
E1(N) AS (SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1
          UNION ALL SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1),
E2(N) AS (SELECT 1 FROM E1 a CROSS JOIN E1 b),
E3(N) AS (SELECT 1 FROM E2 a CROSS JOIN E1 b CROSS JOIN (SELECT 1 AS x UNION ALL SELECT 1) c),
Numbers AS (
    SELECT TOP (1500) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM E3
),
OrderBase AS (
    SELECT
        10000 + n AS OrderID,
        -- Weight Enterprise accounts (1001-1008) for realistic Pareto demand
        CASE
            WHEN n % 10 IN (0, 1, 2) THEN 1001 + (n % 8)
            ELSE 1001 + ((n * 7) % 30)
        END AS CustomerID,
        1 + ((n * 3 + (n / 15)) % 5) AS WarehouseID,
        DATEADD(HOUR, (n * 11) % 24,
            DATEADD(DAY, (n * 17) % 1065, CAST('2024-01-01 08:00:00' AS DATETIME2))
        ) AS OrderDate,
        n
    FROM Numbers
)
INSERT INTO dbo.Orders (OrderID, CustomerID, WarehouseID, OrderDate, OrderStatus, SalesChannel)
SELECT
    OrderID,
    CustomerID,
    WarehouseID,
    OrderDate,
    CASE
        WHEN n % 20 = 0 THEN 'Cancelled'
        WHEN (WarehouseID = 4 AND n % 6 = 0) OR n % 29 = 0 THEN 'Backordered'
        WHEN OrderDate >= '2026-11-10' AND n % 3 = 0 THEN 'Processing'
        WHEN OrderDate >= '2026-10-25' AND n % 3 = 1 THEN 'Shipped'
        ELSE 'Completed'
    END AS OrderStatus,
    CASE n % 4
        WHEN 0 THEN 'Direct'
        WHEN 1 THEN 'Online'
        WHEN 2 THEN 'Partner'
        ELSE 'Distributor'
    END AS SalesChannel
FROM OrderBase;
SET IDENTITY_INSERT dbo.Orders OFF;
GO

-- 6. Order_Items (3,000 line items: 1 to 3 distinct products per order)
WITH OrderLines AS (
    SELECT OrderID, 1 AS LineNum, 101 + ((OrderID * 3) % 15) AS ProductID
    FROM dbo.Orders
    UNION ALL
    SELECT OrderID, 2 AS LineNum, 101 + (((OrderID * 3) + 5) % 15) AS ProductID
    FROM dbo.Orders
    WHERE OrderID % 3 IN (0, 1)
    UNION ALL
    SELECT OrderID, 3 AS LineNum, 101 + (((OrderID * 3) + 10) % 15) AS ProductID
    FROM dbo.Orders
    WHERE OrderID % 3 = 0
)
INSERT INTO dbo.Order_Items (OrderID, ProductID, Quantity, UnitPrice, DiscountPct)
SELECT
    ol.OrderID,
    ol.ProductID,
    1 + ((ol.OrderID + ol.LineNum * 3) % 7) + CASE WHEN c.Segment = 'Enterprise' THEN 3 ELSE 0 END AS Quantity,
    p.UnitPrice,
    CASE
        WHEN c.Segment = 'Enterprise' THEN 0.1200
        WHEN ol.LineNum = 3           THEN 0.1000
        WHEN ol.OrderID % 4 = 0       THEN 0.0500
        ELSE 0.0000
    END AS DiscountPct
FROM OrderLines ol
JOIN dbo.Orders o    ON ol.OrderID   = o.OrderID
JOIN dbo.Customers c ON o.CustomerID = c.CustomerID
JOIN dbo.Products p  ON ol.ProductID = p.ProductID;
GO

-- 7. Shipments (all non-cancelled orders, with deliberate DTDC & Kolkata SLA bottlenecks)
WITH ShipmentBase AS (
    SELECT
        o.OrderID,
        o.WarehouseID,
        o.OrderDate,
        o.OrderStatus,
        CASE
            WHEN o.WarehouseID = 4 AND o.OrderID % 2 = 0 THEN 'DTDC'
            WHEN o.OrderID % 4 = 0 THEN 'BlueDart'
            WHEN o.OrderID % 4 = 1 THEN 'Delhivery'
            WHEN o.OrderID % 4 = 2 THEN 'DTDC'
            ELSE 'FedEx India'
        END AS Carrier,
        CASE
            WHEN o.OrderStatus IN ('Processing', 'Backordered') THEN NULL
            ELSE DATEADD(HOUR, 12 + CASE WHEN o.WarehouseID = 4 THEN 48 ELSE (o.OrderID % 36) END, o.OrderDate)
        END AS ShippedDate,
        CAST(DATEADD(DAY, 5 + (o.OrderID % 3), o.OrderDate) AS DATE) AS PromisedDelivery
    FROM dbo.Orders o
    WHERE o.OrderStatus <> 'Cancelled'
)
INSERT INTO dbo.Shipments (OrderID, Carrier, ShippedDate, PromisedDelivery, ActualDelivery, ShippingCost)
SELECT
    OrderID,
    Carrier,
    ShippedDate,
    PromisedDelivery,
    CASE
        WHEN OrderStatus <> 'Completed' THEN NULL
        ELSE DATEADD(DAY,
            2 + (OrderID % 3)
            + CASE WHEN Carrier = 'DTDC' AND OrderID % 3 <> 0 THEN 3 ELSE 0 END
            + CASE WHEN WarehouseID = 4 THEN 2 ELSE 0 END,
            ShippedDate
        )
    END AS ActualDelivery,
    CAST(180 + (OrderID % 7) * 45 + CASE WHEN WarehouseID = 4 THEN 95 ELSE 0 END AS DECIMAL(10, 2)) AS ShippingCost
FROM ShipmentBase;
GO

-- Verification check: Row counts across all 7 tables
SELECT 'Customers'   AS TableName, COUNT(*) AS [RowCount] FROM dbo.Customers   UNION ALL
SELECT 'Warehouses',               COUNT(*)               FROM dbo.Warehouses  UNION ALL
SELECT 'Products',                 COUNT(*)               FROM dbo.Products    UNION ALL
SELECT 'Inventory',                COUNT(*)               FROM dbo.Inventory   UNION ALL
SELECT 'Orders',                   COUNT(*)               FROM dbo.Orders      UNION ALL
SELECT 'Order_Items',              COUNT(*)               FROM dbo.Order_Items UNION ALL
SELECT 'Shipments',                COUNT(*)               FROM dbo.Shipments;
GO