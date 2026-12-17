// Landora email templates. Plain functions from the email's context to a
// subject, HTML and text body. Every value from the database is escaped.
//
// Layout follows the app's design tokens (lib/core/theme/app_colors.dart):
// forest green, a gold accent, warm off-white. Table-based HTML with inline
// styles, since most email clients ignore <style> and web fonts.

export type Category = 'account' | 'messages' | 'inspections' | 'listings' | 'billing';

export interface EmailContext {
  id: string;
  user_id: string;
  kind: 'welcome' | 'notification';
  category: Category;
  email: string | null;
  suspended: boolean;
  name: string;
  role: 'customer' | 'agent' | 'admin';
  enabled: boolean;
  notification: { type: string; title: string; body: string; route: string | null } | null;
  chat: { unread: number; latest: string | null; from: string | null; property_title: string | null } | null;
}

export interface Links {
  /** Public web app address, e.g. https://landora.ng (no trailing slash). */
  site: string | null;
  /** Unsubscribe page for this email's category, if it can be turned off. */
  unsubscribe: string | null;
  /** Public https URL of a square logo image shown in the header, if any. */
  logo: string | null;
}

export interface Rendered {
  subject: string;
  html: string;
  text: string;
}

const COLORS = {
  primary: '#174B3A',
  gold: '#C5A46D',
  background: '#F8F8F5',
  surface: '#FFFFFF',
  text: '#202522',
  muted: '#747B76',
  border: '#E7EAE6',
  tint: '#E6F0E9',
};

const FONT = "'Poppins', 'Segoe UI', Arial, Helvetica, sans-serif";

/** What each category is called in the footer: "Stop … emails". */
export const CATEGORY_LABELS: Record<Category, string> = {
  account: 'account',
  messages: 'message',
  inspections: 'inspection',
  listings: 'listing and verification',
  billing: 'billing',
};

export function escapeHtml(value: string): string {
  return value
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

/** Same rule as the notifications.route check in the database. */
const SAFE_ROUTE = /^\/[A-Za-z0-9/_?=&.-]*$/;

export function appLink(site: string | null, route: string | null | undefined): string | null {
  if (!site || !route || !SAFE_ROUTE.test(route) || route.startsWith('//')) return null;
  return `${site}${route}`;
}

function firstName(name: string): string {
  return name.trim().split(/\s+/)[0] ?? '';
}

interface Body {
  subject: string;
  /** Inbox preview line. */
  preheader: string;
  heading: string;
  paragraphs: string[];
  bullets?: string[];
  quote?: { from: string; text: string };
  button?: { label: string; href: string | null };
  note?: string;
}

function render(body: Body, ctx: EmailContext, links: Links): Rendered {
  const p = (text: string) =>
    `<p style="margin:0 0 16px;font:400 15px/1.6 ${FONT};color:${COLORS.text}">${escapeHtml(text)}</p>`;

  const bullets = body.bullets?.length
    ? `<table role="presentation" cellpadding="0" cellspacing="0" style="margin:0 0 20px">${body.bullets
      .map(
        (b) =>
          `<tr><td valign="top" style="padding:0 10px 10px 0;font:600 15px/1.6 ${FONT};color:${COLORS.gold}">&#8226;</td>` +
          `<td style="padding:0 0 10px;font:400 15px/1.6 ${FONT};color:${COLORS.text}">${escapeHtml(b)}</td></tr>`,
      )
      .join('')}</table>`
    : '';

  const quote = body.quote
    ? `<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="margin:0 0 24px">
        <tr><td style="background:${COLORS.tint};border-left:3px solid ${COLORS.primary};border-radius:8px;padding:14px 16px">
          <div style="font:600 13px/1.4 ${FONT};color:${COLORS.primary};margin:0 0 4px">${escapeHtml(body.quote.from)}</div>
          <div style="font:400 15px/1.6 ${FONT};color:${COLORS.text};white-space:pre-line">${escapeHtml(body.quote.text)}</div>
        </td></tr></table>`
    : '';

  const href = body.button?.href;
  const button = body.button && href
    ? `<table role="presentation" cellpadding="0" cellspacing="0" style="margin:8px 0 24px"><tr>
        <td style="background:${COLORS.primary};border-radius:12px">
          <a href="${escapeHtml(href)}" style="display:inline-block;padding:13px 24px;font:600 15px/1 ${FONT};color:#FFFFFF;text-decoration:none">${escapeHtml(body.button.label)}</a>
        </td></tr></table>`
    : '';

  const note = body.note
    ? `<p style="margin:0;font:400 13px/1.6 ${FONT};color:${COLORS.muted}">${escapeHtml(body.note)}</p>`
    : '';

  // Wordmark, with the logo before it when there is one. If the mail app
  // blocks images, the wordmark still reads correctly, so the alt is empty.
  const wordmark =
    `<span style="font:600 22px/1 ${FONT};color:${COLORS.primary};letter-spacing:0.2px">` +
    `Landora<span style="color:${COLORS.gold}">.</span></span>`;
  const header = links.logo
    ? `<table role="presentation" cellpadding="0" cellspacing="0"><tr>
        <td style="padding:0 10px 0 0;vertical-align:middle"><img src="${escapeHtml(links.logo)}" width="36" height="36" alt="" style="display:block;width:36px;height:36px;border:0;border-radius:9px"></td>
        <td style="vertical-align:middle">${wordmark}</td>
      </tr></table>`
    : wordmark;

  const settings = appLink(links.site, '/account/settings');
  const footerLinks = [
    settings ? `<a href="${escapeHtml(settings)}" style="color:${COLORS.muted}">Email settings</a>` : '',
    links.unsubscribe
      ? `<a href="${escapeHtml(links.unsubscribe)}" style="color:${COLORS.muted}">Stop ${escapeHtml(CATEGORY_LABELS[ctx.category])} emails</a>`
      : '',
  ].filter(Boolean).join(' &nbsp;·&nbsp; ');

  const html = `<!DOCTYPE html>
