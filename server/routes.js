import { currentUser, endSession, login, signup, startSession } from './auth.js';
import { hasMonCash, hasValidSignature, htgRate, maxHtg } from './bazik.js';
import { findProduct } from './catalog.js';
import { hasDatabase, query } from './db.js';
import { HttpError, json, readJson } from './http.js';
import { createOrder, findOrder, listOrders, publicOrder, refreshOrder } from './orders.js';

/** What works now. It depends on which keys are set in Vercel. */
const features = () => ({
  online: hasDatabase(),
  moncash: hasDatabase() && hasMonCash(),
  htgRate: htgRate(),
  maxHtg,
});

// ---- Favorites ----

const knownIds = (ids) =>
  Array.isArray(ids) ? [...new Set(ids)].filter((id) => findProduct(id)) : [];

const favoritesOf = async (user) =>
  (await query('select product_id from favorites where user_id = $1 order by created_at', [user.id]))
    .map((row) => row.product_id);

const addFavorites = (user, ids) =>
  query(
    `insert into favorites (user_id, product_id) select $1, unnest($2::text[])
     on conflict do nothing`,
    [user.id, knownIds(ids)],
  );

const profile = async (user) => ({
  email: user.email,
  favorites: await favoritesOf(user),
  orders: (await listOrders(user)).map(publicOrder),
});

/** Opens a session and adds what the visitor liked before logging in. */
async function enter(request, user, body) {
  await addFavorites(user, body.favorites);
  return json({ user: await profile(user) }, { headers: await startSession(request, user) });
}

// ---- Addresses ----

const routes = {
  /** Everything the app needs when it opens. */
  'GET /api/session': async (request) => {
    const user = hasDatabase() ? await currentUser(request) : null;
    return json({ features: features(), user: user && (await profile(user)) });
  },
  'POST /api/session': async (request) => {
    const body = await readJson(request);
    return enter(request, await login(request, body), body);
  },
  'DELETE /api/session': async (request) => json({}, { headers: await endSession(request) }),

  'POST /api/account': async (request) => {
    const body = await readJson(request);
    return enter(request, await signup(request, body), body);
  },

  'POST /api/favorites': async (request) => {
    const user = await currentUser(request);
    if (!user) throw new HttpError(401, 'Konekte ankò pou sove favori ou.');
    const body = await readJson(request);
    await addFavorites(user, body.add);
    await query('delete from favorites where user_id = $1 and product_id = any($2::text[])', [
      user.id,
      knownIds(body.remove),
    ]);
    return json({ favorites: await favoritesOf(user) });
  },

  'POST /api/orders': async (request) => {
    const body = await readJson(request);
    const order = await createOrder(request, body, await currentUser(request), siteUrl(request));
    return json({ order: publicOrder(order) }, { status: 201 });
  },
  /** The secret token in the address is what lets a guest see their own order. */
  'GET /api/orders': async (request) => {
    const order = await findOrder('token', new URL(request.url).searchParams.get('token'));
    if (!order) throw new HttpError(404, 'Nou pa jwenn kòmand sa a.');
    return json({ order: publicOrder(await refreshOrder(order)) });
  },

  /** Bazik calls this when a payment changes. */
  'POST /api/moncash': async (request) => {
    const raw = await request.text();
    if (!hasValidSignature(request.headers, raw)) {
      console.error('moncash webhook: wrong signature. Check BAZIK_WEBHOOK_SECRET.');
      throw new HttpError(401, 'Invalid signature');
    }
    let id;
    try {
      id = JSON.parse(raw).orderId;
    } catch {
      throw new HttpError(400, 'Invalid JSON');
    }
    const order = id && (await findOrder('payment', id));
    if (order) await refreshOrder(order);
    return json({ received: true });
  },
};

const siteUrl = (request) => {
  const production = process.env.VERCEL_ENV === 'production';
  const host = production ? process.env.VERCEL_PROJECT_PRODUCTION_URL : null;
  return host ? `https://${host}` : new URL(request.url).origin;
};

export async function handle(request) {
  try {
    const { pathname } = new URL(request.url);
    const route = routes[`${request.method} ${pathname.replace(/\/$/, '')}`];
    if (!route) throw new HttpError(404, 'Not found');
    if (!hasDatabase() && !(request.method === 'GET' && pathname === '/api/session')) {
      throw new HttpError(503, 'Sèvis sa a poko disponib. Ekri nou sou WhatsApp.');
    }
    return await route(request);
  } catch (error) {
    if (error instanceof HttpError) return json({ error: error.message }, { status: error.status });
    console.error(request.method, new URL(request.url).pathname, error);
    return json({ error: 'Gen yon pwoblèm bò kote pa nou. Eseye ankò.' }, { status: 500 });
  }
}
