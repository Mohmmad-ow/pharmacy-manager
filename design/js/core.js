/* Core: state, theme, i18n, formatting, router, overlays, event delegation. */
window.PM = window.PM || {};
(() => {
  const STORE = 'pm-design-prefs-v1';
  const defaults = {
    lang: 'ar', digits: 'arabic', mode: 'light', accent: '#0d9488', radius: 12, density: 1, textScale: 1,
    roles: true, demo: false, activated: true, setupDone: true, printer: 58, userId: 'u1', sidebar: true,
  };
  const saved = (() => { try { return JSON.parse(localStorage.getItem(STORE)) || {}; } catch { return {}; } })();
  PM.prefs = { ...defaults, ...saved };
  PM.savePrefs = () => localStorage.setItem(STORE, JSON.stringify(PM.prefs));
  PM.state = { cart: [], payment: 'cash', customer: null, discount: 0, search: '', cat: 'all', ui: {} };

  PM.ACCENTS = ['#0d9488', '#0e7490', '#2563eb', '#4f46e5', '#7c3aed', '#c026d3', '#db2777', '#e11d48', '#ea580c', '#ca8a04', '#16a34a', '#059669', '#475569', '#1f2937', '#9a3412', '#0f766e'];

  /* ---------- Theme ---------- */
  PM.applyTheme = () => {
    const p = PM.prefs, r = document.documentElement;
    const sysDark = matchMedia('(prefers-color-scheme: dark)').matches;
    r.dataset.mode = p.mode === 'system' ? (sysDark ? 'dark' : 'light') : p.mode;
    r.style.setProperty('--accent', p.accent);
    r.style.setProperty('--radius', p.radius + 'px');
    r.style.setProperty('--density', p.density);
    r.style.setProperty('--text-scale', p.textScale);
    r.lang = p.lang;
    r.dir = p.lang === 'ar' ? 'rtl' : 'ltr';
    // readable text on very light accents
    const hex = p.accent.replace('#', ''), [R, G, Bv] = [0, 2, 4].map((i) => parseInt(hex.substr(i, 2), 16));
    const lum = (0.299 * R + 0.587 * G + 0.114 * Bv) / 255;
    r.style.setProperty('--on-accent', lum > 0.68 ? '#111' : '#fff');
  };
  matchMedia('(prefers-color-scheme: dark)').addEventListener('change', () => PM.prefs.mode === 'system' && PM.applyTheme());

  /* ---------- i18n ---------- */
  PM.t = (key, vars) => {
    const e = PM.L[key];
    let s = e ? e[PM.prefs.lang === 'ar' ? 1 : 0] : (console.warn('missing i18n key', key), key);
    if (vars) for (const k in vars) s = s.split('{' + k + '}').join(typeof vars[k] === 'number' ? PM.n(vars[k]) : vars[k]);
    return s;
  };
  PM.nm = (o) => (o ? (PM.prefs.lang === 'ar' ? o.ar : o.en) : '');
  PM.isAr = () => PM.prefs.lang === 'ar';

  /* ---------- Numbers, money, dates ---------- */
  const AR = '٠١٢٣٤٥٦٧٨٩';
  PM.digits = (s) => (PM.prefs.digits === 'arabic' ? String(s).replace(/[0-9]/g, (d) => AR[d]).replace(/,/g, '٬').replace(/\./g, '٫').replace(/%/g, '٪') : String(s));
  PM.n = (x, frac = 0) => PM.digits(Number(x).toLocaleString('en-US', { minimumFractionDigits: frac, maximumFractionDigits: frac }));
  PM.money = (x, { sign = false, plain = false } = {}) => {
    const v = PM.n(Math.abs(x)), s = (sign && x > 0 ? '+' : '') + (x < 0 ? '−' : '');
    const txt = PM.isAr() ? `${s}${v} د.ع` : `${s}${v} IQD`;
    return plain ? txt : `<span class="num nowrap">${txt}</span>`;
  };
  PM.usd = (cents) => `<span class="num nowrap ltr">$${PM.n(cents / 100, 2)}</span>`;
  PM.rate = (x100) => PM.n(x100 / 100, 2);
  PM.date = (iso, opt = { day: 'numeric', month: 'short', year: 'numeric' }) => {
    const d = new Date(iso.length <= 10 ? iso + 'T12:00:00' : iso.replace(' ', 'T'));
    return PM.digits(new Intl.DateTimeFormat(PM.isAr() ? 'ar-IQ-u-nu-latn' : 'en-GB', opt).format(d));
  };
  PM.dateTime = (s) => PM.date(s.slice(0, 10)) + ' · ' + PM.digits(s.slice(11, 16));
  PM.daysUntil = (iso) => Math.round((new Date(iso + 'T12:00:00') - new Date(PM.data.day(0) + 'T12:00:00')) / 864e5);
  PM.esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

  /* ---------- Domain helpers ---------- */
  PM.med = (id) => PM.data.medicines.find((m) => m.id === id);
  PM.sup = (id) => PM.data.suppliers.find((s) => s.id === id);
  PM.cust = (id) => PM.data.customers.find((c) => c.id === id);
  PM.user = (id) => PM.data.users.find((u) => u.id === id);
  PM.me = () => PM.user(PM.prefs.userId) || PM.data.users[0];
  PM.isOwner = () => !PM.prefs.roles || PM.me().role === 'owner';
  PM.unitName = (n, qty = 1) => PM.t('unit.' + n + (qty === 1 ? '' : '.pl'));
  PM.formName = (f) => PM.t('form.' + f);
  PM.medTitle = (m) => `${PM.isAr() ? m.ar : m.en}`;
  PM.medSub = (m) => `${m.sci} · ${m.strength} · ${PM.formName(m.form)}`;
  PM.stockText = (m) => {
    const big = m.units[0];
    if (m.stock === 0) return PM.t('stock.out');
    if (big.per > 1) {
      const b = Math.floor(m.stock / big.per), r = m.stock % big.per;
      return r ? PM.t('stock.boxesPlus', { b, unit: PM.unitName(big.n, b), r, base: PM.formName(m.form) }) : `${PM.n(b)} ${PM.unitName(big.n, b)}`;
    }
    return `${PM.n(m.stock)} ${PM.unitName('unit', m.stock)}`;
  };
  PM.stockLevel = (m) => (m.stock === 0 ? 'danger' : m.stock < m.min ? 'warning' : 'success');
  PM.alternatives = (m) => PM.data.medicines.filter((x) => x.id !== m.id && x.sci === m.sci && x.strength === m.strength && x.form === m.form);
  PM.nearestBatch = (m) => m.batches.filter((b) => b.qty > 0 && PM.daysUntil(b.exp) >= 0).sort((a, b) => a.exp.localeCompare(b.exp))[0];
  PM.expBadge = (iso) => {
    const d = PM.daysUntil(iso);
    const cls = d < 0 ? 'danger' : d <= 30 ? 'danger' : d <= 90 ? 'warning' : 'success';
    const txt = d < 0 ? PM.t('exp.expired') : d <= 90 ? PM.t('exp.inDays', { d }) : PM.date(iso, { month: 'short', year: 'numeric' });
    return `<span class="badge ${cls}">${txt}</span>`;
  };
  // Arabic-aware fuzzy match
  PM.norm = (s) => String(s).toLowerCase().replace(/[أإآ]/g, 'ا').replace(/ة/g, 'ه').replace(/ى/g, 'ي').replace(/[\u064B-\u0652]/g, '').replace(/\s+/g, ' ').trim();
  PM.matches = (m, q) => { const n = PM.norm(q); return !n || [m.en, m.ar, m.sci, m.barcode].some((v) => PM.norm(v).includes(n)); };

  /* ---------- Routing ---------- */
  PM.screens = {};
  PM.go = (route) => { location.hash = '#/' + route; };
  PM.route = () => (location.hash.replace(/^#\/?/, '') || 'dashboard').split('?')[0];
  PM.routeArg = () => new URLSearchParams(location.hash.split('?')[1] || '');

  PM.render = () => {
    PM.applyTheme();
    const app = document.getElementById('app');
    let r = PM.route();
    if (!PM.prefs.activated && !['activate', 'setup', 'demo'].includes(r) && !PM.prefs.demo) r = 'activate';
    const scr = PM.screens[r] || PM.screens.dashboard;
    document.title = `${PM.t(scr.title)} · ${PM.t('app.name')}`;
    if (scr.bare) app.innerHTML = scr.render();
    else app.innerHTML = PM.shell(r, scr);
    scr.mount && scr.mount(app);
    PM.updateCheckmarks && PM.updateCheckmarks();
  };
  // Re-render only part of the page (keeps focus in inputs)
  PM.part = (id, html) => { const el = document.getElementById(id); if (el) el.innerHTML = html; };

  /* ---------- Overlays ---------- */
  const layer = () => document.getElementById('layer');
  let stack = [];
  const push = (html, onClose) => {
    const wrap = document.createElement('div');
    wrap.innerHTML = html;
    const node = wrap.firstElementChild;
    layer().appendChild(node);
    stack.push({ node, onClose });
    node.addEventListener('mousedown', (e) => { if (e.target === node) PM.close(); });
    const f = node.querySelector('[autofocus]') || node.querySelector('input,select,textarea,button.primary');
    setTimeout(() => f && f.focus(), 30);
    return node;
  };
  PM.close = () => { const top = stack.pop(); if (top) { top.node.remove(); top.onClose && top.onClose(); } };
  PM.closeAll = () => { while (stack.length) PM.close(); };
  PM.modal = ({ title, body, foot = '', size = '', icon = '', iconKind = 'accent', onClose }) => push(`
    <div class="overlay" role="dialog" aria-modal="true">
      <div class="modal ${size}">
        <div class="modal-head">${icon ? `<div class="modal-icon ${iconKind}">${PM.icon(icon, 'lg')}</div>` : ''}<h3>${title}</h3>
          <button class="btn ghost icon sm" data-act="close" aria-label="${PM.t('common.close')}">${PM.icon('x')}</button></div>
        <div class="modal-body">${body}</div>
        ${foot ? `<div class="modal-foot">${foot}</div>` : ''}
      </div></div>`, onClose);
  PM.drawer = ({ title, sub = '', body, foot = '', wide = false, onClose }) => push(`
    <div class="overlay drawer-overlay" role="dialog" aria-modal="true">
      <aside class="drawer ${wide ? 'wide' : ''}">
        <div class="drawer-head"><div class="grow"><h3>${title}</h3>${sub ? `<div class="sm muted">${sub}</div>` : ''}</div>
          <button class="btn ghost icon" data-act="close" aria-label="${PM.t('common.close')}">${PM.icon('x')}</button></div>
        <div class="drawer-body">${body}</div>
        ${foot ? `<div class="drawer-foot">${foot}</div>` : ''}
      </aside></div>`, onClose);
  PM.confirm = ({ title, text, ok, danger = false, icon = danger ? 'alert' : 'info', onOk }) => {
    PM._onOk = onOk;
    PM.modal({ title, icon, iconKind: danger ? 'danger' : 'accent', size: 'narrow', body: `<p class="muted">${text}</p>`,
      foot: `<button class="btn secondary" data-act="close">${PM.t('common.cancel')}</button>
             <button class="btn ${danger ? 'danger' : 'primary'}" data-act="confirm-ok">${ok}</button>` });
  };
  PM.toast = (msg, kind = 'ok') => {
    const t = document.createElement('div');
    t.className = 'toast ' + kind;
    t.innerHTML = PM.icon(kind === 'ok' ? 'checkCircle' : kind === 'warn' ? 'alert' : 'x') + `<span>${msg}</span>`;
    document.getElementById('toasts').appendChild(t);
    setTimeout(() => { t.classList.add('out'); setTimeout(() => t.remove(), 300); }, 2800);
  };

  /* ---------- Event delegation ---------- */
  PM.act = {
    close: () => PM.close(),
    'confirm-ok': () => { const f = PM._onOk; PM.close(); f && f(); },
    go: (el) => { PM.closeAll(); PM.go(el.dataset.to); },
    toast: (el) => PM.toast(el.dataset.msg || PM.t('common.done'), el.dataset.kind || 'ok'),
  };
  PM.on = { input: {}, change: {} };
  document.addEventListener('click', (e) => {
    const el = e.target.closest('[data-act]');
    if (!el || el.hasAttribute('disabled')) return;
    const fn = PM.act[el.dataset.act];
    if (fn) { e.preventDefault(); fn(el, e); } else console.warn('no action', el.dataset.act);
  });
  ['input', 'change'].forEach((type) => document.addEventListener(type, (e) => {
    const el = e.target.closest(`[data-${type}]`);
    if (!el) return;
    const fn = PM.on[type][el.dataset[type]];
    fn && fn(el, e);
  }));
  document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape' && stack.length) { PM.close(); return; }
    PM.keys && PM.keys(e);
  });
  window.addEventListener('hashchange', () => { PM.closeAll(); PM.render(); window.scrollTo(0, 0); });
})();
