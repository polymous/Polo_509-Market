// Needs a throwaway Postgres in DATABASE_URL. Bazik and Resend are stand-ins.
import assert from 'node:assert/strict';
import { createHmac, randomBytes } from 'node:crypto';
import { createServer } from 'node:http';
import { after, before, beforeEach, test } from 'node:test';

import { closeDatabase, query } from '../server/db.js';
import { handle } from '../server/routes.js';

const site = 'https://shop.test';
let fake; // What the stand-in services received and how they should answer.
const services = createServer(async (req, res) => {
  let raw = '';
  for await (const chunk of req) raw += chunk;
  const body = raw && JSON.parse(raw);
  const answer = (status, data) => res.writeHead(status, { 'content-type': 'application/json' }).end(JSON.stringify(data));
  if (req.url === '/token') {
    fake.tokens++;
    return answer(200, { access_token: `t${fake.tokens}`, expires_in: 86400 });
  }
  if (req.url === '/emails') {
    fake.emails.push({ ...body, key: req.headers['idempotency-key'] });
    return answer(fake.emailStatus, { id: 'e' });
  }
  if (fake.rejectToken && req.headers.authorization === `Bearer ${fake.rejectToken}`) return answer(401, {});
  if (req.url === '/moncash/token') {
    if (fake.bazikDown) return answer(500, { error: 'down' });
    fake.payments.push(body);
    const orderId = `BZK_production_${randomBytes(4).toString('hex')}`;
    fake.status[orderId] = { orderId, status: 'pending', referenceId: body.referenceId, amount: body.gdes };
    return answer(200, { orderId, redirectUrl: `https://moncash.test/pay?token=${orderId}`, status: 'pending' });
  }
  const id = decodeURIComponent(req.url.replace('/order/', ''));
  return answer(fake.status[id] ? 200 : 404, fake.status[id] ?? {});
});

before(async () => {
  assert.ok(process.env.DATABASE_URL, 'Set DATABASE_URL to a throwaway database');
  await new Promise((done) => services.listen(0, done));
  const url = `http://localhost:${services.address().port}`;
  Object.assign(process.env, {
    BAZIK_API_URL: url, BAZIK_USER_ID: 'u', BAZIK_SECRET_KEY: 's', USD_HTG_RATE: '131',
    RESEND_API_URL: url, RESEND_API_KEY: 'r', ORDER_EMAIL: 'owner@shop.test',
  });
});
beforeEach(async () => {
  fake = { tokens: 0, emails: [], emailStatus: 200, payments: [], status: {} };
  delete process.env.BAZIK_WEBHOOK_SECRET;
  await query('truncate users, sessions, favorites, orders, attempts restart identity cascade');
});
after(async () => {
  await closeDatabase();
  services.close();
});

async function send(method, path, body, { cookie, headers = {} } = {}) {
  const response = await handle(new Request(site + path, {
    method,
    headers: { ...(body && { 'content-type': 'application/json' }), ...(cookie && { cookie }), ...headers },
    body: body && (typeof body === 'string' ? body : JSON.stringify(body)),
  }));
  return {
    status: response.status,
    body: await response.json(),
    cookie: response.headers.get('set-cookie')?.split(';')[0],
    rawCookie: response.headers.get('set-cookie'),
  };
}
const token = () => randomBytes(16).toString('hex');
const marie = { email: 'marie@mail.com', password: 'abcdefgh' };
const order = (extra) => ({
  token: token(), name: 'Marie Jean', phone: '3712 3456', address: 'Delmas 33',
  items: [{ id: '1', size: '42', quantity: 1 }, { id: '5', size: 'M', quantity: 2 }],
  total: 300, payment: 'whatsapp', ...extra,
});
const errors = async (work) => {
  const original = console.error;
  console.error = () => {};
  try { return await work(); } finally { console.error = original; }
};

test('favorites come back after logging out and in again', async () => {
  const { status, cookie, rawCookie, body } = await send('POST', '/api/account', { ...marie, favorites: ['1', 'nope'] });
  assert.equal(status, 200);
  assert.match(rawCookie, /HttpOnly; SameSite=Lax; .*Secure/);
  assert.deepEqual(body.user.favorites, ['1']);

  await send('POST', '/api/favorites', { add: ['5'], remove: ['1'] }, { cookie });
  await send('DELETE', '/api/session', undefined, { cookie });
  assert.equal((await send('GET', '/api/session', undefined, { cookie })).body.user, null, 'old cookie is dead');
  assert.equal((await send('POST', '/api/favorites', { add: ['1'] }, { cookie })).status, 401);

  const again = await send('POST', '/api/session', { email: ' MARIE@mail.com ', password: marie.password, favorites: ['3'] });
  assert.deepEqual(again.body.user.favorites.sort(), ['3', '5'], 'saved and new favorites together');
  const opened = await send('GET', '/api/session', undefined, { cookie: again.cookie });
  assert.equal(opened.body.user.email, marie.email);
});

