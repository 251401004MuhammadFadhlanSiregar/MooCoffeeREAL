# Storage & RLS Policies — Kopi Ruang Kita

Owner: Yafi Khairohid (251401034). Dokumen manual untuk DB lead + admin.

## Scope

| Resource | File | Status |
|---|---|---|
| Tabel `contact_messages` | `supabase/schema.sql` | DB lead — **jangan ditimpa** |
| Tabel `categories`, `products` | `supabase/catalog.sql` | Products/Categories (Yafi) |
| Bucket `product-images` | Dashboard Storage | Manual |

## RLS — tabel catalog (sudah ada di `catalog.sql`)

```sql
-- Public read
create policy "Public read categories"
  on public.categories for select
  to anon, authenticated using (true);

create policy "Public read products"
  on public.products for select
  to anon, authenticated using (true);

-- Authenticated write (admin setelah login)
create policy "Authenticated write categories"
  on public.categories for all
  to authenticated using (true) with check (true);

create policy "Authenticated write products"
  on public.products for all
  to authenticated using (true) with check (true);
```

**Prinsip:**

- `anon` (pengunjung web) → **SELECT only**. Tidak bisa insert/update/delete.
- `authenticated` (admin login Supabase Auth) → full CRUD pada catalog.
- `service_role` / SQL Editor → bypass RLS (untuk seed & migration).

## Storage — bucket `product-images`

### Buat bucket (Dashboard)

1. Storage → New bucket → Name: `product-images`
2. **Public bucket: ON** (gambar menu dibuka tanpa login)
3. File size limit: mis. 5 MB
4. Allowed MIME: `image/jpeg`, `image/png`, `image/webp`

### Policies Storage (SQL Editor — opsi, bila pakai policy bucket)

```sql
-- Publik boleh baca object
create policy "Public read product images"
  on storage.objects for select
  to public
  using (bucket_id = 'product-images');

-- Hanya authenticated yang boleh upload/update/delete
create policy "Authenticated upload product images"
  on storage.objects for insert
  to authenticated
  with check (bucket_id = 'product-images');

create policy "Authenticated update product images"
  on storage.objects for update
  to authenticated
  using (bucket_id = 'product-images');

create policy "Authenticated delete product images"
  on storage.objects for delete
  to authenticated
  using (bucket_id = 'product-images');
```

Catatan: kebijakan storage default Supabase bisa berbeda per versi. Jika policy sudah ada, cukup pastikan `bucket_id = 'product-images'` dan TO role sesuai.

### Larangan

- Jangan pakai **service_role key** di frontend (`src/`).
- Jangan commit `.env` / `.env.local` (sudah di `.gitignore`).
- Anon key di `VITE_SUPABASE_ANON_KEY` aman **hanya jika** RLS benar (SELECT publik + write authenticated).

## Checklist sebelum go-live

- [ ] `catalog.sql` dijalankan → 12 kategori + 20 produk
- [ ] RLS categories/products: read=anon, write=authenticated
- [ ] Bucket `product-images` public + 20 file ter-upload
- [ ] `products.image_url` menunjuk URL valid
- [ ] Tanpa `.env` di git; Vercel set env var sendiri
- [ ] Menu frontend menampilkan 20 produk dari DB (atau fallback lokal)
