import { createHmac } from 'node:crypto';
import { pathToFileURL } from 'node:url';

const encode = (value) => Buffer.from(JSON.stringify(value)).toString('base64url');

export function editorToken(organizer, key = process.env.CULTURE_JWT_KEY, lifetime = 3600) {
  if (!/^[a-z][a-z0-9-]{0,47}$/.test(organizer) || !key || Buffer.byteLength(key) < 32) {
    throw new Error('Provide an organizer ID and a JWT key of at least 32 bytes.');
  }
  const now = Math.floor(Date.now() / 1000);
  const body = [
    encode({ alg: 'HS256', typ: 'JWT' }),
    encode({
      sub: `editor:${organizer}`, iss: 'culture-route-local', aud: 'culture-route', iat: now, exp: now + lifetime,
      'https://hasura.io/jwt/claims': {
        'x-hasura-default-role': 'editor',
        'x-hasura-allowed-roles': ['editor'],
        'x-hasura-organizer-id': organizer,
      },
    }),
  ].join('.');
  const signature = createHmac('sha256', key).update(body).digest('base64url');
  return `${body}.${signature}`;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  console.log(editorToken(process.argv[2] ?? 'civic-arts'));
}
