const raiz = document.documentElement, barra = document.getElementById("v"), vida = barra.closest(".vida");
const fotos = [...document.querySelectorAll(".escena img")];
function pinta() {
  const n = +barra.value, i = n > 85 ? 0 : n > 60 ? 1 : n > 35 ? 2 : n > 12 ? 3 : 4;
  fotos.forEach((f, k) => f.classList.toggle("ve", k === i));
  barra.style.setProperty("--v", n + "%");
  vida.classList.toggle("baja-vida", n <= 25);
  vida.querySelector("output").textContent = n + " %";
}
barra.addEventListener("input", pinta); pinta();
const escena = document.querySelector(".escena"), botones = [...document.querySelectorAll(".elige button")], pasos = [0, 3, 8, 12, 16];
let pedido = 0;
async function monstruo(b) {
  const id = ++pedido, rutas = pasos.map(k => `img/${b.dataset.m}-${k}.webp`);
  botones.forEach(x => x.setAttribute("aria-pressed", x === b));
  await Promise.allSettled(rutas.map(r => { const i = new Image(); i.src = r; return i.decode(); }));
  if (id !== pedido) return;
  escena.classList.toggle("corta", b.dataset.m === "rathian");
  fotos.forEach((f, k) => { f.src = rutas[k]; });
  fotos[0].alt = b.textContent + " en 3D";
  document.querySelectorAll(".quien").forEach(q => { q.textContent = b.textContent; });
  barra.value = 100; pinta();
}
botones.forEach(b => b.addEventListener("click", () => monstruo(b)));
function idioma(x) {
  raiz.lang = x;
  document.title = x === "es" ? "Mods para Monster Hunter Rise | Skaso" : "Mods for Monster Hunter Rise | Skaso";
  try { localStorage.setItem("idioma", x); } catch {}
}
let guardado; try { guardado = localStorage.getItem("idioma"); } catch {}
idioma(guardado || (navigator.language.startsWith("es") ? "es" : "en"));
document.querySelector(".idioma").addEventListener("click", () => idioma(raiz.lang === "es" ? "en" : "es"));
const lienzo = document.getElementById("pixeles"), c = lienzo.getContext("2d"), quieto = matchMedia("(prefers-reduced-motion: reduce)");
const puntos = Array.from({ length: innerWidth < 821 ? 16 : 46 }, (_, i) => ({ x: Math.random(), y: Math.random(), t: 2 + Math.random() * 5, v: .004 + Math.random() * .012, a: .15 + Math.random() * .4, k: ["#5ce1e5", "#d847ee", "#dfe7ee"][i % 3] }));
function dibuja(ms) {
  c.clearRect(0, 0, lienzo.width, lienzo.height);
  for (const p of puntos) {
    c.globalAlpha = p.a; c.fillStyle = p.k;
    c.fillRect(p.x * lienzo.width, (((p.y - ms / 1000 * p.v) % 1) + 1) % 1 * lienzo.height, p.t, p.t);
  }
}
function mide() { lienzo.width = innerWidth; lienzo.height = innerHeight; dibuja(performance.now()); }
addEventListener("resize", mide); mide();
(function cuadro(ms) { if (!quieto.matches && ms) dibuja(ms); requestAnimationFrame(cuadro); })();
