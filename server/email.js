// Order emails to the shop owner through Resend: https://resend.com/docs
export const hasEmail = () => Boolean(process.env.RESEND_API_KEY && process.env.ORDER_EMAIL);

const escape = (value) =>
  String(value).replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);

const paymentText = (order) =>
  order.payment === 'moncash'
    ? `PEYE ak MonCash: ${order.total_htg} HTG (Bazik ${order.bazik_order_id})`
    : 'POKO PEYE. Ranje peman ak livrezon ak kliyan an sou WhatsApp.';

export async function sendOrderEmail(order, customerEmail) {
  const test = order.bazik_order_id?.includes('_sandbox_') ? '[TÈS] ' : '';
  const digits = order.phone.replace(/\D/g, '');
  const whatsapp = `https://wa.me/${digits.length === 8 ? `509${digits}` : digits}`;
  const lines = order.items.map(
    (item) => `${item.quantity} × ${item.name}, gwosè ${item.size}: $${item.price * item.quantity}`,
  );
  const details = [
    ['Non', order.name],
    ['Telefòn', order.phone],
    ['Adrès', order.address],
    ...(customerEmail ? [['Imèl', customerEmail]] : []),
  ];
  const text = [
    `${test}Kòmand #${order.id}`,
    paymentText(order),
    '',
    ...lines,
    `Total: $${order.total_usd}`,
    '',
    ...details.map(([label, value]) => `${label}: ${value}`),
    '',
    `Ekri kliyan an: ${whatsapp}`,
  ].join('\n');
  const html = `<div style="font:16px/1.5 sans-serif;color:#111;max-width:520px">
<h2 style="margin:0 0 4px">${test}Kòmand #${order.id}</h2>
<p style="margin:0 0 20px"><b>${escape(paymentText(order))}</b></p>
${lines.map((line) => `<div>${escape(line)}</div>`).join('\n')}
<p style="font-size:20px"><b>Total: $${order.total_usd}</b></p>
${details.map(([label, value]) => `<div>${label}: ${escape(value)}</div>`).join('\n')}
<p style="margin-top:24px"><a href="${whatsapp}">Ekri kliyan an sou WhatsApp</a></p>
</div>`;

  const response = await fetch(`${process.env.RESEND_API_URL || 'https://api.resend.com'}/emails`, {
    method: 'POST',
    headers: {
      authorization: `Bearer ${process.env.RESEND_API_KEY}`,
      'content-type': 'application/json',
      // Sending the same order twice delivers one email.
      'idempotency-key': `order-${order.token}`,
    },
    body: JSON.stringify({
      from: process.env.ORDER_FROM_EMAIL || 'Polo_509 Market <onboarding@resend.dev>',
      to: [process.env.ORDER_EMAIL],
      subject: `${test}Kòmand #${order.id}: $${order.total_usd}, ${order.name}`.replace(/\s+/g, ' '),
      text,
      html,
      ...(customerEmail && { reply_to: customerEmail }),
    }),
    signal: AbortSignal.timeout(8_000),
  });
  if (!response.ok) {
    throw new Error(`Resend answered ${response.status}: ${(await response.text()).slice(0, 300)}`);
  }
}
