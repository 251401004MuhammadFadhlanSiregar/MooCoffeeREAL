import { useEffect, useState } from "react";
import App from "./App";
import Admin from "./components/Admin";

// Menampilkan halaman admin jika alamatnya berakhiran #admin,
// selain itu menampilkan situs seperti biasa.
export default function AppRouter() {
  const [isAdmin, setIsAdmin] = useState(window.location.hash === "#admin");

  useEffect(() => {
    const onHashChange = () => setIsAdmin(window.location.hash === "#admin");
    window.addEventListener("hashchange", onHashChange);
    return () => window.removeEventListener("hashchange", onHashChange);
  }, []);

  return isAdmin ? <Admin /> : <App />;
}
