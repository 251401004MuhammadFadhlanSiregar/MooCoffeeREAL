import { useEffect, useState } from "react";
import { supabase } from "../lib/supabase";

const images = import.meta.glob("../assets/*.{jpg,jpeg,png,webp}", {
  eager: true,
  import: "default"
});

const getProductImage = (filename) => {
  return images[`../assets/${filename}`] || "";
};

function Menu() {
  const [category, setCategory] = useState("All");
  const [menus, setMenus] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  useEffect(() => {
    const fetchMenus = async () => {
      try {
        setLoading(true);
        setError(null);

        const { data, error } = await supabase
          .from("products")
          .select(
            `
          id,
          name,
          description,
          price,
          image_url,
          is_available,
          categories (
            name,
            type
          )
        `
          )
          .eq("is_available", true)
          .order("id", { ascending: true });

        if (error) throw error;

        const formattedMenus = data.map((product) => ({
          id: product.id,
          name: product.name,
          description: product.description,
          price: product.price,
          image: getProductImage(product.image_url),
          category:
            {
              coffee: "Coffee",
              "non-coffee": "Non-Coffee",
              snack: "Snack"
            }[product.categories?.type] ?? "Other"
        }));

        setMenus(formattedMenus);
      } catch (err) {
        console.error("Supabase error:", err);
        console.error("Error message:", err.message);
        console.error("Error code:", err.code);
        console.error("Error details:", err.details);

        setError(err.message || "Gagal memuat menu.");
      } finally {
        setLoading(false);
      }
    };

    fetchMenus();
  }, []);

  const categories = ["All", "Coffee", "Non-Coffee", "Snack"];

  const filteredMenus =
    category === "All"
      ? menus
      : menus.filter((item) => item.category === category);

  return (
    <section id="menu" className="bg-[#f8f3ed] px-8 py-20">
      <div className="mb-12 text-center" data-reveal>
        <h2 className="text-4xl font-bold text-[#4b2e1f]">Menu Coffee Shop</h2>

        <p className="mt-3 text-gray-600">
          Nikmati pilihan kopi, non-coffee, dan snack terbaik kami.
        </p>
      </div>

      <div className="mb-12 flex flex-wrap justify-center gap-4">
        {categories.map((item) => (
          <button
            key={item}
            onClick={() => setCategory(item)}
            className={`cursor-pointer rounded-full border border-[#6f4e37] px-6 py-2 transition ${
              category === item
                ? "bg-[#6f4e37] text-white"
                : "bg-white text-[#6f4e37] hover:bg-[#6f4e37] hover:text-white"
            }`}
          >
            {item}
          </button>
        ))}
      </div>

      {loading && <p className="text-center text-gray-600">Memuat menu...</p>}

      {error && <p className="text-center text-red-600">{error}</p>}

      {!loading && !error && (
        <div className="menu-grid grid grid-cols-1 gap-8 sm:grid-cols-2 lg:grid-cols-4">
          {filteredMenus.map((item, index) => (
            <div
              key={item.id}
              data-reveal
              style={{
                transitionDelay: `${(index % 4) * 80}ms`
              }}
              className="overflow-hidden rounded-2xl bg-white shadow-md transition hover:-translate-y-2 hover:shadow-xl"
            >
              <div className="overflow-hidden">
                <img
                  src={item.image}
                  alt={item.name}
                  className="h-52 w-full object-cover transition duration-500 hover:scale-110"
                />
              </div>

              <div className="p-5">
                <p className="text-sm text-[#8b5e3c]">{item.category}</p>

                <h3 className="mt-2 text-xl font-bold">{item.name}</h3>

                <p className="mt-2 text-sm text-gray-600">{item.description}</p>

                <p className="mt-4 font-bold text-[#6f4e37]">
                  Rp{Number(item.price).toLocaleString("id-ID")}
                </p>
              </div>
            </div>
          ))}
        </div>
      )}

      {!loading && !error && filteredMenus.length === 0 && (
        <p className="text-center text-gray-600">
          Belum ada menu pada kategori ini.
        </p>
      )}
    </section>
  );
}

export default Menu;
