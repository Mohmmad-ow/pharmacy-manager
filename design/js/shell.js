/* App shell: sidebar, top bar, theme & language panel, prototype screen jumper. */
(() => {
  const I = PM.icon, t = PM.t;

  PM.NAV = [
    { sec: 'nav.sec.counter' },
    { r: 'dashboard', i: 'home', k: 'nav.dashboard' },
    { r: 'pos', i: 'cart', k: 'nav.pos', kbd: 'F2' },
    { r: 'sales', i: 'receipt', k: 'nav.sales' },
    { sec: 'nav.sec.stock' },
    { r: 'stock', i: 'pill', k: 'nav.stock' },
    { r: 'receive', i: 'truck', k: 'nav.receive', extra: true },
    { r: 'expiry', i: 'calendar', k: 'nav.expiry', badge: () => PM.counts().expiring, badgeKind: 'warning', extra: true },
    { r: 'reorder', i: 'list', k: 'nav.reorder', badge: () => PM.counts().low, badgeKind: 'danger', extra: true },
    { r: 'pricing', i: 'dollar', k: 'nav.pricing', owner: true, extra: true },
    { sec: 'nav.sec.accounts' },
    { r: 'suppliers', i: 'box', k: 'nav.suppliers' },
    { r: 'customers', i: 'users', k: 'nav.customers', extra: true },
    { r: 'close', i: 'wallet', k: 'nav.close', owner: true, extra: true },
    { sec: 'nav.sec.more' },
    { r: 'labels', i: 'label', k: 'nav.labels', extra: true },
    { r: 'library', i: 'book', k: 'nav.library', owner: true, extra: true, badge: () => PM.data.libraryDiffs.length, badgeKind: 'info' },
    { r: 'backup', i: 'archive', k: 'nav.backup', owner: true, extra: true },
    { r: 'users', i: 'shield', k: 'nav.users', owner: true, extra: true },
    { r: 'audit', i: 'history', k: 'nav.audit', owner: true, extra: true },
    { r: 'settings', i: 'settings', k: 'nav.settings', extra: true },
  ];

  PM.counts = () => {
    const meds = PM.data.medicines;
    return {
      expiring: meds.reduce((s, m) => s + m.batches.filter((b) => b.qty > 0 && PM.daysUntil(b.exp) <= 30).length, 0),
      low: meds.filter((m) => m.stock < m.min).length,
    };
  };

  PM.shell = (route, scr) => {
    const me = PM.me();
    const nav = PM.NAV.filter((n) => !n.owner || PM.isOwner()).map((n) => {
      if (n.sec) return `<div class="nav-section">${t(n.sec)}</div>`;
      const b = n.badge ? n.badge() : 0;
      return `<button class="nav-item ${route === n.r ? 'on' : ''} ${n.extra ? 'extra' : ''}" data-act="go" data-to="${n.r}" title="${t(n.k)}">
        ${I(n.i)}<span class="nav-label">${t(n.k)}</span>${b ? `<span class="badge ${n.badgeKind}">${PM.n(b)}</span>` : ''}</button>`;
    }).join('');
    const demo = PM.prefs.demo ? `<div class="demo-banner">${I('play')} ${t('demo.banner')} <button class="btn sm" data-act="exit-demo">${t('demo.exit')}</button></div>` : '';
    return `${demo}<div class="shell">
      <aside class="sidebar">
        <div class="brand"><div class="brand-mark">${I('pill', 'lg')}</div>
          <div class="brand-text"><div class="brand-name">${PM.isAr() ? 'صيدلية النور' : 'Al-Noor Pharmacy'}</div><div class="brand-sub">${t('app.name')}</div></div></div>
        <nav class="nav">${nav}</nav>
        <div class="sidebar-foot">
          <div class="user-card" data-act="switch-user" title="${t('user.switch')}">
            <div class="avatar">${PM.isAr() ? me.initials : me.initialsEn}</div>
            <div class="user-meta grow"><div class="bold ellipsis">${PM.nm(me)}</div><div class="xs faint">${PM.prefs.roles ? t('role.' + me.role) : t('role.single')}</div></div>
            <span class="user-meta faint">${I('swap')}</span>
          </div>
        </div>
      </aside>
      <main class="main">
        <header class="topbar">
          <div class="grow"><h1>${t(scr.title)}</h1></div>
          <span class="status-pill hide-sm" title="${t('top.offlineHint')}"><span class="dot" style="color:var(--text-3)"></span>${I('wifiOff')} ${t('top.offline')}</span>
          <span class="status-pill hide-sm" title="${t('top.backupHint')}"><span class="dot" style="color:var(--success)"></span>${t('top.backup', { t: PM.digits('22:05') })}</span>
          <span class="status-pill hide-sm ltr">${I('dollar')} ${PM.rate(PM.data.rate)}</span>
          <button class="btn ghost icon" data-act="toggle-lang" title="${t('top.lang')}"><span class="bold sm">${PM.isAr() ? 'EN' : 'ع'}</span></button>
          <button class="btn ghost icon" data-act="toggle-mode" title="${t('top.mode')}">${I(document.documentElement.dataset.mode === 'dark' ? 'sun' : 'moon')}</button>
          <button class="btn ghost icon" data-act="theme-panel" title="${t('theme.title')}">${I('palette')}</button>
          <button class="btn ghost icon" data-act="notifications" title="${t('top.alerts')}">${I('bell')}</button>
        </header>
        ${scr.full ? scr.render() : `<div class="page">${scr.render()}</div>`}
      </main>
    </div>`;
  };

  /* ---------- Top-bar actions ---------- */
  Object.assign(PM.act, {
    'toggle-lang': () => { PM.prefs.lang = PM.isAr() ? 'en' : 'ar'; if (PM.prefs.lang === 'en' && PM.prefs.digits === 'arabic') PM.prefs.digits = 'western'; else if (PM.prefs.lang === 'ar') PM.prefs.digits = PM.prefs.digitsAr || 'arabic'; PM.savePrefs(); PM.render(); },
    'toggle-mode': () => { const dark = document.documentElement.dataset.mode === 'dark'; PM.prefs.mode = dark ? 'light' : 'dark'; PM.savePrefs(); PM.render(); },
    'exit-demo': () => { PM.prefs.demo = false; PM.prefs.activated = false; PM.savePrefs(); PM.go('activate'); },
    'switch-user': () => PM.go('login'),
    notifications: () => {
      const c = PM.counts();
      PM.drawer({ title: t('top.alerts'), body: `<div class="list card flat">
        ${notif('calendar', 'warning', t('alerts.expiring', { n: c.expiring }), t('alerts.expiringSub'), 'expiry')}
        ${notif('list', 'danger', t('alerts.low', { n: c.low }), t('alerts.lowSub'), 'reorder')}
        ${notif('book', 'info', t('alerts.library', { n: PM.data.libraryDiffs.length }), t('alerts.librarySub'), 'library')}
        ${notif('archive', 'warning', t('alerts.offDevice'), t('alerts.offDeviceSub'), 'backup')}
        ${notif('users', 'danger', t('alerts.overLimit'), t('alerts.overLimitSub'), 'customers')}
      </div>` });
    },
  });
  const notif = (icon, kind, title, sub, to) => `<div class="list-item clickable" data-act="go" data-to="${to}">
    <div class="modal-icon ${kind}" style="width:40px;height:40px">${I(icon)}</div>
    <div class="grow"><div class="bold">${title}</div><div class="sm muted">${sub}</div></div>${I('chevron', 'flip faint')}</div>`;

  /* ---------- Theme & language panel ---------- */
  const themeBody = () => {
    const p = PM.prefs;
    const seg = (key, opts) => `<div class="seg block">${opts.map(([v, label, icon]) =>
      `<button class="${String(p[key]) === String(v) ? 'on' : ''}" data-act="pref" data-k="${key}" data-v="${v}">${icon ? I(icon) : ''}${label}</button>`).join('')}</div>`;
    return `<div class="theme-panel col gap-6">
      <div class="col gap-3"><div class="label">${t('theme.language')}</div>
        ${seg('lang', [['ar', 'العربية'], ['en', 'English']])}</div>
      <div class="col gap-3"><div class="label">${t('theme.digits')}</div>
        ${seg('digits', [['arabic', '٠١٢٣ ٤٥٦'], ['western', '0123 456']])}</div>
      <div class="col gap-3"><div class="label">${t('theme.mode')}</div>
        ${seg('mode', [['light', t('theme.light'), 'sun'], ['dark', t('theme.dark'), 'moon'], ['system', t('theme.system'), 'monitor']])}</div>
      <div class="col gap-3"><div class="label">${t('theme.accent')}</div>
        <div class="swatches">${PM.ACCENTS.map((c) => `<button class="swatch ${p.accent === c ? 'on' : ''}" style="background:${c}" data-act="pref" data-k="accent" data-v="${c}" aria-label="${c}"></button>`).join('')}</div>
        <div class="row"><input type="color" class="color-input" value="${p.accent}" data-input="accent-custom" aria-label="${t('theme.custom')}"><span class="sm muted">${t('theme.custom')}</span><span class="mono sm faint ltr">${p.accent}</span></div></div>
      <div class="col gap-3"><div class="label">${t('theme.radius')}</div>
        ${seg('radius', [[4, t('theme.sharp')], [8, t('theme.soft')], [12, t('theme.round')], [18, t('theme.rounder')]])}</div>
      <div class="col gap-3"><div class="label">${t('theme.density')}</div>
        ${seg('density', [[0.85, t('theme.compact')], [1, t('theme.comfortable')], [1.15, t('theme.spacious')]])}</div>
      <div class="col gap-3"><div class="label">${t('theme.text')}</div>
        ${seg('textScale', [[0.93, 'A−'], [1, 'A'], [1.2, t('theme.large')], [1.35, t('theme.xlarge')]])}
        <div class="hint xs faint">${t('theme.textHint')}</div></div>
      <div class="col gap-3"><div class="label">${t('theme.preview')}</div>
        <div class="preview-mini">
          <div class="row between"><span class="bold">${PM.isAr() ? 'بنادول ٥٠٠ ملغ' : 'Panadol 500 mg'}</span>${PM.money(3000)}</div>
          <div class="row"><span class="badge success">${t('stock.in')}</span><span class="badge warning">${t('exp.inDays', { d: 54 })}</span></div>
          <div class="row"><button class="btn primary sm">${I('plus')} ${t('pos.add')}</button><button class="btn secondary sm">${t('common.cancel')}</button></div>
        </div></div>
      <hr>
      <div class="col gap-3"><div class="label">${t('theme.screens')}</div>
        <div class="screen-jump">${['activate', 'setup', 'login', 'dashboard', 'pos', 'sales', 'stock', 'receive', 'expiry', 'reorder', 'pricing', 'suppliers', 'customers', 'close', 'labels', 'library', 'backup', 'users', 'audit', 'settings']
          .map((r) => `<button class="btn ghost sm" data-act="jump" data-to="${r}">${I('chevron', 'flip faint')} ${t(PM.screens[r].title)}</button>`).join('')}
          <button class="btn ghost sm" data-act="start-demo">${I('play', 'faint')} ${t('demo.title')}</button>
          <button class="btn ghost sm" data-act="reset-prefs">${I('refresh', 'faint')} ${t('theme.reset')}</button></div></div>
    </div>`;
  };
  const refreshPanel = () => { const b = document.querySelector('.theme-panel'); if (b) b.outerHTML = themeBody(); };
  Object.assign(PM.act, {
    'theme-panel': () => PM.drawer({ title: t('theme.title'), sub: t('theme.sub'), body: themeBody() }),
    pref: (el) => {
      const k = el.dataset.k; let v = el.dataset.v;
      if (['radius', 'density', 'textScale'].includes(k)) v = Number(v);
      PM.prefs[k] = v;
      if (k === 'digits' && PM.isAr()) PM.prefs.digitsAr = v;
      PM.savePrefs();
      // Re-render the page underneath; the drawer lives in #layer and stays open
      PM.render();
      if (document.querySelector('.theme-panel')) {
        refreshPanel();
        document.querySelector('.drawer-head h3').textContent = t('theme.title');
        document.querySelector('.drawer-head .sm').textContent = t('theme.sub');
      }
    },
    jump: (el) => { PM.closeAll(); const r = el.dataset.to; if (['activate', 'setup'].includes(r)) PM.state.ui.forceBare = true; PM.go(r); },
    'reset-prefs': () => { localStorage.removeItem('pm-design-prefs-v1'); location.hash = '#/dashboard'; location.reload(); },
  });
  PM.on.input['accent-custom'] = (el) => { PM.prefs.accent = el.value; PM.savePrefs(); PM.applyTheme(); const m = el.parentElement.querySelector('.mono'); if (m) m.textContent = el.value; document.querySelectorAll('.swatch').forEach((s) => s.classList.remove('on')); };

  /* ---------- Shared building blocks ---------- */
  PM.ui = {
    head: (title, sub, actions = '') => `<div class="page-head"><div><h2>${title}</h2>${sub ? `<p>${sub}</p>` : ''}</div><div class="toolbar">${actions}</div></div>`,
    kpi: (icon, label, value, extra = '', kind = '') => `<div class="card kpi"><div class="kpi-top"><span>${label}</span><span class="kpi-icon" ${kind ? `style="background:var(--${kind}-soft);color:var(--${kind})"` : ''}>${I(icon)}</span></div>
      <div class="kpi-value">${value}</div>${extra ? `<div class="sm muted">${extra}</div>` : ''}</div>`,
    empty: (icon, title, sub, action = '') => `<div class="empty"><div class="empty-icon">${I(icon, 'xl')}</div><h4>${title}</h4><p class="sm">${sub}</p>${action}</div>`,
    search: (id, ph, val = '', evt = '') => `<div class="input-wrap" style="min-width:260px">${I('search')}<input class="input" id="${id}" placeholder="${ph}" value="${PM.esc(val)}" data-input="${evt}"></div>`,
    field: (label, input, hint = '') => `<div class="field"><label>${label}</label>${input}${hint ? `<div class="hint">${hint}</div>` : ''}</div>`,
    seg: (act, opts, cur, extra = '') => `<div class="seg ${extra}">${opts.map(([v, l]) => `<button class="${cur === v ? 'on' : ''}" data-act="${act}" data-v="${v}">${l}</button>`).join('')}</div>`,
    sw: (on, act = 'toast', attrs = '') => `<label class="switch"><input type="checkbox" ${on ? 'checked' : ''} data-act="${act}" ${attrs}><span></span></label>`,
    avatarFor: (o) => `<div class="avatar">${PM.esc((PM.nm(o) || '?').replace(/^(د\. |Dr\. |أم |أبو |Umm |Abu )/, '').slice(0, 1))}</div>`,
  };

  // Simple decorative QR made from a seeded pattern (prototype only)
  PM.fakeQR = (seed = 'pm') => {
    let h = 0; for (const c of seed) h = (h * 31 + c.charCodeAt(0)) >>> 0;
    const rnd = () => ((h = (h * 1103515245 + 12345) >>> 0) / 4294967296);
    const N = 25, cells = [];
    const finder = (x, y) => { for (let i = 0; i < 7; i++) for (let j = 0; j < 7; j++) { const edge = i === 0 || j === 0 || i === 6 || j === 6, core = i >= 2 && i <= 4 && j >= 2 && j <= 4; if (edge || core) cells.push([x + i, y + j]); } };
    finder(0, 0); finder(N - 7, 0); finder(0, N - 7);
    const inFinder = (x, y) => (x < 8 && y < 8) || (x >= N - 8 && y < 8) || (x < 8 && y >= N - 8);
    for (let x = 0; x < N; x++) for (let y = 0; y < N; y++) if (!inFinder(x, y) && rnd() > 0.52) cells.push([x, y]);
    return `<svg viewBox="0 0 ${N} ${N}" shape-rendering="crispEdges">${cells.map(([x, y]) => `<rect x="${x}" y="${y}" width="1" height="1" fill="#111"/>`).join('')}</svg>`;
  };

  // Bar chart
  PM.barChart = (vals, labels, { highlight = -1, compare = null } = {}) => {
    const W = 640, H = 220, P = 28, max = Math.max(...vals, ...(compare || [0])) * 1.1 || 1, bw = (W - P * 2) / vals.length;
    const rtl = PM.isAr();
    const x = (i) => (rtl ? W - P - (i + 1) * bw : P + i * bw);
    let s = `<svg class="chart" viewBox="0 0 ${W} ${H}" preserveAspectRatio="none" role="img">`;
    for (let g = 0; g <= 3; g++) { const y = P / 2 + (H - P * 1.5) * (g / 3); s += `<line class="grid-line" x1="${P}" x2="${W - P}" y1="${y}" y2="${y}"/>`; }
    vals.forEach((v, i) => {
      const h = (H - P * 1.5) * (v / max), y = H - P - h;
      if (compare) { const ch = (H - P * 1.5) * (compare[i] / max); s += `<rect x="${x(i) + bw * 0.18}" y="${H - P - ch}" width="${bw * 0.64}" height="${ch}" rx="3" class="bar dim"><title>${PM.money(compare[i], { plain: true })}</title></rect>`; }
      s += `<rect x="${x(i) + bw * 0.28}" y="${y}" width="${bw * 0.44}" height="${Math.max(h, v ? 2 : 0)}" rx="3" class="bar ${highlight >= 0 && i !== highlight ? '' : ''}"><title>${labels[i]}: ${PM.money(v, { plain: true })}</title></rect>`;
      s += `<text x="${x(i) + bw / 2}" y="${H - 8}" text-anchor="middle">${labels[i]}</text>`;
    });
    return s + '</svg>';
  };
})();
