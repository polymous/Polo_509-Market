// Runs the built website and the backend together on your computer:
//   flutter build web && DATABASE_URL=postgres://... npm run dev
import { createReadStream, existsSync, statSync } from 'node:fs';
import { createServer } from 'node:http';
import { extname, join, normalize } from 'node:path';
import { Readable } from 'node:stream';

import { handle } from '../server/routes.js';

const root = new URL('../build/web', import.meta.url).pathname;
const port = Number(process.env.PORT) || 8080;
const types = {
  '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json',
  '.wasm': 'application/wasm', '.png': 'image/png', '.jpg': 'image/jpeg', '.ttf': 'font/ttf',
};

createServer(async (req, res) => {
  const url = new URL(req.url, `${req.headers['x-forwarded-proto'] ?? 'http'}://${req.headers.host}`);
  if (url.pathname.startsWith('/api')) {
    const hasBody = !['GET', 'HEAD'].includes(req.method);
    const response = await handle(
      new Request(url, {
        method: req.method,
        headers: req.headers,
        ...(hasBody && { body: Readable.toWeb(req), duplex: 'half' }),
      }),
    );
    res.writeHead(response.status, Object.fromEntries(response.headers));
    return res.end(await response.text());
  }
  let file = join(root, normalize(decodeURIComponent(url.pathname)));
  if (existsSync(file) && statSync(file).isDirectory()) file = join(file, 'index.html');
  if (!existsSync(file)) return res.writeHead(404).end('Not found');
  res.writeHead(200, {
    'content-type': types[extname(file)] ?? 'application/octet-stream',
    'cache-control': 'no-cache',
  });
  createReadStream(file).pipe(res);
}).listen(port, '0.0.0.0', () => console.log(`http://localhost:${port}`));
