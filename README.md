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

## Still a demo

Accounts, carts and orders live in memory and disappear on restart. Checkout takes no payment and
sends nothing to a seller. Replace the sample login in `app_state.dart` with a real backend before
going public.
