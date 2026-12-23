import pg from 'pg';

const url = () => process.env.DATABASE_URL || process.env.POSTGRES_URL;

export const hasDatabase = () => Boolean(url());

// Runs once per server start. The lock stops two starting servers from
// creating the same table at the same moment.
const schema = `
begin;
select pg_advisory_xact_lock(509);
create table if not exists users (
  id bigint generated always as identity primary key,
  email text not null unique,
  password text not null,
  created_at timestamptz not null default now()
);
create table if not exists sessions (
  token_hash text primary key,
  user_id bigint not null references users on delete cascade,
  expires_at timestamptz not null
);
create table if not exists favorites (
  user_id bigint not null references users on delete cascade,
  product_id text not null,
  created_at timestamptz not null default now(),
  primary key (user_id, product_id)
);
create table if not exists orders (
  id bigint generated always as identity (start with 1001) primary key,
  token text not null unique,
  user_id bigint references users on delete set null,
  name text not null,
  phone text not null,
  address text not null,
  items jsonb not null,
  total_usd integer not null,
  total_htg integer,
  payment text not null check (payment in ('whatsapp', 'moncash')),
  status text not null check (status in ('new', 'awaiting_payment', 'paid', 'payment_failed')),
  bazik_order_id text unique,
  pay_url text,
  created_at timestamptz not null default now(),
  paid_at timestamptz,
  notified_at timestamptz
);
create index if not exists orders_user on orders (user_id, id desc);
create table if not exists attempts (
  key text not null,
  at timestamptz not null default now()
);
create index if not exists attempts_key on attempts (key, at);
commit;`;

let pool;
let ready;

/** Runs SQL and returns the rows. Values always go in `values`, never in `sql`. */
export async function query(sql, values) {
  if (!pool) {
    pool = new pg.Pool({
      connectionString: url(),
      max: 5,
      idleTimeoutMillis: 5_000,
      connectionTimeoutMillis: 10_000,
    });
    // A dropped idle connection is replaced on the next query.
    pool.on('error', (error) => console.error('database connection:', error.message));
  }
  ready ??= pool.query(schema).catch((error) => {
    ready = undefined; // Try again on the next request.
    throw error;
  });
  await ready;
  return (await pool.query(sql, values)).rows;
}

export async function closeDatabase() {
  await pool?.end();
  pool = ready = undefined;
}
