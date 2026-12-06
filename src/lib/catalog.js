import { supabase } from "./supabase";

/** @typedef {'coffee'|'non-coffee'|'snack'} MenuGroup */

export const MENU_GROUPS = /** @type {const} */ ([
  "coffee",
  "non-coffee",
  "snack",
]);

export const MENU_GROUP_LABEL = {
  coffee: "Coffee",
  "non-coffee": "Non-Coffee",
  snack: "Snack",
};

export const FILTER_OPTIONS = ["All", "Coffee", "Non-Coffee", "Snack"];

const PRODUCT_COLUMNS = `
  id,
  category_id,
  name,
  slug,
  description,
  price,
  stock,
  image_url,
  is_available,
  created_at,
  updated_at,
  categories (
    id,
    name,
    slug,
    menu_group,
    description,
    icon,
    sort_order
  )
`;

function requireClient() {
  if (!supabase) {
    throw new Error(
      "Supabase client not configured. Set VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY.",
    );
  }
  return supabase;
}

function mapProductRow(row) {
  if (!row) return null;
  const category = Array.isArray(row.categories)
    ? row.categories[0]
    : row.categories;
  return {
    id: row.id,
    categoryId: row.category_id,
    name: row.name,
    slug: row.slug,
    description: row.description ?? "",
    price: Number(row.price),
    stock: row.stock,
    imageUrl: row.image_url,
    isAvailable: Boolean(row.is_available),
    category: category
      ? {
          id: category.id,
          name: category.name,
          slug: category.slug,
          menuGroup: category.menu_group,
          description: category.description,
          icon: category.icon,
          sortOrder: category.sort_order,
        }
      : null,
    /** UI filter label: Coffee | Non-Coffee | Snack */
    menuLabel: category ? MENU_GROUP_LABEL[category.menu_group] ?? null : null,
  };
}

function mapCategoryRow(row) {
  if (!row) return null;
  return {
    id: row.id,
    name: row.name,
    slug: row.slug,
    menuGroup: row.menu_group,
    description: row.description,
    icon: row.icon,
    sortOrder: row.sort_order,
  };
}

/** Format number → "Rp18.000" (id-ID). */
export function formatPrice(amount) {
  const n = Number(amount);
  if (!Number.isFinite(n)) return "";
  return `Rp${n.toLocaleString("id-ID")}`;
}

/**
 * Filter helper for UI ("All" | "Coffee" | "Non-Coffee" | "Snack").
 * @param {Array<{menuLabel?: string|null}>} items
 * @param {string} filter
 */
export function filterByMenuLabel(items, filter) {
  if (!filter || filter === "All") return items;
  return items.filter((item) => item.menuLabel === filter);
}

// ---------- Categories CRUD ----------

export async function listCategories({ menuGroup } = {}) {
  const db = requireClient();
  let query = db
    .from("categories")
    .select("id, name, slug, menu_group, description, icon, sort_order")
    .order("sort_order", { ascending: true })
    .order("name", { ascending: true });

  if (menuGroup) {
    query = query.eq("menu_group", menuGroup);
  }

  const { data, error } = await query;
  if (error) throw error;
  return (data ?? []).map(mapCategoryRow);
}

export async function getCategory(id) {
  const db = requireClient();
  const { data, error } = await db
    .from("categories")
    .select("id, name, slug, menu_group, description, icon, sort_order")
    .eq("id", id)
    .maybeSingle();
  if (error) throw error;
  return mapCategoryRow(data);
}

/** @param {{name: string, slug: string, menuGroup: MenuGroup, description?: string, icon?: string, sortOrder?: number}} payload */
export async function createCategory(payload) {
  const db = requireClient();
  const { data, error } = await db
    .from("categories")
    .insert({
      name: payload.name,
      slug: payload.slug,
      menu_group: payload.menuGroup,
      description: payload.description ?? null,
      icon: payload.icon ?? null,
      sort_order: payload.sortOrder ?? 0,
    })
    .select("id, name, slug, menu_group, description, icon, sort_order")
    .single();
  if (error) throw error;
  return mapCategoryRow(data);
}

