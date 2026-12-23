# Polo_509-Market

Rad orijinal epi resan pou tout moun! A Flutter shop for sneakers and jerseys, in Haitian Creole.

Live site: https://polo-509-market.vercel.app

## How it fits together

```
Customer's browser                 Vercel                          Other services
lib/  (Flutter app)  -- /api/* --> api/index.js -> server/  -----> Postgres (accounts, favorites, orders)
                                                            -----> Bazik    (MonCash payment page)
                                                            -----> Resend   (order email to the owner)
```

The app never holds a secret key. Keys live in Vercel and only `server/` reads them.

| Path | What it holds |
| --- | --- |
| `assets/data/products.json` | Products, prices, photos and sizes. The app and the server both read it |
| `lib/screens/` | One file per screen |
| `lib/state/app_state.dart` | Account, cart, favorites, orders, theme |
| `lib/services/links.dart` | The shop's WhatsApp number |
| `server/routes.js` | Every `/api` address |
| `server/orders.js`, `server/bazik.js`, `server/email.js` | Orders, MonCash, email |
| `server/db.js` | The database tables. They are created on first use |
| `test/`, `test_api/` | Tests for the app and for the server |

## Turn on each feature

Add these in Vercel under **Settings > Environment Variables**, then redeploy: a running site does
not see new values. Never put a key in this repo.

| Name | Turns on | Where it comes from |
| --- | --- | --- |
| `DATABASE_URL` | Accounts, saved favorites, orders | Vercel **Storage** > Neon adds it for you |
| `RESEND_API_KEY` | Order emails | [resend.com](https://resend.com) > API Keys |
| `ORDER_EMAIL` | Order emails | The address that receives orders |
| `BAZIK_USER_ID`, `BAZIK_SECRET_KEY` | MonCash | [bazik.io](https://bazik.io) dashboard |
| `BAZIK_WEBHOOK_SECRET` | Checks that payment messages come from Bazik | Bazik > Developers > Credentials |
| `USD_HTG_RATE` | MonCash | Gourdes for one US dollar. Update it when the rate moves |
| `ORDER_FROM_EMAIL` | Your own sender address (optional) | Needs a domain verified in Resend |

Until a domain is verified, Resend only delivers to the address that owns the Resend account, so
`ORDER_EMAIL` must be that address. With no keys at all the shop still works: orders go out on WhatsApp.

An order is marked paid only when the server asks Bazik and Bazik says so. Payments made with Bazik
sandbox keys show `[TÈS]` in the email.

## Publish a change

1. Make the change on a branch and push it. GitHub runs the tests and Vercel builds a private preview.
2. Merge it into `main`. Vercel builds again and replaces the live site in about three minutes.
3. If something is wrong, open **Deployments** in Vercel and use **Instant Rollback**.

## Run it on your computer

Needs Flutter 3.38 or newer, Node.js 22 or newer, and a Postgres database.

```sh
flutter pub get && flutter build web
npm install
DATABASE_URL=postgres://... npm run dev    # http://localhost:8080
```

Tests: `flutter test`, and `DATABASE_URL=postgres://... npm test`. The second one empties its
database, so give it a throwaway one.

## Not there yet

- Customers cannot reset a forgotten password. That needs email to customers, so a verified domain.
- Orders are read in the email or in the database. There is no admin page.
