// Vercel turns this file into the shop's backend. vercel.json sends every
// /api/... address here, and server/routes.js picks what to run.
import { handle } from '../server/routes.js';

export default { fetch: handle };
