const eventColumns = [
  'id', 'venue_id', 'organizer_id', 'title_en', 'title_tr', 'summary_en', 'summary_tr',
  'access_en', 'access_tr', 'starts_at', 'ends_at', 'category', 'captions', 'status',
];
const published = { status: { _eq: 'published' } };
const draft = { status: { _eq: 'draft' } };
const owner = { organizer_id: { _eq: 'X-Hasura-Organizer-Id' } };
const table = (name) => ({ schema: 'public', name });
const roles = ['visitor', 'editor'];

function lookup(name, columns) {
  return {
    table: table(name),
    select_permissions: roles.map((role) => ({ role, permission: { columns, filter: {}, limit: 50 } })),
  };
}

export const metadata = {
  version: 3,
  sources: [{
    name: 'culture',
    kind: 'postgres',
    configuration: { connection_info: { database_url: { from_env: 'CULTURE_DATABASE_URL' } } },
    tables: [
      lookup('venues', ['id', 'name_en', 'name_tr', 'address_en', 'address_tr', 'step_free']),
      lookup('organizers', ['id', 'name_en', 'name_tr']),
      {
        table: table('events'),
        object_relationships: [
          { name: 'venue', using: { foreign_key_constraint_on: 'venue_id' } },
          { name: 'organizer', using: { foreign_key_constraint_on: 'organizer_id' } },
        ],
        select_permissions: [
          { role: 'visitor', permission: { columns: eventColumns, filter: published, limit: 50 } },
          { role: 'editor', permission: { columns: eventColumns, filter: { _or: [published, owner] }, limit: 50 } },
        ],
        update_permissions: [{
          role: 'editor',
          permission: {
            columns: ['status'],
            filter: { _and: [draft, owner] },
            check: { _and: [published, owner] },
          },
        }],
      },
    ],
  }],
};