test('accounts: wrong passwords, duplicates and guessing are refused', async () => {
  await send('POST', '/api/account', marie);
  assert.equal((await send('POST', '/api/account', { ...marie, password: 'other-one' })).status, 409);
  assert.equal((await send('POST', '/api/account', { email: 'x', password: 'abcdefgh' })).status, 400);
  assert.equal((await send('POST', '/api/session', { email: 'no@mail.com', password: 'abcdefgh' })).status, 401);
  const [{ password }] = await query('select password from users');
  assert.ok(!password.includes(marie.password), 'password is hashed');
  for (let i = 0; i < 10; i++) {
    assert.equal((await send('POST', '/api/session', { ...marie, password: 'wrong-one' })).status, 401);
  }
  assert.equal((await send('POST', '/api/session', marie)).status, 429);
});

test('other websites cannot post with our cookie', async () => {
  const response = await send('POST', '/api/session', JSON.stringify(marie), { headers: { 'content-type': 'text/plain' } });
  assert.equal(response.status, 415);
});

test('a WhatsApp order is saved once and emailed once', async () => {
  const data = order({ name: '<b>Marie</b>' });
  const [first, second] = await Promise.all([send('POST', '/api/orders', data), send('POST', '/api/orders', data)]);
  assert.deepEqual([first.status, second.status], [201, 201]);
  assert.equal(first.body.order.number, second.body.order.number);
  assert.equal(first.body.order.total, 300);
  assert.equal((await query('select * from orders')).length, 1);
  assert.equal(new Set(fake.emails.map((e) => e.key)).size, 1);
  const [email] = fake.emails;
  assert.deepEqual(email.to, ['owner@shop.test']);
  assert.match(email.subject, /#1001: \$300/);
  assert.match(email.text, /2 × Maillot Brésil, gwosè M: \$180/);
  assert.match(email.text, /wa\.me\/50937123456/);
  assert.ok(!email.html.includes('<b>Marie</b>'), 'customer text is escaped');
});

test('a failed email never loses the order, and is sent later', async () => {
  fake.emailStatus = 500;
  const { status, body } = await errors(() => send('POST', '/api/orders', order()));
  assert.equal(status, 201);
  assert.equal(body.order.notified, false);
  fake.emailStatus = 200;
  const later = await send('GET', `/api/orders?token=${body.order.token}`);
  assert.equal(later.body.order.notified, true);
});

test('the server decides the price and checks every item', async () => {
  const refused = async (extra, status) => assert.equal((await send('POST', '/api/orders', order(extra))).status, status, JSON.stringify(extra));
  await refused({ total: 1 }, 409);
  await refused({ items: [{ id: '1', size: '42', quantity: 1, price: 1 }], total: 1 }, 409);
  await refused({ items: [{ id: '1', size: 'XL', quantity: 1 }], total: 120 }, 400);
  await refused({ items: [{ id: '1', size: '42', quantity: -1 }], total: -120 }, 400);
  await refused({ items: [{ id: '1', size: '42', quantity: 1.5 }], total: 180 }, 400);
  await refused({ items: [{ id: '99', size: '42', quantity: 1 }], total: 0 }, 400);
  await refused({ items: [null], total: 0 }, 400);
  await refused({ items: [], total: 0 }, 400);
  await refused({ phone: '12' }, 400);
  await refused({ address: ' ' }, 400);
  await refused({ token: 'short' }, 400);
  assert.equal((await query('select * from orders')).length, 0);
  assert.equal(fake.emails.length, 0);
});

test('MonCash: pays in gourdes, and only Bazik can say an order is paid', async () => {
  const { cookie } = await send('POST', '/api/account', marie);
  const { body } = await send('POST', '/api/orders', order({ payment: 'moncash' }), { cookie });
  const placed = body.order;
  assert.equal(placed.status, 'awaiting_payment');
  assert.equal(placed.totalHtg, 39300);
  assert.match(placed.payUrl, /^https:\/\/moncash\.test/);
  const [payment] = fake.payments;
  assert.equal(payment.gdes, 39300);
  assert.equal(payment.webhookUrl, `${site}/api/moncash`);
  assert.equal(fake.emails.length, 0, 'no email before the money');

  // Coming back from MonCash, or a fake "paid" message, proves nothing.
  const [id] = Object.keys(fake.status);
  await send('POST', '/api/moncash', { orderId: id, status: 'successful', type: 'payment.succeeded' });
  const waiting = await send('GET', `/api/orders?token=${placed.token}`);
  assert.equal(waiting.body.order.status, 'awaiting_payment');
  assert.equal(fake.emails.length, 0);

  fake.status[id].status = 'successful';
  for (let i = 0; i < 2; i++) assert.equal((await send('POST', '/api/moncash', { orderId: id })).status, 200);
  assert.equal(fake.emails.length, 1, 'a repeated message sends one email');
  assert.match(fake.emails[0].text, /PEYE ak MonCash: 39300 HTG/);

  // A late "failed" cannot undo a payment.
  fake.status[id].status = 'failed';
  await send('POST', '/api/moncash', { orderId: id });
  const session = await send('GET', '/api/session', undefined, { cookie });
  assert.equal(session.body.user.orders[0].status, 'paid');
  assert.equal(session.body.user.orders[0].payUrl, null);
});

test('MonCash works without the webhook when the customer returns', async () => {
  const { body } = await send('POST', '/api/orders', order({ payment: 'moncash' }));
  fake.status[Object.keys(fake.status)[0]].status = 'successful';
  const seen = await send('GET', `/api/orders?token=${body.order.token}`);
  assert.equal(seen.body.order.status, 'paid');
  assert.equal(fake.emails.length, 1);
});

test('MonCash: a payment for another order is not accepted', async () => {
  const { body } = await send('POST', '/api/orders', order({ payment: 'moncash' }));
  Object.assign(Object.values(fake.status)[0], { status: 'successful', referenceId: 'POLO-1-other' });
  assert.equal((await errors(() => send('GET', `/api/orders?token=${body.order.token}`))).status, 500);
  assert.equal((await query('select status from orders'))[0].status, 'awaiting_payment');
});

test('MonCash: cancelled payments, the limit and outages are explained', async () => {
  const { body } = await send('POST', '/api/orders', order({ payment: 'moncash' }));
  fake.status[Object.keys(fake.status)[0]].status = 'cancelled';
  assert.equal((await send('GET', `/api/orders?token=${body.order.token}`)).body.order.status, 'payment_failed');

  const big = order({ payment: 'moncash', items: [{ id: '4', size: '42', quantity: 3 }], total: 600 });
  assert.equal((await send('POST', '/api/orders', big)).status, 400);

  fake.bazikDown = true;
  const failed = await errors(() => send('POST', '/api/orders', order({ payment: 'moncash' })));
  assert.equal(failed.status, 502);
  assert.equal((await query('select * from orders')).length, 1, 'no half-made order stays behind');
});

test('MonCash: an expired Bazik token is replaced', async () => {
  await send('POST', '/api/orders', order({ payment: 'moncash' }));
  fake.rejectToken = 't1';
  fake.tokens = 1;
  assert.equal((await send('POST', '/api/orders', order({ payment: 'moncash' }))).status, 201);
});

test('webhook signature is checked the way the Bazik docs describe', async () => {
  process.env.BAZIK_WEBHOOK_SECRET = 'whsec_test';
  const { body } = await send('POST', '/api/orders', order({ payment: 'moncash' }));
  const [id] = Object.keys(fake.status);
  fake.status[id].status = 'successful';
  const raw = JSON.stringify({ orderId: id });
  const headers = { 'x-bazik-timestamp': '1', 'x-bazik-event-id': 'e1', 'x-bazik-signature': 'v1=bad' };
  assert.equal((await errors(() => send('POST', '/api/moncash', raw, { headers }))).status, 401);
  headers['x-bazik-signature'] = `v1=${createHmac('sha256', 'whsec_test').update(`1.e1.${raw}`).digest('hex')}`;
  assert.equal((await send('POST', '/api/moncash', raw, { headers })).status, 200);
  assert.equal((await query('select status from orders where token = $1', [body.order.token]))[0].status, 'paid');
});

test('orders are private, and nothing breaks before the setup is done', async () => {
  assert.equal((await send('GET', `/api/orders?token=${token()}`)).status, 404);
  assert.equal((await send('GET', '/api/nothing')).status, 404);
  const url = process.env.DATABASE_URL;
  delete process.env.DATABASE_URL;
  try {
    const { body } = await send('GET', '/api/session');
    assert.deepEqual([body.features.online, body.features.moncash, body.user], [false, false, null]);
    assert.equal((await send('POST', '/api/account', marie)).status, 503);
  } finally {
    process.env.DATABASE_URL = url;
  }
});
