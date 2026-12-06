-- ============================================================================
-- Kopi Ruang Kita — schema.sql (DRAFT)
-- Proyek: Pemrograman Web (ILK2106/ILK2107) + Basis Data UAS (Lab BD 1)
-- Repo: axelmychro/kopi-ruang-kita — React 19 + Vite + Tailwind, live di Vercel
-- Database: PostgreSQL di Supabase
--
-- CARA PAKAI (Supabase Dashboard > SQL Editor):
--   1. Jalankan file ini dulu (schema.sql)
--   2. Lalu jalankan seed.sql
--   3. Isi env di Vercel: VITE_SUPABASE_URL, VITE_SUPABASE_ANON_KEY
--
-- CATATAN PENTING:
--   - Tabel contact_messages dipertahankan persis seperti di repo sekarang
--     (id uuid, RLS anon INSERT, SELECT hanya authenticated), supaya
--     Contact.jsx yang sudah ada tidak rusak.
--   - Tabel baru memakai id SERIAL (integer) supaya seed gampang dirujuk
--     dengan FK 1, 2, 3, ... — ini disengaja untuk keperluan kuliah/pgAdmin.
--   - FK sengaja dibuat lewat ALTER TABLE (bukan inline) supaya memenuhi
--     syarat DDL UAS: CREATE TABLE + ALTER TABLE tambah foreign key.
--   - Semua tabel dibuat minimal 10 baris di seed.sql (syarat UAS BD).
--     categories dan promos di frontend aslinya cuma 3, jadi di seed
--     ditambah varian sampai 10 — lihat CATATAN.md.
-- ============================================================================
-- Bersihkan dulu supaya file bisa dijalankan ulang di database kosong/dev.
-- HATI-HATI: jangan jalankan bagian DROP ini di database produksi berisi data.
DROP VIEW IF EXISTS v_order_summary;

DROP VIEW IF EXISTS v_menu_with_category;

DROP VIEW IF EXISTS v_active_promos;

DROP TABLE IF EXISTS stock_logs CASCADE;

DROP TABLE IF EXISTS contact_messages CASCADE;

DROP TABLE IF EXISTS order_items CASCADE;

DROP TABLE IF EXISTS orders CASCADE;

DROP TABLE IF EXISTS product_promos CASCADE;

DROP TABLE IF EXISTS promos CASCADE;

DROP TABLE IF EXISTS products CASCADE;

DROP TABLE IF EXISTS categories CASCADE;

-- ----------------------------------------------------------------------------
-- TAHAP 1 — DDL: CREATE TABLE
-- ----------------------------------------------------------------------------
CREATE TABLE categories (
  id SERIAL PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  slug TEXT NOT NULL UNIQUE,
  type TEXT NOT NULL CHECK (type IN ('coffee', 'non-coffee', 'snack')),
  description TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now ()
);

CREATE TABLE products (
  id SERIAL PRIMARY KEY,
  category_id INT NOT NULL,
  name TEXT NOT NULL,
  description TEXT,
  price INT NOT NULL CHECK (price > 0),
  stock INT NOT NULL DEFAULT 0 CHECK (stock >= 0),
  image_url TEXT,
  is_available BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now ()
);

CREATE TABLE promos (
  id SERIAL PRIMARY KEY,
  title TEXT NOT NULL,
  description TEXT,
  discount_type TEXT NOT NULL CHECK (
    discount_type IN ('percent', 'bogo', 'bundle', 'fixed')
  ),
  discount_value NUMERIC(10, 2) NOT NULL DEFAULT 0 CHECK (discount_value >= 0),
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  terms TEXT,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now (),
  CHECK (end_date >= start_date)
);

-- Tabel junction many-to-many: 1 produk bisa ikut banyak promo, 1 promo
-- bisa berlaku untuk banyak produk. Ini yang membuat JOIN 3 tabel mungkin.
CREATE TABLE product_promos (
  product_id INT NOT NULL,
  promo_id INT NOT NULL,
  PRIMARY KEY (product_id, promo_id)
);

