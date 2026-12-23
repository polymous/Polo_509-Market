import { limit } from './auth.js';
import { createPayment, getPayment, hasMonCash, maxHtg, toHtg } from './bazik.js';
import { findProduct, hasSize } from './catalog.js';
import { query } from './db.js';
import { hasEmail, sendOrderEmail } from './email.js';
import { clientIp, HttpError } from './http.js';

/** What the customer's screen may see. */
export const publicOrder = (order) => ({
  number: Number(order.id),
  token: order.token,
  name: order.name,
  phone: order.phone,
  address: order.address,
  items: order.items,
  total: order.total_usd,
  totalHtg: order.total_htg,
  payment: order.payment,
  status: order.status,
  payUrl: order.status === 'awaiting_payment' ? order.pay_url : null,
  notified: Boolean(order.notified_at),
});

function readText(value, max) {
  const text = String(value ?? '').trim();
  if (!text || text.length > max) throw new HttpError(400, 'Verifye non, telefòn ak adrès ou.');
  return text;
}

function readOrder(body) {
  if (!/^[a-f0-9]{32}$/.test(body.token)) throw new HttpError(400, 'Demann lan pa bon.');
  const phone = readText(body.phone, 30);
  const digits = phone.replace(/\D/g, '').length;
  if (digits < 8 || digits > 15) throw new HttpError(400, 'Mete yon nimewo ki gen 8 chif');

  if (!Array.isArray(body.items) || !body.items.length || body.items.length > 50) {
    throw new HttpError(400, 'Panye ou vid');
  }
  // The browser only says what and how many. Names and prices come from us.
  const items = body.items.map((item) => {
    const { id, size, quantity } = item ?? {};
    const product = findProduct(id);
    if (!product || !hasSize(product, size) || !Number.isInteger(quantity) || quantity < 1 || quantity > 10) {
      throw new HttpError(400, 'Yon atik nan panye a pa disponib ankò. Rechaje paj la.');
    }
    return { id, name: product.name, size, quantity, price: product.price };
  });
  const total = items.reduce((sum, item) => sum + item.price * item.quantity, 0);
  if (total !== body.total) throw new HttpError(409, 'Pri yo chanje. Rechaje paj la epi eseye ankò.');

  return {
    token: body.token,
    name: readText(body.name, 80),
    phone,
    address: readText(body.address, 300),
    items,
    total,
    payment: body.payment === 'moncash' ? 'moncash' : 'whatsapp',
  };
}

export async function createOrder(request, body, user, siteUrl) {
  const data = readOrder(body);
  const moncash = data.payment === 'moncash';
  if (moncash && !hasMonCash()) throw new HttpError(503, 'MonCash poko disponib. Chwazi WhatsApp.');
  const htg = moncash ? toHtg(data.total) : null;
  if (htg > maxHtg) throw new HttpError(400, `MonCash pa ka pase ${maxHtg} goud. Chwazi WhatsApp.`);

  // On a slow network the app may send the same order again. The token makes
  // sure it is still one order.
  const [known] = await query('select * from orders where token = $1', [data.token]);
  if (known) return known;

  await limit(`order:${clientIp(request)}`, 30, 60);
  const [order] = await query(
    `insert into orders (token, user_id, name, phone, address, items, total_usd, total_htg, payment, status)
     values ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
     on conflict (token) do nothing returning *`,
    [data.token, user?.id ?? null, data.name, data.phone, data.address, JSON.stringify(data.items),
      data.total, htg, data.payment, moncash ? 'awaiting_payment' : 'new'],
  );
  if (!order) return (await query('select * from orders where token = $1', [data.token]))[0];
  if (!moncash) return notifyOwner(order);

  try {
    const payment = await createPayment({
      reference: referenceOf(order),
      htg,
      description: `Polo_509 Market, kòmand #${order.id}`,
      name: order.name,
      email: user?.email,
      siteUrl,
    });
    const [ready] = await query(
      'update orders set bazik_order_id = $2, pay_url = $3 where id = $1 returning *',
      [order.id, payment.id, payment.url],
    );
    return ready;
  } catch (error) {
    console.error(`order ${order.id}: no MonCash page:`, error);
    await query('delete from orders where id = $1', [order.id]);
    throw new HttpError(502, 'MonCash pa reponn kounye a. Eseye ankò oswa chwazi WhatsApp.');
  }
}

const referenceOf = (order) => `POLO-${order.id}-${order.token.slice(0, 8)}`;

/**
 * Brings an order up to date: asks Bazik whether it is paid, then emails the
 * owner if that has not worked yet. Safe to run as often as you like.
 */
export async function refreshOrder(order) {
  if (order.payment === 'moncash' && order.status !== 'paid' && order.bazik_order_id) {
    const payment = await getPayment(order.bazik_order_id);
    const status = { successful: 'paid', failed: 'payment_failed', cancelled: 'payment_failed' }[
      payment.status
    ];
    if (status === 'paid' && payment.referenceId && payment.referenceId !== referenceOf(order)) {
      throw new Error(`order ${order.id}: payment belongs to ${payment.referenceId}`);
    }
    if (status && status !== order.status) {
      // Paid is final: nothing may move an order out of it.
      const [changed] = await query(
        `update orders set status = $2, paid_at = case when $2 = 'paid' then now() end
         where id = $1 and status <> 'paid' returning *`,
        [order.id, status],
      );
      order = changed ?? (await query('select * from orders where id = $1', [order.id]))[0];
    }
  }
  return order.status === 'new' || order.status === 'paid' ? notifyOwner(order) : order;
}

/** An order is never lost because an email failed: it is saved first. */
async function notifyOwner(order) {
  if (order.notified_at || !hasEmail()) return order;
  try {
    const [user] = order.user_id
      ? await query('select email from users where id = $1', [order.user_id])
      : [];
    await sendOrderEmail(order, user?.email);
    const [sent] = await query(
      'update orders set notified_at = now() where id = $1 returning *',
      [order.id],
    );
    return sent;
  } catch (error) {
    console.error(`order ${order.id}: email not sent:`, error);
    return order;
  }
}

export const listOrders = (user) =>
  query('select * from orders where user_id = $1 order by id desc limit 50', [user.id]);

export async function findOrder(column, value) {
  const names = { token: 'token', payment: 'bazik_order_id' };
  const [order] = await query(`select * from orders where ${names[column]} = $1`, [String(value)]);
  return order ?? null;
}
