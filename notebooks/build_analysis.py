import os
import pyodbc
import pandas as pd
import matplotlib.pyplot as plt

SERVER = os.getenv("SQL_SERVER", r"localhost\SQLEXPRESS")
DATABASE = "CustomerOrderManagement"

odbc_drivers = [d for d in pyodbc.drivers() if "ODBC Driver" in d and "SQL Server" in d]
driver = sorted(odbc_drivers)[-1] if odbc_drivers else "SQL Server"
extra = "TrustServerCertificate=yes;" if "ODBC Driver" in driver else ""

conn_str = f"DRIVER={{{driver}}};SERVER={SERVER};DATABASE={DATABASE};Trusted_Connection=yes;{extra}"
conn = pyodbc.connect(conn_str)

wh_df = pd.read_sql(
"""
SELECT
    w.WarehouseName,
    AVG(CAST(DATEDIFF(HOUR, o.OrderDate, s.ShippedDate) AS FLOAT)) AS AvgDispatchHours,
    100.0 * SUM(CASE WHEN CAST(s.ActualDelivery AS DATE) > s.PromisedDelivery THEN 1 ELSE 0 END) / COUNT(*) AS SLABreachPct
FROM dbo.Warehouses w
JOIN dbo.Orders o ON w.WarehouseID = o.WarehouseID
JOIN dbo.Shipments s ON o.OrderID = s.OrderID
WHERE o.OrderStatus = 'Completed'
GROUP BY w.WarehouseName
ORDER BY SLABreachPct DESC
""",
conn,
)

carrier_df = pd.read_sql(
"""
SELECT
    s.Carrier,
    100.0 * SUM(CASE WHEN CAST(s.ActualDelivery AS DATE) > s.PromisedDelivery THEN 1 ELSE 0 END) / COUNT(*) AS SLABreachPct,
    AVG(s.ShippingCost) AS AvgShippingCost
FROM dbo.Shipments s
JOIN dbo.Orders o ON s.OrderID = o.OrderID
WHERE o.OrderStatus = 'Completed'
GROUP BY s.Carrier
ORDER BY SLABreachPct DESC
""",
conn,
)

sku_df = pd.read_sql(
"""
SELECT
    p.SKU,
    SUM(oi.Quantity * oi.UnitPrice * (1 - oi.DiscountPct)) AS NetRevenue
FROM dbo.Order_Items oi
JOIN dbo.Orders o ON oi.OrderID = o.OrderID
JOIN dbo.Products p ON oi.ProductID = p.ProductID
WHERE o.OrderStatus <> 'Cancelled'
GROUP BY p.SKU
ORDER BY NetRevenue DESC
""",
conn,
)

conn.close()

fig, ax1 = plt.subplots(figsize=(8, 4.5))
ax1.bar(wh_df["WarehouseName"], wh_df["SLABreachPct"], color="#2b5c8f", width=0.55)
ax1.set_ylabel("SLA Breach Rate (%)", color="#2b5c8f")
ax1.set_ylim(0, 115)
ax1.tick_params(axis="x", rotation=20)
ax2 = ax1.twinx()
ax2.plot(wh_df["WarehouseName"], wh_df["AvgDispatchHours"], color="#c0392b", marker="o", linewidth=2)
ax2.set_ylabel("Avg Dispatch Time (Hours)", color="#c0392b")
ax2.set_ylim(0, 75)
plt.title("Warehouse SLA Breach Rate vs. Average Dispatch Time")
plt.tight_layout()
plt.savefig("diagrams/warehouse_sla_and_dispatch.png", dpi=180)
plt.close()

fig, ax = plt.subplots(figsize=(7.5, 4.5))
bars = ax.barh(carrier_df["Carrier"][::-1], carrier_df["SLABreachPct"][::-1], color="#3b7a57")
ax.set_xlabel("SLA Breach Rate (%)")
ax.set_xlim(0, 90)
labels = [f"{p:.1f}% (INR {c:.0f})" for p, c in zip(carrier_df["SLABreachPct"][::-1], carrier_df["AvgShippingCost"][::-1])]
ax.bar_label(bars, labels=labels, padding=5, fontsize=9)
plt.title("Carrier SLA Breach Rate & Average Shipping Cost")
plt.tight_layout()
plt.savefig("diagrams/carrier_sla_vs_cost.png", dpi=180)
plt.close()

sku_df["CumPct"] = 100.0 * sku_df["NetRevenue"].cumsum() / sku_df["NetRevenue"].sum()
fig, ax1 = plt.subplots(figsize=(9, 4.5))
ax1.bar(sku_df["SKU"], sku_df["NetRevenue"] / 1e6, color="#4a6fa5")
ax1.set_ylabel("Net Revenue (INR Millions)", color="#4a6fa5")
ax1.tick_params(axis="x", rotation=35)
ax2 = ax1.twinx()
ax2.plot(sku_df["SKU"], sku_df["CumPct"], color="#d97706", marker="s", linewidth=2)
ax2.set_ylabel("Cumulative Revenue (%)", color="#d97706")
ax2.set_ylim(0, 110)
plt.title("SKU Revenue Pareto (2024-2026)")
plt.tight_layout()
plt.savefig("diagrams/abc_pareto_revenue.png", dpi=180)
plt.close()

print("Charts generated successfully.")

