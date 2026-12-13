/**
 * Absolute Computer - Blocker Firewall
 * Cloudflare Worker: menyajikan script PowerShell dengan URL pendek.
 *
 * Contoh hasil:
 *   https://blok.absolutecomputer.com/sap2000  -> dist/sap2000.ps1
 *   https://blok.absolutecomputer.com/etabs    -> dist/etabs.ps1
 *   https://blok.absolutecomputer.com/unblock  -> dist/unblock.ps1
 *
 * Semua respons selalu text/plain supaya aman untuk `irm ... | iex`.
 */

const OWNER = 'Petruk-code';
const REPO = 'absolute-blocker';
const BRANCH = 'main';
const RAW_BASE = `https://raw.githubusercontent.com/${OWNER}/${REPO}/${BRANCH}/dist/`;

const ROUTES = {
  'sap2000': 'sap2000.ps1',
  's': 'sap2000.ps1',
  'sap2000.ps1': 'sap2000.ps1',
  'etabs': 'etabs.ps1',
  'e': 'etabs.ps1',
  'etabs.ps1': 'etabs.ps1',
  'unblock': 'unblock.ps1',
  'u': 'unblock.ps1',
  'unblock.ps1': 'unblock.ps1',
};

const HELP = `Absolute Computer - Blocker Firewall

  /sap2000   blokir CSI SAP2000   (alias: /s)
  /etabs     blokir CSI ETABS     (alias: /e)
  /unblock   hapus semua blokir   (alias: /u)

Contoh:

  irm https://blok.absolutecomputer.com/sap2000 | iex
  irm https://blok.absolutecomputer.com/etabs   | iex
  irm https://blok.absolutecomputer.com/unblock | iex
`;

function text(body, status = 200) {
  return new Response(body, {
    status,
    headers: {
      'content-type': 'text/plain; charset=utf-8',
      'cache-control': 'public, max-age=300',
      'x-content-type-options': 'nosniff',
    },
  });
}

export default {
  async fetch(request) {
    const url = new URL(request.url);
    const key = decodeURIComponent(url.pathname).replace(/^\/+|\/+$/g, '').toLowerCase();

    if (key === '') {
      return text(HELP);
    }

    const file = ROUTES[key];
    if (!file) {
      return text(`404 - tidak ada di sini: /${key}\n\n${HELP}`, 404);
    }

    let upstream;
    try {
      upstream = await fetch(RAW_BASE + file, {
        cf: { cacheTtl: 300, cacheEverything: true },
      });
    } catch (err) {
      return text(`502 - gagal mengambil script: ${err.message}`, 502);
    }

    if (!upstream.ok) {
      return text(`502 - GitHub mengembalikan ${upstream.status} untuk ${file}`, 502);
    }

    return text(await upstream.text());
  },
};