CREATE TABLE orders (
  id SERIAL PRIMARY KEY,
  customer_name TEXT NOT NULL,
  customer_email TEXT NOT NULL,
  customer_phone TEXT,
  order_date TIMESTAMPTZ NOT NULL DEFAULT now (),
  total_amount INT NOT NULL DEFAULT 0 CHECK (total_amount >= 0),
  status TEXT NOT NULL DEFAULT 'pending' CHECK (
    status IN ('pending', 'paid', 'completed', 'cancelled')
  )
);

CREATE TABLE order_items (
  id SERIAL PRIMARY KEY,
  order_id INT NOT NULL,
  product_id INT NOT NULL,
  qty INT NOT NULL CHECK (qty > 0),
  price_at_order INT NOT NULL CHECK (price_at_order > 0),
  subtotal INT NOT NULL CHECK (subtotal >= 0)
);

-- Tabel yang SUDAH ADA di repo (dipertahankan apa adanya).
CREATE TABLE contact_messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid (),
  name TEXT NOT NULL,
  email TEXT NOT NULL,
  message TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now ()
);

CREATE TABLE stock_logs (
  id SERIAL PRIMARY KEY,
  product_id INT NOT NULL,
  change_qty INT NOT NULL,
  reason TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now ()
);

-- ----------------------------------------------------------------------------
-- TAHAP 1 (lanjutan) — DDL: ALTER TABLE, tambah foreign key
-- ----------------------------------------------------------------------------
ALTER TABLE products ADD CONSTRAINT fk_products_category FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE RESTRICT;

ALTER TABLE product_promos ADD CONSTRAINT fk_product_promos_product FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE,
ADD CONSTRAINT fk_product_promos_promo FOREIGN KEY (promo_id) REFERENCES promos (id) ON DELETE CASCADE;

ALTER TABLE order_items ADD CONSTRAINT fk_order_items_order FOREIGN KEY (order_id) REFERENCES orders (id) ON DELETE CASCADE,
ADD CONSTRAINT fk_order_items_product FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE RESTRICT;

ALTER TABLE stock_logs ADD CONSTRAINT fk_stock_logs_product FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE RESTRICT;

-- Contoh ALTER lain untuk file UAS (opsional, sudah dicakup di atas):
-- ALTER TABLE products ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT now();
-- ----------------------------------------------------------------------------
-- INDEX — supaya filter menu & JOIN order cepat
-- ----------------------------------------------------------------------------
CREATE INDEX idx_products_category_id ON products (category_id);

CREATE INDEX idx_products_is_available ON products (is_available);

CREATE INDEX idx_order_items_order_id ON order_items (order_id);

CREATE INDEX idx_order_items_product_id ON order_items (product_id);

CREATE INDEX idx_orders_order_date ON orders (order_date);

CREATE INDEX idx_promos_is_active ON promos (is_active);

-- ----------------------------------------------------------------------------
-- TAHAP 3 — VIEW (minimal 2 view, masing-masing gabung >= 2 tabel)
-- ----------------------------------------------------------------------------
-- View 1: menu + kategori (dipakai halaman Menu, ganti assets.json)
CREATE
OR REPLACE VIEW v_menu_with_category AS
SELECT
  p.id AS product_id,
  p.name AS product_name,
  p.description,
  p.price,
  p.stock,
  p.image_url,
  p.is_available,
  c.id AS category_id,
  c.name AS category_name,
  c.slug AS category_slug,
  c.type AS category_type
FROM
  products p
  INNER JOIN categories c ON c.id = p.category_id;

-- View 2: ringkasan order (dipakai halaman admin / laporan)
CREATE
OR REPLACE VIEW v_order_summary AS
SELECT
  o.id AS order_id,
  o.customer_name,
  o.customer_email,
  o.order_date,
  o.status,
  COUNT(oi.id) AS item_count,
  SUM(oi.qty) AS total_qty,
  SUM(oi.subtotal) AS total_from_items,
  o.total_amount
