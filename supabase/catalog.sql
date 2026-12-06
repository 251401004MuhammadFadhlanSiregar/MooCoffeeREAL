-- ============================================================
-- KOPI RUANG KITA - CATALOG (Categories + Products)
-- Owner: Yafi Khairohid (251401034) — Products & Categories
-- Catatan: JANGAN menimpa supabase/schema.sql (milik DB lead).
-- Jalankan file ini TERPISAH setelah schema.sql (contact_messages).
-- Idempotent: aman dijalankan ulang.
-- ============================================================

-- ------------------------------------------------------------
-- 1. KATEGORI
--    menu_group = filter frontend (Coffee / Non-Coffee / Snack)
--    name       = kategori halus (≥10 baris, exam requirement)
-- ------------------------------------------------------------
create table if not exists public.categories (
  id          bigint generated always as identity primary key,
  name        varchar(80) not null,
  slug        varchar(80) not null unique,
  menu_group  text not null
              check (menu_group in ('coffee', 'non-coffee', 'snack')),
  description text,
  icon        varchar(40),
  sort_order  integer not null default 0,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

-- ------------------------------------------------------------
-- 2. PRODUK
-- ------------------------------------------------------------
create table if not exists public.products (
  id           bigint generated always as identity primary key,
  category_id  bigint not null references public.categories (id) on delete restrict,
  name         varchar(120) not null,
  slug         varchar(120) not null unique,
  description  text,
  price        numeric(12,2) not null check (price >= 0),
  stock        integer not null default 0 check (stock >= 0),
  image_url    text,
  is_available boolean not null default true,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

create index if not exists idx_products_category_id
  on public.products (category_id);
create index if not exists idx_products_is_available
  on public.products (is_available);
create index if not exists idx_categories_menu_group
  on public.categories (menu_group);

-- ------------------------------------------------------------
-- 3. RLS
--    Public: SELECT saja (menu tampil tanpa login).
--    INSERT/UPDATE/DELETE: authenticated (admin nanti).
--    Service role / SQL editor tetap bisa penuh.
-- ------------------------------------------------------------
alter table public.categories enable row level security;
alter table public.products enable row level security;

drop policy if exists "Public read categories" on public.categories;
create policy "Public read categories"
  on public.categories for select
  to anon, authenticated
  using (true);

drop policy if exists "Authenticated write categories" on public.categories;
create policy "Authenticated write categories"
  on public.categories for all
  to authenticated
  using (true)
  with check (true);

drop policy if exists "Public read products" on public.products;
create policy "Public read products"
  on public.products for select
  to anon, authenticated
  using (true);

drop policy if exists "Authenticated write products" on public.products;
create policy "Authenticated write products"
  on public.products for all
  to authenticated
  using (true)
  with check (true);

-- ------------------------------------------------------------
-- 4. TRIGGER updated_at
-- ------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_categories_updated_at on public.categories;
create trigger trg_categories_updated_at
  before update on public.categories
  for each row execute function public.set_updated_at();

drop trigger if exists trg_products_updated_at on public.products;
create trigger trg_products_updated_at
  before update on public.products
  for each row execute function public.set_updated_at();

-- ============================================================
-- 5. SEED — 10 kategori + 20 produk (idempotent)
--    menu_group mempertahankan filter UI: Coffee / Non-Coffee / Snack
-- ============================================================

insert into public.categories (name, slug, menu_group, description, icon, sort_order)
values
  ('Kopi Susu',       'kopi-susu',        'coffee',     'Espresso dengan susu dan pemanis',           'coffee',  10),
  ('Espresso',        'espresso',         'coffee',     'Espresso murni dan turunannya',              'bean',    20),
  ('Cappuccino',      'cappuccino',       'coffee',     'Espresso, susu steamed, busa lembut',        'cup',     30),
  ('Latte',           'latte',            'coffee',     'Espresso dengan susu steamed dominan',       'cup',     40),
  ('Mocha',           'mocha',            'coffee',     'Espresso, susu, dan sentuhan cokelat',       'cup',     50),
  ('Matcha',          'matcha',           'non-coffee', 'Minuman matcha berbasis susu',               'leaf',    60),
  ('Teh',             'teh',              'non-coffee', 'Teh dingin dan varian teh susu',             'cup',     70),
  ('Cokelat',         'cokelat',          'non-coffee', 'Minuman cokelat klasik dan varian',          'cup',     80),
  ('Non-Coffee Latte','non-coffee-latte', 'non-coffee', 'Latte rasa: red velvet, taro, dll.',         'cup',     90),
  ('Pastry & Cake',   'pastry-cake',      'snack',      'Croissant, brownies, cookies, donat',        'cookie', 100),
  ('Gorengan',        'gorengan',         'snack',      'Kentang goreng dan pisang goreng',           'cookie', 110),
  ('Roti Bakar',      'roti-bakar',       'snack',      'Roti bakar isi manis',                       'cookie', 120)
on conflict (slug) do update set
  name        = excluded.name,
  menu_group  = excluded.menu_group,
  description = excluded.description,
  icon        = excluded.icon,
  sort_order  = excluded.sort_order;

-- 12 kategori (≥10) — pasangan: coffee 5, non-coffee 4, snack 3

insert into public.products
  (category_id, name, slug, description, price, stock, image_url, is_available)
select
  c.id,
  v.name,
  v.slug,
  v.description,
  v.price,
  v.stock,
  v.image_url,
  true
from (values
  ('kopi-susu',        'Kopi Susu Gula Aren',     'kopi-susu-gula-aren',
   'Espresso pekat, susu segar, dan gula aren khas Nusantara. Menu andalan Kopi Ruang Kita.',
   18000.00, 50, 'products/kopi-susu-gula-aren.jpg'),
  ('espresso',         'Kopi Americano',          'kopi-americano',
   'Double espresso disiram air dingin dan es batu. Pilihan simple untuk penikmat kopi murni.',
   15000.00, 50, 'products/kopi-americano.jpg'),
  ('espresso',         'Espresso',                'espresso',
   'Single shot espresso pekat untuk penikmat kopi tulen.',
   14000.00, 50, 'products/espresso.jpg'),
  ('cappuccino',       'Cappuccino',              'cappuccino',
   'Espresso, susu steamed, dan busa lembut dengan latte art di permukaannya.',
   20000.00, 40, 'products/cappuccino.jpg'),
  ('latte',            'Kopi Latte',              'kopi-latte',
   'Espresso dengan susu steamed yang lembut. Pilihan klasik penikmat kopi susu.',
   20000.00, 40, 'products/kopi-latte.jpg'),
  ('latte',            'Caramel Macchiato',       'caramel-macchiato',
   'Espresso, susu vanila, dan sirup karamel manis yang berlapis.',
   22000.00, 40, 'products/caramel-macchiato.jpg'),
  ('mocha',            'Moka',                    'moka',
   'Perpaduan espresso, susu steamed, dan sirup cokelat yang harum.',
   22000.00, 40, 'products/moka.jpg'),
  ('matcha',           'Matcha Latte',            'matcha-latte',
   'Bubuk matcha pilihan disajikan dengan susu segar. Cocok untuk yang tidak minum kopi.',
   22000.00, 35, 'products/matcha-latte.jpg'),
  ('teh',              'Thai Tea',                'thai-tea',
   'Teh Thailand yang wangi dengan susu dan krim, disajikan dingin ber-es.',
   20000.00, 45, 'products/thai-tea.jpg'),
  ('teh',              'Es Lemon Tea',            'es-lemon-tea',
   'Teh melati dingin dengan perasan lemon segar. Penyegar paling ringan di daftar menu.',
   12000.00, 50, 'products/es-lemon-tea.jpg'),
  ('cokelat',          'Cokelat Klasik',          'cokelat-klasik',
   'Cokelat pekat melarut dengan susu segar dan es batu. Favorit segala usia.',
   18000.00, 45, 'products/cokelat-klasik.jpg'),
  ('non-coffee-latte', 'Red Velvet Latte',        'red-velvet-latte',
   'Latte merah red velvet dengan rasa cokelat vanila yang mewah.',
   22000.00, 35, 'products/red-velvet-latte.jpg'),
  ('non-coffee-latte', 'Taro Latte',              'taro-latte',
   'Latte ubi ungu taro yang wangi, lembut, dan Instagramable.',
   21000.00, 35, 'products/taro-latte.jpg'),
  ('pastry-cake',      'Croissant Mentega',       'croissant-mentega',
   'Croissant berlapis mentega, renyah di luar dan lembut di dalam.',
   15000.00, 30, 'products/croissant-mentega.jpg'),
  ('pastry-cake',      'Brownies Cokelat',        'brownies-cokelat',
   'Brownies fudgy dengan topping saus cokelat, manisnya pas untuk penutup.',
   15000.00, 30, 'products/brownies-cokelat.jpg'),
  ('pastry-cake',      'Cookies Cokelat',         'cookies-cokelat',
   'Cookies choco chip renyah dengan lelehan serpihan cokelat.',
   13000.00, 40, 'products/cookies-cokelat.jpg'),
  ('pastry-cake',      'Donat Klasik',            'donat-klasik',
   'Donat lembut dengan taburan gula warna-warni yang menggemaskan.',
   12000.00, 40, 'products/donat-klasik.jpg'),
  ('gorengan',         'Kentang Goreng',          'kentang-goreng',
   'Kentang goreng crispy disajikan dengan saus tomat dan mayonise.',
   18000.00, 40, 'products/kentang-goreng.jpg'),
  ('gorengan',         'Pisang Goreng Keju',      'pisang-goreng-keju',
   'Pisang goreng kriuk dengan parutan keju dan madu. Favorit nusantara.',
   14000.00, 40, 'products/pisang-goreng-keju.jpg'),
  ('roti-bakar',       'Roti Bakar Cokelat Keju', 'roti-bakar-cokelat-keju',
   'Roti bakar isi cokelat lumer dan keju parut. Teman ngopi paling klasik.',
   16000.00, 35, 'products/roti-bakar-cokelat-keju.jpg')
) as v (cat_slug, name, slug, description, price, stock, image_url)
join public.categories c on c.slug = v.cat_slug
on conflict (slug) do update set
  category_id  = excluded.category_id,
  name         = excluded.name,
  description  = excluded.description,
  price        = excluded.price,
  stock        = excluded.stock,
  image_url    = excluded.image_url,
  is_available = true;
