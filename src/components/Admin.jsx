import { useEffect, useState } from "react";
import { supabase } from "../lib/supabase";

const rupiah = (angka) => "Rp" + Number(angka ?? 0).toLocaleString("id-ID");

const tanggal = (iso) =>
  new Date(iso).toLocaleString("id-ID", {
    dateStyle: "medium",
    timeStyle: "short",
  });

const STATUS_STYLE = {
  pending: "bg-yellow-100 text-yellow-800",
  paid: "bg-blue-100 text-blue-800",
  completed: "bg-green-100 text-green-800",
  cancelled: "bg-red-100 text-red-800",
};

function Shell({ children }) {
  return (
    <div className="min-h-screen bg-[#f8f3ed] px-4 py-10 text-[#4b2e1f] sm:px-8">
      {children}
    </div>
  );
}

function LoginForm() {
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [errorMsg, setErrorMsg] = useState("");
  const [loading, setLoading] = useState(false);

  const handleSubmit = async (e) => {
    e.preventDefault();
    setErrorMsg("");
    setLoading(true);

    const { error } = await supabase.auth.signInWithPassword({
      email: email.trim(),
      password,
    });

    setLoading(false);
    if (error) setErrorMsg("Email atau password salah.");
  };

  return (
    <Shell>
      <div className="mx-auto mt-10 max-w-md rounded-2xl bg-white p-8 shadow-md">
        <h1 className="text-2xl font-bold">Login Admin</h1>
        <p className="mt-1 text-sm text-gray-600">Kopi Ruang Kita</p>

        {errorMsg && (
          <div className="mt-5 rounded-lg border border-red-200 bg-red-50 p-3 text-sm text-red-700">
            {errorMsg}
          </div>
        )}

        <form onSubmit={handleSubmit} className="mt-6 space-y-4">
          <div>
            <label htmlFor="admin-email" className="mb-1 block text-sm font-semibold">
              Email
            </label>
            <input
              id="admin-email"
              type="email"
              required
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              className="w-full rounded-lg border border-[#D9CEBF] px-4 py-2.5 text-sm focus:ring-2 focus:ring-[#8E6F53] focus:outline-none"
            />
          </div>

          <div>
            <label htmlFor="admin-password" className="mb-1 block text-sm font-semibold">
              Password
            </label>
            <input
              id="admin-password"
              type="password"
              required
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              className="w-full rounded-lg border border-[#D9CEBF] px-4 py-2.5 text-sm focus:ring-2 focus:ring-[#8E6F53] focus:outline-none"
            />
          </div>

          <button
            type="submit"
            disabled={loading}
            className="w-full cursor-pointer rounded-lg bg-[#513722] px-6 py-3 text-sm font-medium text-white transition hover:bg-[#3D2817] disabled:cursor-not-allowed disabled:opacity-60"
          >
            {loading ? "Masuk..." : "Masuk"}
          </button>
        </form>

        <a href="#" className="mt-6 inline-block text-sm text-[#8b5e3c] underline">
          ← Kembali ke situs
        </a>
      </div>
    </Shell>
  );
}

