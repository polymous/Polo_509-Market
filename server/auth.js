import { createHash, randomBytes, scrypt, timingSafeEqual } from 'node:crypto';
import { promisify } from 'node:util';

import { query } from './db.js';
import { clientIp, HttpError } from './http.js';

const hash = promisify(scrypt);
const cost = { N: 16384, r: 8, p: 5 };
const sessionDays = 30;
const sha256 = (value) => createHash('sha256').update(value).digest('hex');

// ---- Passwords: only a salted scrypt hash is stored ----

export async function hashPassword(password) {
  const salt = randomBytes(16);
  const key = await hash(password, salt, 32, cost);
  return `${salt.toString('hex')}:${key.toString('hex')}`;
}

async function checkPassword(password, stored) {
  const [salt, key] = stored.split(':').map((part) => Buffer.from(part, 'hex'));
  return timingSafeEqual(await hash(password, salt, 32, cost), key);
}

// Checked when the email is unknown, so both cases take the same time.
const nobody = `${'00'.repeat(16)}:${'00'.repeat(32)}`;

// ---- Too many tries ----

/** Allows `max` tries per `minutes` for the same key. */
export async function limit(key, max, minutes) {
  await query(`delete from attempts where at < now() - interval '1 day'`);
  await query('insert into attempts (key) values ($1)', [key]);
  const [{ count }] = await query(
    `select count(*)::int as count from attempts
     where key = $1 and at > now() - make_interval(mins => $2)`,
    [key, minutes],
  );
  if (count > max) throw new HttpError(429, 'Twòp esè. Tann kèk minit epi eseye ankò.');
}

// ---- Accounts ----

function readCredentials(body) {
  const email = String(body.email ?? '').trim().toLowerCase();
  const password = String(body.password ?? '');
  if (email.length > 254 || !/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) {
    throw new HttpError(400, 'Imèl pa bon');
  }
  if (password.length < 8 || password.length > 200) {
    throw new HttpError(400, '8 karaktè minimòm');
  }
  return { email, password };
}

export async function signup(request, body) {
  const { email, password } = readCredentials(body);
  // Many phones in Haiti share one address, so limits per address are generous.
  await limit(`signup:${clientIp(request)}`, 30, 60);
  const [user] = await query(
    `insert into users (email, password) values ($1, $2)
     on conflict (email) do nothing returning id, email`,
    [email, await hashPassword(password)],
  );
  if (!user) throw new HttpError(409, 'Imèl sa a deja egziste');
  return user;
}

export async function login(request, body) {
  const { email, password } = readCredentials(body);
  await limit(`login:${clientIp(request)}:${email}`, 10, 15);
  const [user] = await query('select id, email, password from users where email = $1', [email]);
  const correct = await checkPassword(password, user?.password ?? nobody);
  if (!user || !correct) throw new HttpError(401, 'Imèl oswa modpas pa kòrèk');
  return { id: user.id, email: user.email };
}

// ---- Sessions: the browser keeps a random key, the database only its hash ----

const cookie = (request, value, maxAge) => ({
  'set-cookie':
    `sid=${value}; Path=/; HttpOnly; SameSite=Lax; Max-Age=${maxAge}` +
    (process.env.VERCEL || request.url.startsWith('https:') ? '; Secure' : ''),
});

const readCookie = (request) =>
  request.headers.get('cookie')?.match(/(?:^|;\s*)sid=([a-f0-9]{64})(?:;|$)/)?.[1];

export async function startSession(request, user) {
  const token = randomBytes(32).toString('hex');
  await query('delete from sessions where expires_at < now()');
  await query(
    `insert into sessions (token_hash, user_id, expires_at)
     values ($1, $2, now() + make_interval(days => $3))`,
    [sha256(token), user.id, sessionDays],
  );
  return cookie(request, token, sessionDays * 86400);
}

export async function currentUser(request) {
  const token = readCookie(request);
  if (!token) return null;
  const [user] = await query(
    `select users.id, users.email from sessions join users on users.id = sessions.user_id
     where token_hash = $1 and expires_at > now()`,
    [sha256(token)],
  );
  return user ?? null;
}

export async function endSession(request) {
  const token = readCookie(request);
  if (token) await query('delete from sessions where token_hash = $1', [sha256(token)]);
  return cookie(request, '', 0);
}
