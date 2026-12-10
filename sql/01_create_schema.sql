-- ============================================================
-- 01_create_schema.sql
-- Customer Order Management System (SQL Server / T-SQL)
-- ============================================================

IF DB_ID('CustomerOrderManagement') IS NULL
BEGIN
    CREATE DATABASE CustomerOrderManagement;
END
GO

USE CustomerOrderManagement;
GO

-- Clean drop order (child tables first) so script is safely re-runnable
DROP TABLE IF EXISTS dbo.Shipments;
DROP TABLE IF EXISTS dbo.Order_Items;
DROP TABLE IF EXISTS dbo.Orders;
DROP TABLE IF EXISTS dbo.Inventory;
DROP TABLE IF EXISTS dbo.Products;
DROP TABLE IF EXISTS dbo.Warehouses;
DROP TABLE IF EXISTS dbo.Customers;
GO

-- 1. Customers
CREATE TABLE dbo.Customers (
    CustomerID    INT IDENTITY(1001, 1) PRIMARY KEY,
    CustomerName  VARCHAR(100) NOT NULL,
    Segment       VARCHAR(20)  NOT NULL CHECK (Segment IN ('Enterprise', 'Mid-Market', 'SMB')),
    City          VARCHAR(60)  NOT NULL,
    Region        VARCHAR(20)  NOT NULL CHECK (Region IN ('North', 'South', 'East', 'West', 'Central')),
    SignupDate    DATE         NOT NULL
);

-- 2. Warehouses
CREATE TABLE dbo.Warehouses (
    WarehouseID   INT IDENTITY(1, 1) PRIMARY KEY,
    WarehouseName VARCHAR(80) NOT NULL,
    City          VARCHAR(60) NOT NULL,
    Region        VARCHAR(20) NOT NULL CHECK (Region IN ('North', 'South', 'East', 'West', 'Central')),
    CapacityUnits INT         NOT NULL CHECK (CapacityUnits > 0)
);

-- 3. Products
CREATE TABLE dbo.Products (
    ProductID     INT IDENTITY(101, 1) PRIMARY KEY,
    SKU           VARCHAR(25)    NOT NULL UNIQUE,
    ProductName   VARCHAR(120)   NOT NULL,
    Category      VARCHAR(50)    NOT NULL,
    UnitCost      DECIMAL(12, 2) NOT NULL CHECK (UnitCost >= 0),
    UnitPrice     DECIMAL(12, 2) NOT NULL CHECK (UnitPrice >= 0),
    LeadTimeDays  INT            NOT NULL CHECK (LeadTimeDays > 0)
);

-- 4. Inventory (Warehouse x Product stock levels)
CREATE TABLE dbo.Inventory (
    InventoryID      INT IDENTITY(1, 1) PRIMARY KEY,
    WarehouseID      INT  NOT NULL REFERENCES dbo.Warehouses(WarehouseID),
    ProductID        INT  NOT NULL REFERENCES dbo.Products(ProductID),
    StockOnHand      INT  NOT NULL CHECK (StockOnHand >= 0),
    ReorderLevel     INT  NOT NULL CHECK (ReorderLevel >= 0),
    LastRestockedOn  DATE NOT NULL,
    CONSTRAINT UQ_Inventory_Warehouse_Product UNIQUE (WarehouseID, ProductID)
);

-- 5. Orders (Order header)
CREATE TABLE dbo.Orders (
    OrderID       INT IDENTITY(10001, 1) PRIMARY KEY,
    CustomerID    INT         NOT NULL REFERENCES dbo.Customers(CustomerID),
    WarehouseID   INT         NOT NULL REFERENCES dbo.Warehouses(WarehouseID),
    OrderDate     DATETIME2   NOT NULL,
    OrderStatus   VARCHAR(20) NOT NULL CHECK (OrderStatus IN ('Completed', 'Shipped', 'Processing', 'Backordered', 'Cancelled')),
    SalesChannel  VARCHAR(20) NOT NULL CHECK (SalesChannel IN ('Direct', 'Online', 'Partner', 'Distributor'))
);

-- 6. Order_Items (Order line details)
CREATE TABLE dbo.Order_Items (
    OrderItemID   INT IDENTITY(1, 1) PRIMARY KEY,
    OrderID       INT           NOT NULL REFERENCES dbo.Orders(OrderID),
    ProductID     INT           NOT NULL REFERENCES dbo.Products(ProductID),
    Quantity      INT           NOT NULL CHECK (Quantity > 0),
    UnitPrice     DECIMAL(12,2) NOT NULL CHECK (UnitPrice >= 0),
    DiscountPct   DECIMAL(5, 4) NOT NULL DEFAULT 0 CHECK (DiscountPct >= 0 AND DiscountPct <= 0.50),
    CONSTRAINT UQ_OrderItems_Order_Product UNIQUE (OrderID, ProductID)
);

-- 7. Shipments (Order fulfillment & SLA tracking)
CREATE TABLE dbo.Shipments (
    ShipmentID          INT IDENTITY(50001, 1) PRIMARY KEY,
    OrderID             INT           NOT NULL UNIQUE REFERENCES dbo.Orders(OrderID),
    Carrier             VARCHAR(40)   NOT NULL,
    ShippedDate         DATETIME2     NULL,
    PromisedDelivery    DATE          NOT NULL,
    ActualDelivery      DATETIME2     NULL,
    ShippingCost        DECIMAL(10,2) NOT NULL CHECK (ShippingCost >= 0)
);
GO