function Dashboard({ session }) {
  const [tab, setTab] = useState("pesan");
  const [messages, setMessages] = useState([]);
  const [orders, setOrders] = useState([]);
  const [loading, setLoading] = useState(true);
  const [errorMsg, setErrorMsg] = useState("");
  const [refreshKey, setRefreshKey] = useState(0);

  useEffect(() => {
    let ignore = false;

    (async () => {
      const [msg, ord] = await Promise.all([
        supabase
          .from("contact_messages")
          .select("id, name, email, message, created_at")
          .order("created_at", { ascending: false }),
        supabase
          .from("v_order_summary")
          .select("*")
          .order("order_id", { ascending: false }),
      ]);

      if (ignore) return;

      const err = msg.error || ord.error;
      setErrorMsg(err ? `Data gagal dimuat: ${err.message}` : "");
      setMessages(msg.data ?? []);
      setOrders(ord.data ?? []);
      setLoading(false);
    })();

    return () => {
      ignore = true;
    };
  }, [refreshKey]);

  const refresh = () => {
    setLoading(true);
    setRefreshKey((k) => k + 1);
  };

  const tabClass = (name) =>
    `cursor-pointer rounded-full px-5 py-2 text-sm font-semibold transition ${
      tab === name
        ? "bg-[#8b5e3c] text-white"
        : "border border-[#8b5e3c] bg-white text-[#8b5e3c] hover:bg-[#f1e6da]"
    }`;

  return (
    <Shell>
      <div className="mx-auto max-w-5xl">
        <div className="flex flex-wrap items-center justify-between gap-3">
          <div>
            <h1 className="text-2xl font-bold sm:text-3xl">Panel Admin</h1>
            <p className="text-sm text-gray-600">Masuk sebagai {session.user.email}</p>
          </div>

          <div className="flex gap-2">
            <button
              onClick={refresh}
              className="cursor-pointer rounded-lg border border-[#8b5e3c] bg-white px-4 py-2 text-sm text-[#8b5e3c] hover:bg-[#f1e6da]"
            >
              Muat ulang
            </button>
            <button
              onClick={() => supabase.auth.signOut()}
              className="cursor-pointer rounded-lg bg-[#513722] px-4 py-2 text-sm text-white hover:bg-[#3D2817]"
            >
              Keluar
            </button>
          </div>
        </div>

        <div className="mt-8 flex gap-3">
          <button onClick={() => setTab("pesan")} className={tabClass("pesan")}>
            Pesan ({messages.length})
          </button>
          <button onClick={() => setTab("pesanan")} className={tabClass("pesanan")}>
            Pesanan ({orders.length})
          </button>
        </div>

        {errorMsg && (
          <div className="mt-6 rounded-lg border border-red-200 bg-red-50 p-3 text-sm text-red-700">
            {errorMsg}
          </div>
        )}

        {loading && <p className="mt-8 text-gray-600">Memuat data...</p>}

        {!loading && tab === "pesan" && (
          <div className="mt-6 space-y-4">
            {messages.length === 0 && !errorMsg && (
              <p className="text-gray-600">Belum ada pesan.</p>
            )}
            {messages.map((m) => (
              <div key={m.id} className="rounded-2xl bg-white p-5 shadow-sm">
                <div className="flex flex-wrap items-baseline justify-between gap-2">
                  <p className="font-bold">{m.name}</p>
                  <p className="text-xs text-gray-500">{tanggal(m.created_at)}</p>
                </div>
                <p className="text-sm text-[#8b5e3c]">{m.email}</p>
                <p className="mt-3 text-sm whitespace-pre-wrap text-gray-700">{m.message}</p>
              </div>
            ))}
          </div>
        )}

        {!loading && tab === "pesanan" && (
          <div className="mt-6 overflow-x-auto rounded-2xl bg-white shadow-sm">
            <table className="w-full min-w-170 text-left text-sm">
              <thead className="bg-[#f1e6da] text-[#4b2e1f]">
                <tr>
                  <th className="px-4 py-3">No</th>
                  <th className="px-4 py-3">Pelanggan</th>
                  <th className="px-4 py-3">Tanggal</th>
                  <th className="px-4 py-3">Item</th>
                  <th className="px-4 py-3">Total</th>
                  <th className="px-4 py-3">Status</th>
                </tr>
              </thead>
              <tbody>
                {orders.length === 0 && !errorMsg && (
                  <tr>
                    <td colSpan="6" className="px-4 py-6 text-center text-gray-600">
                      Belum ada pesanan.
                    </td>
                  </tr>
                )}
                {orders.map((o) => (
                  <tr key={o.order_id} className="border-t border-[#eee3d6]">
                    <td className="px-4 py-3 font-semibold">#{o.order_id}</td>
                    <td className="px-4 py-3">
                      <p className="font-medium">{o.customer_name}</p>
                      <p className="text-xs text-gray-500">{o.customer_email}</p>
                    </td>
                    <td className="px-4 py-3">{tanggal(o.order_date)}</td>
                    <td className="px-4 py-3">
                      {o.total_qty} porsi ({o.item_count} jenis)
                    </td>
                    <td className="px-4 py-3 font-semibold">{rupiah(o.total_amount)}</td>
                    <td className="px-4 py-3">
                      <span
                        className={`rounded-full px-3 py-1 text-xs font-semibold ${
                          STATUS_STYLE[o.status] ?? "bg-gray-100 text-gray-700"
                        }`}
                      >
                        {o.status}
                      </span>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}

        <a href="#" className="mt-8 inline-block text-sm text-[#8b5e3c] underline">
          ← Kembali ke situs
        </a>
      </div>
    </Shell>
  );
}

export default function Admin() {
  // undefined = sedang memeriksa sesi, null = belum login
  const [session, setSession] = useState(undefined);

  useEffect(() => {
    supabase.auth.getSession().then(({ data }) => setSession(data.session));

    const { data } = supabase.auth.onAuthStateChange((_event, newSession) => {
      setSession(newSession);
    });

    return () => data.subscription.unsubscribe();
  }, []);

  if (session === undefined) {
    return (
      <Shell>
        <p className="mt-10 text-center text-gray-600">Memuat...</p>
      </Shell>
    );
  }

  return session ? <Dashboard session={session} /> : <LoginForm />;
}
