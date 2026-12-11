# Customer Order Management System (SQL Server)

End-to-end relational database design, operational bottleneck analysis, and T-SQL query optimization for a multi-region B2B order fulfillment network (2024-2026).

## Business Problem
Fulfillment delays, recurring warehouse stockouts, and inconsistent carrier SLAs were tying up revenue in backorders. This project models a normalized 3NF transactional database in SQL Server and uses T-SQL to isolate warehouse vs. carrier bottlenecks, classify SKU revenue concentration, and tune slow reporting queries.

## Database Schema (3NF)
Designed across 7 relational tables (Customers, Warehouses, Products, Inventory, Orders, Order_Items, Shipments) with primary/foreign keys, CHECK constraints, and unique composite keys.

![ER Diagram](diagrams/er_diagram.png)

## Repository Structure
| File | Purpose |
|---|---|
| sql/01_create_schema.sql | 3NF table definitions, constraints, and foreign-key relationships |
| sql/02_seed_data.sql | Deterministic 2024-2026 dataset (1,500 orders, 3,000 order lines, 1,425 shipments) |
| sql/03_order_cycle_and_bottlenecks.sql | Revenue pipeline, warehouse dispatch times, carrier SLA scorecards, and Warehouse x Carrier root-cause matrix |
| sql/04_demand_and_inventory_kpis.sql | Window functions (LAG, DENSE_RANK, ROW_NUMBER, rolling YTD), repeat purchase cadence, ABC Pareto classification, and stockout risk alerts |
| sql/05_query_optimization.sql | Composite covering and filtered non-clustered indexes with SET STATISTICS IO, TIME ON benchmarks |

## Key Findings
* Revenue at Risk: Out of 1,500 orders, 91 orders (INR 21.29M) are stuck in Backordered status and 75 orders (INR 37.50M) were cancelled, compared to 1,310 completed orders (INR 351.78M).
* Warehouse Bottleneck: WH-East-Kolkata averages 60.0 hours to dispatch (2x slower than the ~29-30 hour baseline at other hubs), resulting in a 17.0% backorder rate and 100% SLA breach rate.
* Carrier Performance: DTDC drives the highest SLA breach rate (73.92%) at the highest average shipping cost (INR 335.63), while BlueDart maintains 0.00% late deliveries at the lowest cost (INR 316.39). Isolating Warehouse x Carrier pairs confirms DTDC still breaches ~66% of SLAs even at healthy warehouses outside Kolkata.
* Inventory and Pareto Risk: The top 5 Class-A SKUs generate 65.82% of total net revenue. Six warehouse-SKU combinations are currently at zero stock (4 in Kolkata, 2 in Delhi), including Class-A ProBook 14 Business Laptop (HW-LAP-01, 38 units backordered in Kolkata).

## Query Optimization Benchmark (Order_Items SKU Rollup)
Adding IX_OrderItems_ProductID_Covering eliminated the full clustered index scan on Order_Items for single-SKU revenue queries:

| Metric | Before Indexing | After Indexing | Improvement |
|---|---|---|---|
| Operator | Clustered Index Scan | Non-Clustered Index Seek | Scan eliminated |
| Logical Reads | 17 | 4 | -76.5% |
| Elapsed Time | 114 ms | 31 ms | -72.8% |

Before (Clustered Index Scan):
![Query C Before Indexing](diagrams/query_c_before.png)

After (Non-Clustered Index Seek):
![Query C After Indexing](diagrams/query_c_after.png)

## How to Run Locally
1. Open SQL Server Management Studio (SSMS) and connect to a local SQL Server instance.
2. Execute sql/01_create_schema.sql through sql/05_query_optimization.sql in order.
3. Enable Include Actual Execution Plan (Ctrl + M) before running 05_query_optimization.sql to reproduce the I/O and execution plan benchmarks.
