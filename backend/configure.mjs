import { setTimeout } from 'node:timers/promises';
import { metadata } from './metadata.mjs';

const origin = new URL(process.env.CULTURE_HASURA_URL ?? 'http://127.0.0.1:8788');
const secret = process.env.CULTURE_ADMIN_SECRET;
if (!secret || origin.username || origin.password) throw new Error('Set CULTURE_ADMIN_SECRET and a clean endpoint.');

let ready = false;
for (let attempt = 0; attempt < 45; attempt++) {
  try {
    if ((await fetch(new URL('/healthz', origin), { signal: AbortSignal.timeout(2500) })).ok) {
      ready = true;
      break;
    }
  } catch {
    // The database and Hasura may still be starting.
  }
  await setTimeout(1500);
}
if (!ready) throw new Error('Hasura did not become ready.');

const response = await fetch(new URL('/v1/metadata', origin), {
  method: 'POST',
  headers: { 'Content-Type': 'application/json', 'x-hasura-admin-secret': secret },
  body: JSON.stringify({
    type: 'replace_metadata', version: 2,
    args: { allow_inconsistent_metadata: false, metadata },
  }),
  signal: AbortSignal.timeout(20000),
});
const result = await response.json();
if (!response.ok || result.is_consistent !== true) {
  throw new Error(`Hasura metadata setup failed: ${result.error ?? response.status}`);
}
console.log('Culture Route metadata and permissions are active.');
