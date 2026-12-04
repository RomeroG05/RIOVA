// Simulador de la red de sensores de RÍOVA (semáforo fluvial).
//
// Reemplaza a los sensores reales mientras la universidad entrega su API.
// Corre en Cloud Run (ver README → "Sensores").
// Cada sector parte de su línea base (baselines.json) y cada TICK_MS sus
// valores dan un paseo aleatorio acotado alrededor de ella: la misma lógica
// que antes corría dentro de la app.
//
//   GET /readings  → { "simulated": true, "readings": { "<sectorId>": {
//                        "quality": 0-100, "level": m, "temperature": °C,
//                        "ph": n, "at": ISO-8601 } } }
//   GET /health    → { "ok": true }
//
// Sin dependencias npm: solo Node 18+.

import { createServer } from 'node:http';
import { readFileSync } from 'node:fs';

const PORT = Number(process.env.PORT ?? 8080);
const HOST = process.env.HOST ?? '0.0.0.0';
const TICK_MS = Number(process.env.TICK_MS ?? 4000);

const baselines = JSON.parse(
  readFileSync(new URL('./baselines.json', import.meta.url), 'utf8'),
);

const clamp = (v, lo, hi) => Math.min(hi, Math.max(lo, v));
const round = (v, d) => Number(v.toFixed(d));

/// Paso aleatorio con un tirón suave hacia la línea base para que no se desvíe.
function walk(value, base, step, spread) {
  const next = value + (Math.random() * 2 - 1) * step;
  const pulled = next + (base - next) * 0.15;
  return clamp(pulled, base - spread, base + spread);
}

const state = Object.fromEntries(
  Object.entries(baselines).map(([id, b]) => [id, { ...b }]),
);
let at = new Date();

function tick() {
  for (const [id, b] of Object.entries(baselines)) {
    const r = state[id];
    r.quality = clamp(walk(r.quality, b.quality, 1.6, 5), 0, 100);
    r.level = walk(r.level, b.level, 0.03, 0.12);
    r.temperature = walk(r.temperature, b.temperature, 0.15, 0.8);
    r.ph = walk(r.ph, b.ph, 0.04, 0.2);
  }
  at = new Date();
}
setInterval(tick, TICK_MS).unref();

function snapshot() {
  const readings = {};
  for (const [id, r] of Object.entries(state)) {
    readings[id] = {
      quality: round(r.quality, 2),
      level: round(r.level, 3),
      temperature: round(r.temperature, 2),
      ph: round(r.ph, 2),
      at: at.toISOString(),
    };
  }
  return { simulated: true, readings };
}

function send(res, status, body) {
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store',
    // Permite probar desde `flutter run -d chrome`.
    'Access-Control-Allow-Origin': '*',
  });
  res.end(JSON.stringify(body));
}

const server = createServer((req, res) => {
  const path = new URL(req.url ?? '/', 'http://x').pathname;
  if (req.method !== 'GET') return send(res, 405, { error: 'method not allowed' });
  if (path === '/readings') return send(res, 200, snapshot());
  if (path === '/health') return send(res, 200, { ok: true });
  if (path === '/') {
    return send(res, 200, {
      service: 'RÍOVA sensor-sim',
      endpoints: ['/readings', '/health'],
    });
  }
  send(res, 404, { error: 'not found' });
});

server.listen(PORT, HOST, () => {
  console.log(
    `Simulador de sensores en http://${HOST}:${PORT} ` +
      `(${Object.keys(baselines).length} sectores, cada ${TICK_MS} ms)`,
  );
});

for (const sig of ['SIGINT', 'SIGTERM']) {
  process.on(sig, () => server.close(() => process.exit(0)));
}
