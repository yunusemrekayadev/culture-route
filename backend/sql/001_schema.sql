CREATE TABLE venues (
  id text PRIMARY KEY CHECK (id ~ '^[a-z][a-z0-9-]{0,47}$'),
  name_en text NOT NULL,
  name_tr text NOT NULL,
  address_en text NOT NULL,
  address_tr text NOT NULL,
  step_free boolean NOT NULL DEFAULT false
);

CREATE TABLE organizers (
  id text PRIMARY KEY CHECK (id ~ '^[a-z][a-z0-9-]{0,47}$'),
  name_en text NOT NULL,
  name_tr text NOT NULL
);

CREATE TABLE events (
  id text PRIMARY KEY CHECK (id ~ '^[a-z][a-z0-9-]{0,47}$'),
  venue_id text NOT NULL REFERENCES venues(id),
  organizer_id text NOT NULL REFERENCES organizers(id),
  title_en text NOT NULL CHECK (length(trim(title_en)) BETWEEN 1 AND 100),
  title_tr text NOT NULL CHECK (length(trim(title_tr)) BETWEEN 1 AND 100),
  summary_en text NOT NULL,
  summary_tr text NOT NULL,
  access_en text NOT NULL,
  access_tr text NOT NULL,
  starts_at timestamptz NOT NULL,
  ends_at timestamptz NOT NULL CHECK (ends_at > starts_at),
  category text NOT NULL CHECK (category IN ('workshop','film','music','exhibition')),
  captions boolean NOT NULL DEFAULT false,
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','published'))
);

CREATE INDEX events_public_schedule ON events (starts_at, id) WHERE status='published';
CREATE INDEX events_venue_schedule ON events (venue_id, starts_at, id) WHERE status='published';
CREATE INDEX events_draft_schedule ON events (organizer_id, starts_at, id) WHERE status='draft';
