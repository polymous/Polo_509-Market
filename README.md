# Polo_509-Market

Rad orijinal epi resan pou tout moun! A Flutter shop for sneakers and jerseys, in Haitian Creole.

## Run it

Needs Flutter 3.38 or newer.

```sh
flutter pub get
flutter run -d chrome
```

Only the web project is in this repo. For phones, generate the native folders once with
`flutter create --platforms=android,ios .`

## Where things are

| Path | What it holds |
| --- | --- |
| `lib/data/products.dart` | The product list: names, prices, photos |
| `lib/state/app_state.dart` | Account, cart, favorites, orders, theme |
| `lib/screens/` | One file per screen |
| `lib/theme.dart` | Colors, fonts, button styles |
| `test/` | `flutter test` |

## Put it online with Vercel

1. Sign in at [vercel.com/new](https://vercel.com/new) with GitHub and import this repo.
2. Leave every setting as it is and press **Deploy**.

`vercel.json` runs `tool/vercel_build.sh`, which downloads Flutter and builds the site. After that,
every push to `main` updates the live site.

## Still a demo

Accounts, carts and orders live in memory and disappear on restart. Checkout takes no payment and
sends nothing to a seller. Accounts need a real backend (see `app_state.dart`)
before you take real customers.
