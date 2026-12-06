-- ============================================================================
-- Kopi Ruang Kita - bagian alnfataa: View, DQL, dan Transaksi
-- Jalankan SETELAH schema.sql dan seed.sql (Supabase > SQL Editor).
-- Sudah diuji di PostgreSQL: 0 error.
-- ============================================================================


-- ============================================================================
-- BAGIAN 1 - AMANKAN VIEW (patch untuk schema.sql)
-- Tanpa ini, view berjalan dengan hak pemilik sehingga MENGABAIKAN RLS:
-- pengunjung tanpa login bisa membaca nama & email pelanggan lewat
-- v_order_summary. security_invoker membuat view mengikuti RLS tabel aslinya.
-- (Sebaiknya Fadhlan menambahkan WITH (security_invoker = true) langsung di
-- CREATE VIEW pada schema.sql; ALTER di bawah ini hasilnya sama.)
-- ============================================================================

ALTER VIEW v_menu_with_category SET (security_invoker = true);
ALTER VIEW v_order_summary      SET (security_invoker = true);
ALTER VIEW v_active_promos      SET (security_invoker = true);


-- ============================================================================
-- BAGIAN 2 - DQL (Data Query Language)
-- ============================================================================

-- DQL 1. INNER JOIN: produk beserta kategorinya
SELECT p.id, p.name AS produk, c.name AS kategori, p.price
FROM products p
INNER JOIN categories c ON c.id = p.category_id
ORDER BY c.id, p.id;

-- DQL 2. LEFT JOIN + GROUP BY: jumlah produk per kategori
SELECT c.name AS kategori, c.type, COUNT(p.id) AS jumlah_produk
FROM categories c
LEFT JOIN products p ON p.category_id = c.id
GROUP BY c.id, c.name, c.type
ORDER BY c.id;

-- DQL 3. JOIN 3 tabel (many-to-many): promo dan produk yang ikut promo
SELECT pr.title AS promo, pr.discount_type, p.name AS produk
FROM promos pr
JOIN product_promos pp ON pp.promo_id = pr.id
JOIN products p        ON p.id = pp.product_id
ORDER BY pr.id, p.id;

-- DQL 4. Fungsi agregasi: ringkasan pesanan
SELECT COUNT(*)                    AS jumlah_pesanan,
       SUM(total_amount)           AS total_pendapatan,
       ROUND(AVG(total_amount), 0) AS rata_rata_pesanan,
       MIN(total_amount)           AS pesanan_terkecil,
       MAX(total_amount)           AS pesanan_terbesar
FROM orders;

-- DQL 5. GROUP BY: penjualan per kategori (JOIN 3 tabel)
SELECT c.name AS kategori,
       SUM(oi.qty)      AS total_terjual,
       SUM(oi.subtotal) AS total_penjualan
FROM order_items oi
JOIN products p   ON p.id = oi.product_id
JOIN categories c ON c.id = p.category_id
GROUP BY c.name
ORDER BY total_penjualan DESC;

-- DQL 6. GROUP BY + HAVING: produk yang terjual minimal 3 unit
SELECT p.name AS produk, SUM(oi.qty) AS total_qty
FROM order_items oi
JOIN products p ON p.id = oi.product_id
GROUP BY p.id, p.name
HAVING SUM(oi.qty) >= 3
ORDER BY total_qty DESC, p.name;

-- DQL 7. GROUP BY + HAVING: jumlah dan nilai pesanan per status
SELECT status, COUNT(*) AS jumlah_pesanan, SUM(total_amount) AS total_nilai
FROM orders
GROUP BY status
HAVING COUNT(*) >= 1
ORDER BY jumlah_pesanan DESC;

-- DQL 8. Subquery skalar: produk dengan harga di atas rata-rata
SELECT name AS produk, price
FROM products
WHERE price > (SELECT AVG(price) FROM products)
ORDER BY price DESC, name;

-- DQL 9. Subquery IN: produk yang sedang ikut promo aktif
SELECT name AS produk, price
FROM products
WHERE id IN (
    SELECT pp.product_id
    FROM product_promos pp
    JOIN promos pr ON pr.id = pp.promo_id
    WHERE pr.is_active = TRUE
)
ORDER BY name;

-- DQL 10. Subquery EXISTS (correlated): pesanan yang memuat Croissant
SELECT o.id AS order_id, o.customer_name, o.order_date
FROM orders o
WHERE EXISTS (
    SELECT 1
    FROM order_items oi
    JOIN products p ON p.id = oi.product_id
    WHERE oi.order_id = o.id AND p.name LIKE 'Croissant%'
)
ORDER BY o.id;

