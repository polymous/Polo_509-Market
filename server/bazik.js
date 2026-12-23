// MonCash payments through Bazik: https://bazik.io/docs
import { createHmac, timingSafeEqual } from 'node:crypto';

const baseUrl = () => process.env.BAZIK_API_URL || 'https://api.bazik.io';

/** MonCash refuses anything above this. */
export const maxHtg = 75_000;

/** Gourdes for one US dollar. MonCash only works in gourdes. */
export const htgRate = () => Number(process.env.USD_HTG_RATE) || 0;

export const toHtg = (usd) => Math.ceil(usd * htgRate());

export const hasMonCash = () =>
  Boolean(process.env.BAZIK_USER_ID && process.env.BAZIK_SECRET_KEY && htgRate() > 0);

async function call(path, { token, body } = {}) {
  const response = await fetch(baseUrl() + path, {
    method: body ? 'POST' : 'GET',
    headers: {
      accept: 'application/json',
      ...(body && { 'content-type': 'application/json' }),
      ...(token && { authorization: `Bearer ${token}` }),
    },
    body: body && JSON.stringify(body),
    signal: AbortSignal.timeout(12_000),
  });
  const text = await response.text();
  if (!response.ok) {
    const error = new Error(`Bazik ${path} answered ${response.status}: ${text.slice(0, 300)}`);
    error.status = response.status;
    throw error;
  }
  return JSON.parse(text);
}

let session;

async function getToken() {
  if (session && Date.now() < session.expires) return session.token;
  const data = await call('/token', {
    body: { userID: process.env.BAZIK_USER_ID, secretKey: process.env.BAZIK_SECRET_KEY },
  });
  const token = data.access_token ?? data.token;
  if (!token) throw new Error('Bazik /token gave no token');
  // The docs say both 1 hour and 24 hours, so ask again well before the hour.
  session = { token, expires: Date.now() + 45 * 60_000 };
  return token;
}

async function authorized(path, body) {
  try {
    return await call(path, { token: await getToken(), body });
  } catch (error) {
    if (error.status !== 401) throw error;
    session = undefined; // The token was refused: get a new one, once.
    return call(path, { token: await getToken(), body });
  }
}

/** Creates a payment and returns its id and the MonCash page to send the customer to. */
export async function createPayment({ reference, htg, description, name, email, siteUrl }) {
  const [firstName, ...rest] = name.split(/\s+/);
  const payment = await authorized('/moncash/token', {
    gdes: htg,
    referenceId: reference,
    description,
    customerFirstName: firstName,
    customerLastName: rest.join(' ') || firstName,
    ...(email && { customerEmail: email }),
    successUrl: `${siteUrl}/`,
    errorUrl: `${siteUrl}/`,
    webhookUrl: `${siteUrl}/api/moncash`,
    metadata: { webhookUrl: `${siteUrl}/api/moncash` },
  });
  if (!payment.orderId || !String(payment.redirectUrl).startsWith('https://')) {
    throw new Error(`Bazik gave no payment page: ${JSON.stringify(payment).slice(0, 300)}`);
  }
  return { id: payment.orderId, url: payment.redirectUrl };
}

/** Asks Bazik what really happened to a payment. */
export const getPayment = (id) => authorized(`/order/${encodeURIComponent(id)}`);

export function hasValidSignature(headers, rawBody) {
  const secret = process.env.BAZIK_WEBHOOK_SECRET;
  // Without a secret this is still safe: we never trust the message, only the
  // answer from getPayment().
  if (!secret) return true;
  const signed = `${headers.get('x-bazik-timestamp')}.${headers.get('x-bazik-event-id')}.${rawBody}`;
  const expected = Buffer.from(`v1=${createHmac('sha256', secret).update(signed).digest('hex')}`);
  const received = Buffer.from(headers.get('x-bazik-signature') ?? '');
  return expected.length === received.length && timingSafeEqual(expected, received);
}
