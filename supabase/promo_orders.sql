--(1)promo aktif
SELECT
    id,
    title,
    description,
    discount_type,
    discount_value,
    start_date,
    end_date
FROM promos
WHERE is_active = TRUE
    AND CURRENT_DATE BETWEEN start_date AND end_date;

--(2)promo beserta produk yang terkait
SELECT
    pr.id AS promo_id,
    pr.title AS nama_promo,
    p.id AS product_id,
    p.name AS nama_produk,
    p.price AS harga_produk,
    pr.discount_type,
    pr.discount_value
FROM product_promos pp
JOIN promos pr
    ON pp.promo_id = pr.id
JOIN products p
    ON pp.product_id = p.id
WHERE pr.is_active = TRUE;

--(3)daftar pesanan pelanggan
SELECT
    id AS order_id,
    customer_name,
    customer_email,
    customer_phone,
    order_date,
    total_amount,
    status
FROM orders
ORDER BY order_date DESC;

--(4)detail pesanan beserta produk
SELECT
    o.id AS order_id,
    o.customer_name,
    p.name AS nama_produk,
    oi.qty AS jumlah,
    oi.price_at_order AS harga_saat_pesan,
    oi.subtotal
FROM order_items oi
JOIN orders o
    ON oi.order_id = o.id
JOIN products p
    ON oi.product_id = p.id
ORDER BY o.id;

--(5)hitung jumlah, total, dan rata-rata pesanan
SELECT
    COUNT(*) AS jumlah_pesanan,
    SUM(total_amount) AS total_pendapatan,
    AVG(total_amount) AS rata_rata_pesanan
FROM orders
WHERE status IN ('paid', 'completed');

--(6)hitung jumlah pesanan berdasarkan status
SELECT
    status,
    COUNT(*) AS jumlah_pesanan,
    SUM(total_amount) AS total_nilai_pesanan
FROM orders
GROUP BY status
ORDER BY status;

--(7)pesanan diatas nilai rata-rata
SELECT
    id,
    customer_name,
    total_amount,
    status
FROM orders
WHERE total_amount > (
    SELECT AVG(total_amount)
    FROM orders
)
ORDER BY total_amount DESC;

--(8)TRANSAKSI PEMESANAN DAN PENGURANGAN STOK
BEGIN;

DO $$
DECLARE
    v_product_id INTEGER := 1;
    v_qty INTEGER := 1;
    v_order_id INTEGER;
    v_price NUMERIC;
    v_stock INTEGER;
BEGIN
    -- Memeriksa produk dan mengunci data stok
    SELECT price, stock
    INTO v_price, v_stock
    FROM products
    WHERE id = v_product_id
    FOR UPDATE;

    -- Memastikan produk tersedia
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Produk tidak ditemukan';
    END IF;

    -- Memastikan stok mencukupi
    IF v_stock < v_qty THEN
        RAISE EXCEPTION 'Stok produk tidak mencukupi';
    END IF;

    -- Membuat pesanan baru
    INSERT INTO orders (
    customer_name,
    customer_email,
    total_amount,
    status
)
VALUES (
    'Contoh Pelanggan',
    'contoh@email.com',
    v_price * v_qty,
    'pending'
)
RETURNING id INTO v_order_id;

    -- Menyimpan detail pesanan
    INSERT INTO order_items (
        order_id,
        product_id,
        qty,
        price_at_order,
        subtotal
    )
    VALUES (
        v_order_id,
        v_product_id,
        v_qty,
        v_price,
        v_price * v_qty
    );

    -- Mengurangi stok produk
    UPDATE products
    SET stock = stock - v_qty
    WHERE id = v_product_id;

    -- Mencatat perubahan stok
    INSERT INTO stock_logs (
        product_id,
        change_qty,
        reason
    )
    VALUES (
        v_product_id,
        -v_qty,
        'Pesanan #' || v_order_id
    );

    RAISE NOTICE 'Pesanan berhasil dibuat. ID: %', v_order_id;
END;
$$;

COMMIT;

-- (9)TRANSAKSI ROLLBACK
BEGIN;

UPDATE products
SET stock = stock - 1
WHERE id = 1;

ROLLBACK;

-- (10)PERUBAHAN STOK PRODUK
SELECT
    sl.id AS log_id,
    p.name AS nama_produk,
    sl.change_qty AS perubahan_stok,
    sl.reason AS keterangan,
    sl.created_at AS tanggal_perubahan
FROM stock_logs sl
JOIN products p
    ON sl.product_id = p.id
ORDER BY sl.created_at DESC;