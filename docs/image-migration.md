# Migrasi Gambar Produk ke Supabase Storage

Owner: Yafi Khairohid (251401034). **Manual** — tidak ada kredensial di repo.

## Sumber

| Lokasi | Isi |
|---|---|
| `src/assets/menu-*.jpg` | 20 foto menu (dipakai fallback frontend) |
| `src/assets/assets.json` | `menus[]` + `assets[]` (nama, slug, Unsplash URL) |

Nama file tujuan mengikuti `products.image_url` di `supabase/catalog.sql`:

```
products/<product-slug>.jpg
```

## Prasyarat

1. Project Supabase aktif.
2. Bucket Storage dibuat: nama **`product-images`** (public).
3. Login ke Dashboard → Storage.

## Langkah upload

1. Buka **Storage → product-images → New bucket** (sekali saja).
2. Buat folder **`products`** di dalam bucket.
3. Upload 20 file dari `src/assets/` dengan mapping:

| File sumber (`src/assets/`) | Object path (`product-images/`) |
|---|---|
| `menu-coffee-susu_gula_aren.jpg` | `products/kopi-susu-gula-aren.jpg` |
| `menu-coffee-americano.jpg` | `products/kopi-americano.jpg` |
| `menu-coffee-espresso.jpg` | `products/espresso.jpg` |
| `menu-coffee-cappuccino.jpg` | `products/cappuccino.jpg` |
| `menu-coffee-latte.jpg` | `products/kopi-latte.jpg` |
| `menu-coffee-caramel_macchiato.jpg` | `products/caramel-macchiato.jpg` |
| `menu-coffee-mocha.jpg` | `products/moka.jpg` |
| `menu-coffee-matcha_latte.jpg` | `products/matcha-latte.jpg` |
| `menu-drink-thai_tea.jpg` | `products/thai-tea.jpg` |
| `menu-drink-iced_lemon_tea.jpg` | `products/es-lemon-tea.jpg` |
| `menu-drink-cokelat_klasik.jpg` | `products/cokelat-klasik.jpg` |
| `menu-coffee-red_velvet_latte.jpg` | `products/red-velvet-latte.jpg` |
| `menu-coffee-taro_latte.jpg` | `products/taro-latte.jpg` |
| `menu-food-croissant.jpg` | `products/croissant-mentega.jpg` |
| `menu-food-brownies.jpg` | `products/brownies-cokelat.jpg` |
| `menu-food-cookies.jpg` | `products/cookies-cokelat.jpg` |
| `menu-food-donat.jpg` | `products/donat-klasik.jpg` |
| `menu-food-kentang_goreng.jpg` | `products/kentang-goreng.jpg` |
| `menu-food-pisang_goreng.jpg` | `products/pisang-goreng-keju.jpg` |
| `menu-food-roti_bakar.jpg` | `products/roti-bakar-cokelat-keju.jpg` |

4. Setelah upload, dapatkan URL publik per object:
   - Klik file → **Copy public URL** → `https://<PROJECT_REF>.supabase.co/storage/v1/object/public/product-images/products/<nama>.jpg`
5. Simpan URL itu ke kolom `products.image_url` (bisa query UPDATE per baris, atau biarkan path relatif lalu bangun URL di frontend).

## Update `image_url` (contoh SQL — ganti PROJECT_REF)

```sql
-- Set image_url ke path publik lengkap setelah upload
UPDATE products
SET image_url = 'https://YOUR_PROJECT_REF.supabase.co/storage/v1/object/public/product-images/'
                || image_url
WHERE image_url LIKE 'products/%';
```

Jalankan hanya sekali. Cek dulu:

```sql
SELECT id, name, image_url FROM products ORDER BY id;
```

## Catatan

- Jangan commit `.env` berisi key.
- Frontend tetap fallback ke import lokal `src/assets/` bila `image_url` kosong / Supabase tidak terpasang.
- Hasil upload belum diverifikasi di sesi ini (tidak ada akses dashboard).
