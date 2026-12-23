import 'package:url_launcher/url_launcher.dart';

import '../models/order.dart';

/// The shop's WhatsApp number, with the country code.
const shopWhatsApp = '50939212951';
const shopWhatsAppLabel = '+509 3921 2951';

/// Opens a page outside the app. Tests replace this.
Future<void> Function(Uri uri, {bool sameTab}) openLink = _launch;

Future<void> _launch(Uri uri, {bool sameTab = false}) =>
    launchUrl(uri, webOnlyWindowName: sameTab ? '_self' : '_blank');

Future<void> openWhatsApp([String text = 'Bonjou Polo_509 Market!']) =>
    openLink(Uri.https('wa.me', '/$shopWhatsApp', {'text': text}));

/// The order written out, ready for the customer to send.
String orderMessage(Order order) => [
  'Bonjou Polo_509 Market!',
  order.number == null ? 'Men kòmand mwen:' : 'Men kòmand #${order.number}:',
  '',
  for (final item in order.items)
    '${item.quantity} × ${item.name}, gwosè ${item.size}: \$${item.total}',
  'Total: \$${order.total}',
  if (order.status == OrderStatus.paid) 'Mwen peye deja ak MonCash.',
  '',
  'Non: ${order.name}',
  'Telefòn: ${order.phone}',
  'Adrès: ${order.address}',
].join('\n');
