import { useEffect, useState } from "react";
import { supabase } from "../lib/supabase";

import kopiSusu from "../assets/menu-coffee-susu_gula_aren.jpg";
import cappuccino from "../assets/menu-coffee-cappuccino.jpg";
import croissant from "../assets/menu-food-croissant.jpg";

const promoImages = {
  1: kopiSusu,
  2: cappuccino,
  3: croissant,
  4: cappuccino,
  5: kopiSusu,
  6: cappuccino,
  7: croissant,
  8: cappuccino,
  9: cappuccino,
  10: croissant,
};

const getPromoImage = (id) => promoImages[id] ?? croissant;

function Promo() {
  const [showPromo, setShowPromo] = useState(null);
  const [promos, setPromos] = useState([]);
  const [loading, setLoading] = useState(true);
  const [errorMessage, setErrorMessage] = useState("");

  useEffect(() => {
    const fetchPromos = async () => {
      try {
        const { data, error } = await supabase
          .from("promos")
          .select("*")
          .eq("is_active", true)
          .order("id", { ascending: true });

        if (error) {
          throw error;
        }

        setPromos(data ?? []);
      } catch (error) {
        console.error("Gagal mengambil promo:", error);
        setErrorMessage("Promo belum berhasil dimuat. Silakan coba lagi.");
      } finally {
        setLoading(false);
      }
    };

    fetchPromos();
  }, []);

  const getDiscount = (promo) => {
    if (promo.discount_type === "bogo") {
      return "Buy 1 Get 1";
    }

    if (promo.discount_type === "percent") {
      return `Diskon ${promo.discount_value}%`;
    }

    return `Hemat Rp${Number(promo.discount_value).toLocaleString("id-ID")}`;
  };

  const getSubtitle = (promo) => {
    if (promo.discount_type === "bogo") {
      return "PROMO SPESIAL";
    }

    if (promo.discount_type === "percent") {
      return "DISKON MENARIK";
    }

    return "PAKET HEMAT";
  };

  return (
    <section id="promo" className="bg-[#f8f3ed] px-8 py-20">
      <div className="mb-12 text-center" data-reveal>
        <h2 className="text-4xl font-bold text-[#4b2e1f]">
          Promo Hari Ini
        </h2>

        <p className="mt-3 text-gray-600">
          Penawaran spesial dari Kopi Ruang Kita
        </p>
      </div>

      {loading ? (
        <p className="text-center text-gray-600">
          Memuat promo...
        </p>
      ) : errorMessage ? (
        <p className="text-center text-red-600">
          {errorMessage}
        </p>
      ) : promos.length === 0 ? (
        <p className="text-center text-gray-600">
          Belum ada promo tersedia.
        </p>
      ) : (
        <div className="mx-auto grid max-w-6xl grid-cols-1 gap-8 md:grid-cols-3">
          {promos.map((promo, index) => (
            <div
              key={promo.id}
              data-reveal
              style={{ transitionDelay: `${(index % 3) * 100}ms` }}
              className="flex flex-col overflow-hidden rounded-3xl bg-white shadow-md transition duration-300 hover:-translate-y-2 hover:shadow-xl"
            >
              <div className="relative overflow-hidden">
                <img
                  src={getPromoImage(promo.id)}
                  alt={promo.title}
                  className="h-56 w-full object-cover transition-transform duration-500 hover:scale-110"
                />

                <span className="absolute top-4 left-4 rounded-full bg-[#d6a85f] px-4 py-2 text-sm font-bold text-white">
                  {getDiscount(promo)}
                </span>
              </div>

              <div className="flex flex-1 flex-col p-6">
                <p className="text-sm font-semibold text-[#b88646]">
                  {getSubtitle(promo)}
                </p>

                <h3 className="mt-3 text-2xl font-bold text-[#4b2e1f]">
                  {promo.title}
                </h3>

                <p className="mt-3 flex-1 text-sm text-gray-600">
                  {promo.description}
                </p>

                <button
                  onClick={() => setShowPromo(promo)}
                  className="mt-6 cursor-pointer rounded-full bg-[#8b5e3c] px-6 py-3 font-semibold text-white transition hover:bg-[#6f4e37]"
                >
                  Lihat Promo
                </button>
              </div>
            </div>
          ))}
        </div>
      )}

      {showPromo && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 px-5">
          <div className="relative w-full max-w-xl rounded-3xl bg-[#f8f3ed] p-8">
            <button
              onClick={() => setShowPromo(null)}
              className="absolute top-5 right-6 cursor-pointer text-3xl text-[#6f4e37]"
            >
              ×
            </button>

            <p className="font-semibold text-[#b88646]">
              {getSubtitle(showPromo)} · {getDiscount(showPromo)}
            </p>

            <img
              src={getPromoImage(showPromo.id)}
              alt={showPromo.title}
              className="mt-4 h-56 w-full rounded-2xl object-cover"
            />

            <h2 className="mt-6 text-3xl font-bold text-[#4b2e1f]">
              {showPromo.title}
            </h2>

            <p className="mt-4 text-gray-600">
              {showPromo.description}
            </p>

            <ul className="mt-5 list-disc space-y-2 pl-5 text-gray-600">
              <li>{showPromo.terms}</li>
            </ul>

            <a
              href="#kontak"
              className="mt-8 inline-block cursor-pointer rounded-full bg-[#c88b38] px-8 py-3 font-semibold text-[#4b2e1f] transition hover:bg-[#b77a2d]"
            >
              Tanya Promo
            </a>
          </div>
        </div>
      )}
    </section>
  );
}

export default Promo;