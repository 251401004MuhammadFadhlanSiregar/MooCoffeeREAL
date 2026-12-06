# 10 Query DQL — Kopi Ruang Kita (Catalog)

Owner: Yafi Khairohid (251401034). Jalankan di SQL Editor Supabase setelah `catalog.sql`.

Tabel: `categories`, `products` (lihat `supabase/catalog.sql`).

---

### 1. JOIN 2 tabel — produk + kategori halus

```sql
SELECT p.name AS product_name,
       c.name AS category_name,
       c.menu_group,
       p.price
FROM products p
INNER JOIN categories c ON p.category_id = c.id
ORDER BY c.sort_order, p.name;
```

### 2. JOIN 2 tabel + filter menu_group (frontend Coffee)

```sql
SELECT p.name, p.price, c.name AS category_name
FROM products p
INNER JOIN categories c ON p.category_id = c.id
WHERE c.menu_group = 'coffee'
  AND p.is_available = true
ORDER BY p.price ASC;
```

### 3. GROUP BY — jumlah produk per menu_group

```sql
SELECT c.menu_group,
       COUNT(*) AS total_products
FROM categories c
LEFT JOIN products p ON p.category_id = c.id
GROUP BY c.menu_group
ORDER BY c.menu_group;
```

### 4. JOIN + AGGREGASI — harga rata-rata per kategori halus

```sql
SELECT c.name AS category_name,
       c.menu_group,
       COUNT(p.id) AS product_count,
       ROUND(AVG(p.price), 2) AS avg_price,
       MIN(p.price) AS min_price,
       MAX(p.price) AS max_price
FROM categories c
LEFT JOIN products p ON p.category_id = c.id
GROUP BY c.id, c.name, c.menu_group, c.sort_order
ORDER BY c.sort_order;
```

### 5. Subquery — produk dengan harga di atas rata-rata seluruh menu

```sql
SELECT p.name, p.price, c.name AS category_name
FROM products p
JOIN categories c ON p.category_id = c.id
WHERE p.price > (SELECT AVG(price) FROM products)
ORDER BY p.price DESC;
```

### 6. LEFT JOIN — kategori tanpa produk (validasi seed)

```sql
SELECT c.name, c.slug, c.menu_group,
       COUNT(p.id) AS product_count
FROM categories c
LEFT JOIN products p ON p.category_id = c.id
GROUP BY c.id, c.name, c.slug, c.menu_group
HAVING COUNT(p.id) = 0;
```

### 7. Filter kombinasi — stok menipis + tersedia

```sql
SELECT p.name, p.stock, p.price, c.menu_group
FROM products p
JOIN categories c ON p.category_id = c.id
WHERE p.is_available = true
  AND p.stock <= 35
ORDER BY p.stock ASC, p.name;
```

### 8. Pencarian LIKE — produk "latte" / "kopi"

```sql
SELECT p.name, p.price, c.name AS category_name, c.menu_group
FROM products p
JOIN categories c ON p.category_id = c.id
WHERE p.name ILIKE '%latte%'
   OR p.name ILIKE '%kopi%'
ORDER BY p.name;
```

### 9. ORDER + LIMIT — 5 termurah per konsep (harga naik)

```sql
SELECT p.name, p.price, c.menu_group
FROM products p
JOIN categories c ON p.category_id = c.id
WHERE p.is_available = true
ORDER BY p.price ASC, p.name ASC
LIMIT 5;
```

### 10. Agregasi per menu_group + jumlah kategori

```sql
SELECT c.menu_group,
       COUNT(DISTINCT c.id) AS total_categories,
       COUNT(p.id) AS total_products,
       SUM(p.stock) AS total_stock,
       ROUND(AVG(p.price), 2) AS avg_price
FROM categories c
JOIN products p ON p.category_id = c.id
GROUP BY c.menu_group
ORDER BY total_products DESC;
```

---

## Ringkasan bobot query

| # | Pola |
|---|---|
| 1–2 | INNER JOIN + WHERE |
| 3–4 | JOIN + GROUP BY + agregat |
| 5 | Subquery scalar |
| 6 | LEFT JOIN + HAVING |
| 7–8 | Filter multi-kolom + LIKE |
| 9 | ORDER BY + LIMIT |
| 10 | Multi-agregat per grup |
