import assert from 'node:assert/strict';
import { createHmac, randomBytes } from 'node:crypto';
import { test } from 'node:test';
import { editorToken } from './editor-token.mjs';

test('the fixture token carries a signed, organizer-scoped editor role', () => {
  const key = randomBytes(32).toString('hex');
  const [head, body, signature] = editorToken('civic-arts', key).split('.');
  const claims = JSON.parse(Buffer.from(body, 'base64url'));
  assert.deepEqual(claims['https://hasura.io/jwt/claims'], {
    'x-hasura-default-role': 'editor',
    'x-hasura-allowed-roles': ['editor'],
    'x-hasura-organizer-id': 'civic-arts',
  });
  assert.equal(claims.exp - claims.iat, 3600);
  assert.equal(signature, createHmac('sha256', key).update(`${head}.${body}`).digest('base64url'));
  assert.throws(() => editorToken('Invalid Organizer', key));
  assert.throws(() => editorToken('civic-arts', 'short'));
});

test('Hasura exposes public relationships and enforces draft ownership', {
  skip: process.env.CULTURE_LIVE_TEST !== '1',
}, async (t) => {
  const endpoint = new URL('/v1/graphql', process.env.CULTURE_HASURA_URL ?? 'http://127.0.0.1:8788');
  assert.equal(endpoint.hostname, '127.0.0.1');
  const admin = { 'x-hasura-admin-secret': process.env.CULTURE_ADMIN_SECRET };
  const auth = (organizer, lifetime) => ({
    Authorization: `Bearer ${editorToken(organizer, process.env.CULTURE_JWT_KEY, lifetime)}`,
  });
  async function query(source, variables = {}, headers = {}) {
    const result = await fetch(endpoint, {
      method: 'POST', headers: { 'Content-Type': 'application/json', ...headers },
      body: JSON.stringify({ query: source, variables }),
      signal: AbortSignal.timeout(10000),
    });
    return result.json();
  }
  const listing = `query List($where: events_bool_exp!, $limit: Int!) {
    events(where: $where, order_by: [{starts_at: asc}, {id: asc}], limit: $limit) {
      id title_tr starts_at status captions venue { id step_free } organizer { id }
    }
  }`;
  const draft = { status: { _eq: 'draft' } };
  const publish = `mutation Publish($id: String!, $status: String!) {
    update_events(where: {id: {_eq: $id}}, _set: {status: $status}) { affected_rows }
  }`;

  await t.test('visitor filters by venue access and captions and has no mutation permission', async () => {
    const publicRows = await query(listing, { where: { captions: { _eq: true }, venue: { step_free: { _eq: true } } }, limit: 10 });
    assert.equal(publicRows.errors, undefined);
    assert.equal(publicRows.data.events.length, 2);
    assert.ok(publicRows.data.events.every((item) => item.venue.step_free && item.captions && item.status === 'published'));
    assert.equal(publicRows.data.events[0].title_tr, 'Avlu Sineması');
    assert.equal(publicRows.data.events[0].organizer.id, 'street-screen');
    assert.deepEqual((await query(listing, { where: draft, limit: 10 })).data.events, []);
    assert.ok((await query(publish, { id: 'gallery-preview', status: 'published' })).errors.length);
    const pretender = await query(listing, { where: draft, limit: 10 }, { 'x-hasura-role': 'editor' });
    assert.ok(pretender.errors?.length || pretender.data.events.length === 0);
  });

  await t.test('scheduled pages use a strict timestamp and ID cursor', async () => {
    const page = (await query(listing, { where: {}, limit: 3 })).data.events;
    const last = page.at(-1);
    const next = (await query(listing, { where: { _or: [
      { starts_at: { _gt: last.starts_at } },
      { starts_at: { _eq: last.starts_at }, id: { _gt: last.id } },
    ] }, limit: 3 })).data.events;
    assert.equal(next.length, 3);
    assert.equal(new Set([...page, ...next].map((item) => item.id)).size, 6);
  });

  await t.test('editor sees own drafts and expired tokens have no access', async () => {
    const editor = await query(listing, { where: draft, limit: 10 }, auth('civic-arts'));
    assert.deepEqual(editor.data.events.map((item) => item.id), ['gallery-preview']);
    const other = await query(listing, { where: draft, limit: 10 }, auth('street-screen'));
    assert.deepEqual(other.data.events.map((item) => item.id), ['screening-preview']);
    assert.ok((await query(listing, { where: draft, limit: 10 }, auth('civic-arts', -60))).errors.length);
    const foreign = await query(publish, { id: 'screening-preview', status: 'published' }, auth('civic-arts'));
    assert.equal(foreign.data.update_events.affected_rows, 0);
  });

  await t.test('only an owning editor can publish once and visitors see the commit', async (context) => {
    const id = `fixture-${randomBytes(6).toString('hex')}`;
    const row = { id, venue_id: 'pier', organizer_id: 'civic-arts', title_en: 'Test event', title_tr: 'Test etkinliği',
      summary_en: 'Local fixture', summary_tr: 'Yerel kayıt', access_en: '', access_tr: '', category: 'exhibition',
      starts_at: new Date(Date.now() + 86400000).toISOString(), ends_at: new Date(Date.now() + 90000000).toISOString() };
    context.after(async () => {
      const removed = await query('mutation Clean($id: String!) { delete_events_by_pk(id: $id) { id }}', { id }, admin);
      assert.equal(removed.data.delete_events_by_pk.id, id);
    });
    const created = await query('mutation Seed($row: events_insert_input!) {insert_events_one(object: $row){id}}', { row }, admin);
    assert.equal(created.data.insert_events_one.id, id);
    assert.ok((await query(publish, { id, status: 'draft' }, auth('civic-arts'))).errors.length);
    const results = await Promise.all(Array.from({ length: 2 }, () => query(publish, { id, status: 'published' }, auth('civic-arts'))));
    assert.deepEqual(results.map((item) => item.data.update_events.affected_rows).sort(), [0, 1]);
    const result = await query(listing, { where: { id: { _eq: id } }, limit: 1 });
    assert.equal(result.data.events[0].status, 'published');
  });
});
