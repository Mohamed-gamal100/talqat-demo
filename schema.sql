-- طلقات · Talqat delivery demo — SQLite schema
PRAGMA foreign_keys = ON;

CREATE TABLE customers (
  id TEXT PRIMARY KEY, name_ar TEXT NOT NULL, name_en TEXT, phone TEXT, email TEXT
);
CREATE TABLE store_categories (
  id TEXT PRIMARY KEY, name_ar TEXT NOT NULL, name_en TEXT, icon TEXT
);
CREATE TABLE stores (
  id TEXT PRIMARY KEY,
  name_ar TEXT NOT NULL, name_en TEXT,
  category TEXT REFERENCES store_categories(id),
  area_ar TEXT, area_en TEXT,
  rating REAL DEFAULT 0, prep_minutes INTEGER DEFAULT 30,
  delivery_fee INTEGER DEFAULT 0, min_order INTEGER DEFAULT 0,
  is_open INTEGER DEFAULT 1
);
CREATE TABLE products (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL REFERENCES stores(id),
  name_ar TEXT NOT NULL, name_en TEXT,
  desc_ar TEXT, desc_en TEXT,
  section_ar TEXT, section_en TEXT,
  price INTEGER NOT NULL, is_available INTEGER DEFAULT 1
);
CREATE TABLE mart_categories (
  id TEXT PRIMARY KEY, name_ar TEXT NOT NULL, name_en TEXT, icon TEXT, sort INTEGER DEFAULT 0
);
CREATE TABLE mart_items (
  id TEXT PRIMARY KEY,
  category_id TEXT NOT NULL REFERENCES mart_categories(id),
  name_ar TEXT NOT NULL, name_en TEXT,
  unit_ar TEXT, unit_en TEXT,
  price INTEGER NOT NULL,
  stock_qty INTEGER NOT NULL DEFAULT 0,
  low_stock_at INTEGER NOT NULL DEFAULT 5
);
CREATE TABLE drivers (
  id TEXT PRIMARY KEY, name TEXT NOT NULL, name_en TEXT, phone TEXT,
  vehicle_ar TEXT, vehicle_en TEXT, status TEXT DEFAULT 'offline'
);
CREATE TABLE addresses (
  id TEXT PRIMARY KEY, customer_id TEXT REFERENCES customers(id),
  label_ar TEXT, label_en TEXT, text_ar TEXT, text_en TEXT, area_ar TEXT, area_en TEXT
);
CREATE TABLE orders (
  id TEXT PRIMARY KEY, code TEXT UNIQUE NOT NULL,
  customer_id TEXT REFERENCES customers(id),
  store_id TEXT REFERENCES stores(id),
  driver_id TEXT REFERENCES drivers(id),
  status TEXT NOT NULL DEFAULT 'pending',
  subtotal INTEGER NOT NULL, delivery_fee INTEGER DEFAULT 0, discount INTEGER DEFAULT 0,
  total INTEGER NOT NULL, payment_method TEXT DEFAULT 'cash',
  address_id TEXT REFERENCES addresses(id),
  placed_at TEXT NOT NULL, accepted_at TEXT, ready_at TEXT, picked_at TEXT,
  delivered_at TEXT, cancelled_at TEXT,
  note_ar TEXT, note_en TEXT, rating INTEGER
);
CREATE TABLE order_items (
  id TEXT PRIMARY KEY,
  order_id TEXT NOT NULL REFERENCES orders(id),
  product_id TEXT REFERENCES products(id),
  mart_item_id TEXT REFERENCES mart_items(id),
  name_ar TEXT, name_en TEXT,
  qty INTEGER NOT NULL, unit_price INTEGER NOT NULL, line_total INTEGER NOT NULL
);
CREATE TABLE order_events (
  id TEXT PRIMARY KEY, order_id TEXT NOT NULL REFERENCES orders(id),
  status TEXT NOT NULL, at TEXT NOT NULL, note_ar TEXT, note_en TEXT
);
CREATE TABLE stock_movements (
  id TEXT PRIMARY KEY,
  mart_item_id TEXT NOT NULL REFERENCES mart_items(id),
  delta INTEGER NOT NULL, reason TEXT, order_id TEXT, at TEXT NOT NULL, balance_after INTEGER
);
CREATE TABLE promos (
  code TEXT PRIMARY KEY, type TEXT NOT NULL, value INTEGER NOT NULL,
  min_order INTEGER DEFAULT 0, active INTEGER DEFAULT 1, desc_ar TEXT, desc_en TEXT
);

-- views
CREATE VIEW v_order_summary AS
SELECT o.code, s.name_ar AS store_ar, s.name_en AS store_en, o.status, o.total,
       o.payment_method, COALESCE(d.name, '—') AS driver, o.placed_at
FROM orders o
JOIN stores s ON s.id = o.store_id
LEFT JOIN drivers d ON d.id = o.driver_id;

CREATE VIEW v_low_stock AS
SELECT m.id, m.name_ar, m.name_en, m.stock_qty, m.low_stock_at, c.name_ar AS category_ar
FROM mart_items m JOIN mart_categories c ON c.id = m.category_id
WHERE m.stock_qty <= m.low_stock_at
ORDER BY m.stock_qty;

CREATE VIEW v_store_sales AS
SELECT s.name_ar AS store_ar, s.name_en AS store_en,
       COUNT(o.id) AS delivered_orders, COALESCE(SUM(o.total), 0) AS revenue
FROM stores s LEFT JOIN orders o ON o.store_id = s.id AND o.status = 'delivered'
GROUP BY s.id;

CREATE VIEW v_item_sales AS
SELECT oi.name_ar, oi.name_en, SUM(oi.qty) AS qty_sold, SUM(oi.line_total) AS revenue
FROM order_items oi JOIN orders o ON o.id = oi.order_id
WHERE o.status = 'delivered'
GROUP BY oi.name_ar
ORDER BY qty_sold DESC;
