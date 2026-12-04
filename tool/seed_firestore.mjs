#!/usr/bin/env node
// Sube el contenido de RÍOVA (firebase/seed.json) a Cloud Firestore.
// Equivalente a tool/seed_firestore.py, para equipos sin Python ni gcloud:
// solo necesita Node 18+ (sin paquetes npm).
//
// Uso (desde la raíz del proyecto):
//
//   flutter test tool/export_content_test.dart        # genera firebase/seed.json
//   node tool/seed_firestore.mjs --key clave.json      # lo sube a Firestore
//   node tool/seed_firestore.mjs --key clave.json --prune
//                                                      # y borra documentos que
//                                                      # ya no están en el seed
//
// `clave.json` es una clave de cuenta de servicio del proyecto (Consola de
// Firebase → Configuración del proyecto → Cuentas de servicio → Generar nueva
// clave privada). NO la subas al repositorio. También se acepta un token ya
// emitido en la variable FIRESTORE_TOKEN.
//
// Sobrescribe los documentos con el mismo id (las ediciones hechas en la
// consola sobre esos documentos se pierden). En `sensors` solo reemplaza la
// línea base: la lectura `live` de un sensor real se conserva. No toca
// `users`, `sectorStats` ni `gameStats`.

import { createSign } from 'node:crypto';
import { readFileSync } from 'node:fs';

const PRUNABLE = [
  'sectors', 'quizBank', 'games', 'medals', 'missions', 'hats', 'banners',
  'levels', 'config', 'meta', 'stories', 'gameDecks', 'sensors',
];
const MERGE = new Set(['sensors']);

const args = process.argv.slice(2);
const arg = (name) => {
  const i = args.indexOf(name);
  return i >= 0 ? args[i + 1] : undefined;
};

function toValue(v) {
  if (v === null || v === undefined) return { nullValue: null };
  if (typeof v === 'boolean') return { booleanValue: v };
  if (typeof v === 'number') {
    return Number.isInteger(v) ? { integerValue: String(v) } : { doubleValue: v };
  }
  if (typeof v === 'string') return { stringValue: v };
  if (Array.isArray(v)) return { arrayValue: { values: v.map(toValue) } };
  if (typeof v === 'object') {
    return {
      mapValue: {
        fields: Object.fromEntries(Object.entries(v).map(([k, x]) => [k, toValue(x)])),
      },
    };
  }
  throw new TypeError(`Tipo no soportado: ${typeof v}`);
}

/// Token OAuth a partir de una clave de cuenta de servicio (JWT firmado).
async function tokenFromKey(path) {
  const key = JSON.parse(readFileSync(path, 'utf8'));
  const b64 = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');
  const now = Math.floor(Date.now() / 1000);
  const unsigned = `${b64({ alg: 'RS256', typ: 'JWT' })}.${b64({
    iss: key.client_email,
    scope: 'https://www.googleapis.com/auth/datastore',
    aud: key.token_uri,
    iat: now,
    exp: now + 3600,
  })}`;
  const signature = createSign('RSA-SHA256').update(unsigned).sign(key.private_key, 'base64url');
  const res = await fetch(key.token_uri, {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: `${unsigned}.${signature}`,
    }),
  });
  const json = await res.json();
  if (!res.ok) throw new Error(`No se obtuvo el token: ${JSON.stringify(json)}`);
  return json.access_token;
}

async function main() {
  const services = JSON.parse(readFileSync('android/app/google-services.json', 'utf8'));
  const project = services.project_info.project_id;
  const seed = JSON.parse(readFileSync('firebase/seed.json', 'utf8'));
  const base = `projects/${project}/databases/(default)/documents`;

  const keyPath = arg('--key');
  const token = keyPath ? await tokenFromKey(keyPath) : process.env.FIRESTORE_TOKEN;
  if (!token) {
    console.error('Falta --key <clave.json> o la variable FIRESTORE_TOKEN.');
    process.exit(1);
  }
  const headers = { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` };

  const writes = [];
  for (const [collection, docs] of Object.entries(seed)) {
    for (const [id, data] of Object.entries(docs)) {
      const write = {
        update: {
          name: `${base}/${collection}/${id}`,
          fields: Object.fromEntries(Object.entries(data).map(([k, v]) => [k, toValue(v)])),
        },
        updateTransforms: [{ fieldPath: 'updatedAt', setToServerValue: 'REQUEST_TIME' }],
      };
      if (MERGE.has(collection)) write.updateMask = { fieldPaths: Object.keys(data) };
      writes.push(write);
    }
  }

  if (args.includes('--prune')) {
    for (const col of PRUNABLE) {
      const res = await fetch(
        `https://firestore.googleapis.com/v1/${base}/${col}?pageSize=300&mask.fieldPaths=__name__`,
        { headers },
      );
      const { documents = [] } = await res.json();
      for (const d of documents) {
        const id = d.name.split('/').pop();
        if (!(seed[col] && id in seed[col])) {
          console.log(`Se borrará ${col}/${id}`);
          writes.push({ delete: d.name });
        }
      }
    }
  }

  const url = `https://firestore.googleapis.com/v1/${base}:commit`;
  for (let i = 0; i < writes.length; i += 400) {
    const chunk = writes.slice(i, i + 400);
    const res = await fetch(url, { method: 'POST', headers, body: JSON.stringify({ writes: chunk }) });
    if (!res.ok) {
      console.error('Error', res.status, (await res.text()).slice(0, 500));
      process.exit(1);
    }
    console.log(`Subidos ${i + chunk.length}/${writes.length} documentos`);
  }
  console.log(
    'Listo:',
    Object.entries(seed).map(([k, v]) => `${k} (${Object.keys(v).length})`).join(', '),
  );
}

main().catch((e) => {
  console.error(e.message ?? e);
  process.exit(1);
});