export async function updateCategory(id, patch) {
  const db = requireClient();
  const row = {};
  if (patch.name !== undefined) row.name = patch.name;
  if (patch.slug !== undefined) row.slug = patch.slug;
  if (patch.menuGroup !== undefined) row.menu_group = patch.menuGroup;
  if (patch.description !== undefined) row.description = patch.description;
  if (patch.icon !== undefined) row.icon = patch.icon;
  if (patch.sortOrder !== undefined) row.sort_order = patch.sortOrder;

  const { data, error } = await db
    .from("categories")
    .update(row)
    .eq("id", id)
    .select("id, name, slug, menu_group, description, icon, sort_order")
    .single();
  if (error) throw error;
  return mapCategoryRow(data);
}

export async function removeCategory(id) {
  const db = requireClient();
  const { error } = await db.from("categories").delete().eq("id", id);
  if (error) throw error;
  return true;
}

// ---------- Products CRUD ----------

/**
 * List products with optional filters.
 * @param {{menuGroup?: MenuGroup, menuLabel?: string, availableOnly?: boolean, search?: string}} [opts]
 */
export async function listProducts(opts = {}) {
  const db = requireClient();
  let query = db
    .from("products")
    .select(PRODUCT_COLUMNS)
    .order("name", { ascending: true });

  if (opts.availableOnly) {
    query = query.eq("is_available", true);
  }
  if (opts.search) {
    query = query.ilike("name", `%${opts.search}%`);
  }

  const { data, error } = await query;
  if (error) throw error;

  let rows = (data ?? []).map(mapProductRow);

  if (opts.menuGroup) {
    rows = rows.filter((p) => p.category?.menuGroup === opts.menuGroup);
  }
  if (opts.menuLabel) {
    rows = rows.filter((p) => p.menuLabel === opts.menuLabel);
  }
  return rows;
}

export async function getProduct(id) {
  const db = requireClient();
  const { data, error } = await db
    .from("products")
    .select(PRODUCT_COLUMNS)
    .eq("id", id)
    .maybeSingle();
  if (error) throw error;
  return mapProductRow(data);
}

/**
 * @param {{
 *   categoryId: number,
 *   name: string,
 *   slug: string,
 *   description?: string,
 *   price: number,
 *   stock?: number,
 *   imageUrl?: string|null,
 *   isAvailable?: boolean
 * }} payload
 */
export async function createProduct(payload) {
  const db = requireClient();
  const { data, error } = await db
    .from("products")
    .insert({
      category_id: payload.categoryId,
      name: payload.name,
      slug: payload.slug,
      description: payload.description ?? null,
      price: payload.price,
      stock: payload.stock ?? 0,
      image_url: payload.imageUrl ?? null,
      is_available: payload.isAvailable ?? true,
    })
    .select(PRODUCT_COLUMNS)
    .single();
  if (error) throw error;
  return mapProductRow(data);
}

export async function updateProduct(id, patch) {
  const db = requireClient();
  const row = {};
  if (patch.categoryId !== undefined) row.category_id = patch.categoryId;
  if (patch.name !== undefined) row.name = patch.name;
  if (patch.slug !== undefined) row.slug = patch.slug;
  if (patch.description !== undefined) row.description = patch.description;
  if (patch.price !== undefined) row.price = patch.price;
  if (patch.stock !== undefined) row.stock = patch.stock;
  if (patch.imageUrl !== undefined) row.image_url = patch.imageUrl;
  if (patch.isAvailable !== undefined) row.is_available = patch.isAvailable;

  const { data, error } = await db
    .from("products")
    .update(row)
    .eq("id", id)
    .select(PRODUCT_COLUMNS)
    .single();
  if (error) throw error;
  return mapProductRow(data);
}

export async function removeProduct(id) {
  const db = requireClient();
  const { error } = await db.from("products").delete().eq("id", id);
  if (error) throw error;
  return true;
}

/** True when env provides a working client factory (not a live network check). */
export function isCatalogConfigured() {
  return Boolean(supabase);
}
