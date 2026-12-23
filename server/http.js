/** An error that is safe to show to the customer. */
export class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

export const json = (body, { status = 200, headers = {} } = {}) =>
  Response.json(body, {
    status,
    headers: { 'cache-control': 'no-store', ...headers },
  });

/**
 * Reads a JSON body. Requiring the JSON content type also stops other websites
 * from posting forms with our customer's cookie.
 */
export async function readJson(request) {
  if (!request.headers.get('content-type')?.startsWith('application/json')) {
    throw new HttpError(415, 'Demann lan pa bon.');
  }
  const text = await request.text();
  if (text.length > 50_000) throw new HttpError(413, 'Demann lan twò gwo.');
  try {
    const body = JSON.parse(text);
    if (body && typeof body === 'object' && !Array.isArray(body)) return body;
  } catch {
    // Reported below.
  }
  throw new HttpError(400, 'Demann lan pa bon.');
}

export const clientIp = (request) =>
  request.headers.get('x-real-ip') ??
  request.headers.get('x-forwarded-for')?.split(',')[0].trim() ??
  'local';