<html lang="en"><head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="color-scheme" content="light"><title>${escapeHtml(body.subject)}</title>
</head>
<body style="margin:0;padding:0;background:${COLORS.background}">
<div style="display:none;max-height:0;overflow:hidden;opacity:0">${escapeHtml(body.preheader)}</div>
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:${COLORS.background}">
<tr><td align="center" style="padding:28px 12px">
  <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:560px">
    <tr><td style="padding:0 4px 18px">${header}</td></tr>
    <tr><td style="background:${COLORS.surface};border:1px solid ${COLORS.border};border-top:4px solid ${COLORS.gold};border-radius:16px;padding:32px 28px">
      <h1 style="margin:0 0 16px;font:600 22px/1.3 ${FONT};color:${COLORS.text}">${escapeHtml(body.heading)}</h1>
      ${body.paragraphs.map(p).join('\n')}
      ${bullets}${quote}${button}${note}
    </td></tr>
    <tr><td style="padding:20px 8px 0;font:400 12px/1.6 ${FONT};color:${COLORS.muted};text-align:center">
      Landora · Find a place you'll love to call home.<br>
      ${footerLinks}
    </td></tr>
  </table>
</td></tr>
</table>
</body></html>`;

  const text = [
    body.heading,
    '',
    ...body.paragraphs.flatMap((t) => [t, '']),
    ...(body.bullets?.length ? [...body.bullets.map((b) => `• ${b}`), ''] : []),
    ...(body.quote ? [`${body.quote.from}:`, `"${body.quote.text}"`, ''] : []),
    ...(body.button && href ? [`${body.button.label}: ${href}`, ''] : []),
    ...(body.note ? [body.note, ''] : []),
    '—',
    'Landora · Find a place you\'ll love to call home.',
    ...(settings ? [`Email settings: ${settings}`] : []),
    ...(links.unsubscribe ? [`Stop ${CATEGORY_LABELS[ctx.category]} emails: ${links.unsubscribe}`] : []),
  ].join('\n');

  return { subject: body.subject, html, text };
}

export function renderWelcome(ctx: EmailContext, links: Links): Rendered {
  const first = firstName(ctx.name);
  const hello = first ? `Welcome to Landora, ${first}` : 'Welcome to Landora';
  if (ctx.role === 'agent') {
    return render({
      subject: hello,
      preheader: 'Get verified, publish your first listing and start meeting clients.',
      heading: hello,
      paragraphs: [
        'Thanks for joining Landora as an agent. Here’s how to get your first clients:',
      ],
      bullets: [
        'Apply for verification with your passport photograph, a government ID and proof of address. Verified agents rank higher in search.',
        'Publish your first listing with at least three good photos. Our team reviews every listing before it goes live.',
        'Reply to messages and manage inspection requests from your dashboard.',
      ],
      button: { label: 'Open your dashboard', href: appLink(links.site, '/agent') },
      note: 'Questions? Visit the help centre in the app.',
    }, ctx, links);
  }
  return render({
    subject: hello,
    preheader: 'Find homes, land and commercial spaces across Nigeria.',
    heading: hello,
    paragraphs: ['Find a place you’ll love to call home. Here’s how to get started:'],
    bullets: [
      'Explore houses, apartments, land and commercial spaces in every state.',
      'Save the places you love and chat with agents in real time.',
      'Book an inspection and follow it in the app, from request to done.',
    ],
    button: { label: 'Start exploring', href: appLink(links.site, '/properties') },
    note: 'Stay safe: never pay for a property before you’ve inspected it in person.',
  }, ctx, links);
}

/** Button label for a notification's in-app link. */
function actionLabel(route: string | null): string {
  if (!route) return 'Open Landora';
  if (route.startsWith('/chat/')) return 'Reply';
  if (route.startsWith('/agent/listings')) return 'View your listings';
  if (route.startsWith('/agent/verification')) return 'Open verification';
  if (route.includes('/inspections')) return 'View inspections';
  if (route.startsWith('/agent/promotions')) return 'View promotions';
  if (route.startsWith('/account/adverts')) return 'View your adverts';
  return 'Open Landora';
}

export function renderNotification(ctx: EmailContext, links: Links): Rendered {
  const n = ctx.notification!;

  if (ctx.category === 'messages' && ctx.chat) {
    const from = ctx.chat.from?.trim() || 'a Landora user';
    const count = ctx.chat.unread;
    const about = ctx.chat.property_title ? ` about “${ctx.chat.property_title}”` : '';
    const latest = ctx.chat.latest?.trim() || '📷 Photo';
    return render({
      subject: `New message from ${from}`,
      preheader: latest.slice(0, 120),
      heading: `New message from ${from}`,
      paragraphs: [
        count > 1
          ? `You have ${count} unread messages${about}.`
          : `You have an unread message${about}.`,
      ],
      quote: { from, text: latest.slice(0, 600) },
      button: { label: 'Reply', href: appLink(links.site, n.route) },
      note: 'For your safety, keep the conversation on Landora and never pay before you’ve inspected the property.',
    }, ctx, links);
  }

  const route = n.route;
  const href = appLink(links.site, route) ?? (ctx.category === 'account' ? appLink(links.site, '/contact') : null);
  return render({
    subject: n.title,
    preheader: n.body ? n.body.slice(0, 120) : n.title,
    heading: n.title,
    paragraphs: n.body ? [n.body] : [],
    button: {
      label: route ? actionLabel(route) : ctx.category === 'account' ? 'Contact support' : 'Open Landora',
      href,
    },
  }, ctx, links);
}