FROM
  orders o
  INNER JOIN order_items oi ON oi.order_id = o.id
  INNER JOIN products p ON p.id = oi.product_id
GROUP BY
  o.id,
  o.customer_name,
  o.customer_email,
  o.order_date,
  o.status,
  o.total_amount;

-- View 3 (tambahan): promo aktif + produknya
CREATE
OR REPLACE VIEW v_active_promos AS
SELECT
  pr.id AS promo_id,
  pr.title,
  pr.discount_type,
  pr.discount_value,
  pr.start_date,
  pr.end_date,
  p.id AS product_id,
  p.name AS product_name,
  p.price
FROM
  promos pr
  INNER JOIN product_promos pp ON pp.promo_id = pr.id
  INNER JOIN products p ON p.id = pp.product_id
WHERE
  pr.is_active = TRUE;

-- ----------------------------------------------------------------------------
-- ROW LEVEL SECURITY (RLS) — Supabase
-- Prinsip: anon (pengunjung web) boleh baca menu/promo & kirim order/pesan,
-- tapi TIDAK boleh ubah/hapus data. Admin (authenticated) boleh baca semua.
-- JANGAN taruh service_role key di frontend (VITE_*).
-- ----------------------------------------------------------------------------
ALTER TABLE categories ENABLE ROW LEVEL SECURITY;

ALTER TABLE products ENABLE ROW LEVEL SECURITY;

ALTER TABLE promos ENABLE ROW LEVEL SECURITY;

ALTER TABLE product_promos ENABLE ROW LEVEL SECURITY;

ALTER TABLE orders ENABLE ROW LEVEL SECURITY;

ALTER TABLE order_items ENABLE ROW LEVEL SECURITY;

ALTER TABLE contact_messages ENABLE ROW LEVEL SECURITY;

ALTER TABLE stock_logs ENABLE ROW LEVEL SECURITY;

-- Baca menu/promo: anon + authenticated
CREATE POLICY "anon read categories" ON categories FOR
SELECT
  TO anon,
  authenticated USING (TRUE);

CREATE POLICY "anon read products" ON products FOR
SELECT
  TO anon,
  authenticated USING (is_available = TRUE);

CREATE POLICY "admin read all products" ON products FOR
SELECT
  TO authenticated USING (TRUE);

CREATE POLICY "anon read promos" ON promos FOR
SELECT
  TO anon,
  authenticated USING (is_active = TRUE);

CREATE POLICY "anon read product_promos" ON product_promos FOR
SELECT
  TO anon,
  authenticated USING (TRUE);

-- Buat order: anon boleh INSERT orders + order_items, tidak boleh SELECT/UPDATE
CREATE POLICY "anon insert orders" ON orders FOR INSERT TO anon,
authenticated
WITH
  CHECK (TRUE);

CREATE POLICY "admin read orders" ON orders FOR
SELECT
  TO authenticated USING (TRUE);

CREATE POLICY "anon insert order_items" ON order_items FOR INSERT TO anon,
authenticated
WITH
  CHECK (TRUE);

CREATE POLICY "admin read order_items" ON order_items FOR
SELECT
  TO authenticated USING (TRUE);

-- Form kontak (sudah ada di repo, dipertahankan):
-- anon INSERT, SELECT hanya authenticated
CREATE POLICY "anon insert contact_messages" ON contact_messages FOR INSERT TO anon,
authenticated
WITH
  CHECK (TRUE);

CREATE POLICY "admin read contact_messages" ON contact_messages FOR
SELECT
  TO authenticated USING (TRUE);

-- stock_logs: hanya authenticated (admin)
CREATE POLICY "admin all stock_logs" ON stock_logs FOR ALL TO authenticated USING (TRUE)
WITH
  CHECK (TRUE);