-- DQL 11. Subquery NOT IN: produk yang belum pernah dipesan
SELECT id, name AS produk
FROM products
WHERE id NOT IN (SELECT DISTINCT product_id FROM order_items)
ORDER BY id;

-- DQL 12. Subquery di FROM (derived table): pelanggan dengan belanja > 50.000
SELECT t.customer_name, t.total_belanja
FROM (
    SELECT customer_name, SUM(total_amount) AS total_belanja
    FROM orders
    GROUP BY customer_name
) t
WHERE t.total_belanja > 50000
ORDER BY t.total_belanja DESC;

-- DQL 13. Stok menipis (kurang dari 35)
SELECT name AS produk, stock
FROM products
WHERE stock < 35
ORDER BY stock, name;

-- DQL 14. Memakai view
SELECT * FROM v_menu_with_category WHERE category_type = 'coffee' ORDER BY product_id;
SELECT * FROM v_order_summary ORDER BY order_id;
SELECT * FROM v_active_promos ORDER BY promo_id, product_id;

-- DQL 15. Cek konsistensi: total_amount harus sama dengan jumlah subtotal item
--         (hasil harus 0 baris)
SELECT o.id, o.total_amount, SUM(oi.subtotal) AS jumlah_item
FROM orders o
JOIN order_items oi ON oi.order_id = o.id
GROUP BY o.id, o.total_amount
HAVING o.total_amount <> SUM(oi.subtotal);


-- ============================================================================
-- BAGIAN 3 - TRANSAKSI (BEGIN / COMMIT / ROLLBACK)
-- ============================================================================

-- TRANSAKSI A (COMMIT): tambah pesanan multi-tabel + kurangi stok + catat log.
-- Semua berhasil bersama-sama, atau tidak ada yang tersimpan.
BEGIN;

INSERT INTO orders (customer_name, customer_email, customer_phone, total_amount, status)
VALUES ('Lina Kartika', 'lina@example.com', '081234567800', 36000, 'paid');

INSERT INTO order_items (order_id, product_id, qty, price_at_order, subtotal)
VALUES (currval(pg_get_serial_sequence('orders', 'id')), 6, 2, 18000, 36000);

UPDATE products SET stock = stock - 2 WHERE id = 6;

INSERT INTO stock_logs (product_id, change_qty, reason)
VALUES (6, -2, 'Penjualan pesanan baru (transaksi A)');

COMMIT;

-- Cek hasil transaksi A
SELECT o.id, o.customer_name, oi.qty, p.name AS produk, p.stock AS stok_sekarang
FROM orders o
JOIN order_items oi ON oi.order_id = o.id
JOIN products p     ON p.id = oi.product_id
WHERE o.customer_name = 'Lina Kartika';


-- TRANSAKSI B (ROLLBACK): hapus data lalu batalkan.
BEGIN;

DELETE FROM order_items WHERE order_id = 1;
DELETE FROM orders      WHERE id = 1;

SELECT COUNT(*) AS pesanan_1_di_dalam_transaksi FROM orders WHERE id = 1;   -- 0

ROLLBACK;

SELECT COUNT(*) AS pesanan_1_setelah_rollback   FROM orders WHERE id = 1;   -- 1
SELECT COUNT(*) AS item_pesanan_1_setelah_rollback FROM order_items WHERE order_id = 1;  -- 2


-- TRANSAKSI C (COMMIT): restock produk + catat log dalam satu transaksi.
BEGIN;

UPDATE products SET stock = stock + 20 WHERE id = 6;

INSERT INTO stock_logs (product_id, change_qty, reason)
VALUES (6, 20, 'Restock Kopi Susu Gula Aren (transaksi C)');

COMMIT;

SELECT id, name AS produk, stock FROM products WHERE id = 6;


-- TRANSAKSI D (ROLLBACK otomatis): pengurangan stok melebihi persediaan
-- melanggar CHECK (stock >= 0), sehingga seluruh perubahan dibatalkan.
DO $$
BEGIN
    UPDATE products SET stock = stock - 1000 WHERE id = 1;
    INSERT INTO stock_logs (product_id, change_qty, reason)
    VALUES (1, -1000, 'Percobaan stok melebihi persediaan');
EXCEPTION
    WHEN check_violation THEN
        RAISE NOTICE 'Stok tidak cukup - transaksi dibatalkan, tidak ada data yang berubah.';
END $$;

SELECT id, name AS produk, stock FROM products WHERE id = 1;   -- tetap 50
