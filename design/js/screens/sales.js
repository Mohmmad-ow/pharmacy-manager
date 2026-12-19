/* Dashboard, sales counter (F03, F04, F05, F15) and sales history with returns. */
(() => {
  const I = PM.icon, t = PM.t, U = PM.ui, D = PM.data, ST = PM.state;

  /* ======================= Dashboard ======================= */
  PM.screens.dashboard = {
    title: 'nav.dashboard',
    render: () => {
      const total = D.sales.filter((s) => s.status === 'completed').reduce((a, s) => a + s.total, 0);
      const count = D.sales.filter((s) => s.status === 'completed').length;
      const c = PM.counts();
      const hours = D.hourly.map(([h]) => PM.digits(h));
      const expSoon = D.medicines.flatMap((m) => m.batches.filter((b) => b.qty > 0 && PM.daysUntil(b.exp) <= 60).map((b) => ({ m, b }))).sort((a, b) => a.b.exp.localeCompare(b.b.exp)).slice(0, 5);
      const low = D.medicines.filter((m) => m.stock < m.min).slice(0, 5);
      const hello = t(new Date().getHours() < 12 ? 'dash.morning' : 'dash.evening', { u: PM.nm(PM.me()) });
      return `${U.head(hello, PM.date(D.day(0), { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }),
        `<button class="btn secondary" data-act="go" data-to="receive">${I('truck')} ${t('nav.receive')}</button>
         <button class="btn primary lg" data-act="go" data-to="pos">${I('cart')} ${t('dash.newSale')} <span class="kbd">F2</span></button>`)}
      <div class="grid grid-4">
        ${U.kpi('cash', t('dash.today'), PM.money(total), `<span class="delta up">${I('arrowUp')} ${PM.digits("12%")}</span> ${t('dash.vsYesterday')}`)}
        ${U.kpi('receipt', t('dash.count'), PM.n(count), t('dash.avg', { v: PM.money(Math.round(total / count), { plain: true }) }), 'info')}
        ${PM.isOwner() ? U.kpi('trend', t('dash.profit'), PM.money(Math.round(total * 0.27)), t('dash.margin', { p: 27 }), 'success') : U.kpi('clock', t('dash.shift'), PM.digits('08:00'), t('dash.shiftSub'), 'success')}
        ${U.kpi('wallet', t('dash.drawer'), PM.money(186500), t('dash.drawerSub'), 'warning')}
      </div>
      <div class="grid" style="grid-template-columns:minmax(0,2fr) minmax(0,1fr)">
        <div class="card"><div class="card-head"><h3>${t('dash.byHour')}</h3>
          <div class="row sm muted"><span class="legend-swatch" style="background:var(--accent)"></span>${t('dash.todayShort')}<span class="legend-swatch" style="background:color-mix(in oklab,var(--accent) 30%,var(--surface-3))"></span>${t('dash.yesterday')}</div></div>
          <div class="card-body">${PM.barChart(D.hourly.map(([, v]) => v), hours, { compare: D.yesterdayHourly })}</div></div>
        <div class="card"><div class="card-head"><h3>${t('dash.attention')}</h3></div><div class="list">
          ${att('calendar', 'warning', t('alerts.expiring', { n: c.expiring }), 'expiry')}
          ${att('list', 'danger', t('alerts.low', { n: c.low }), 'reorder')}
          ${att('users', 'danger', t('alerts.overLimit'), 'customers')}
          ${att('book', 'info', t('alerts.library', { n: D.libraryDiffs.length }), 'library')}
          ${att('archive', 'warning', t('alerts.offDevice'), 'backup')}
        </div></div>
      </div>
      <div class="grid grid-3">
        <div class="card"><div class="card-head"><h3>${t('dash.expiring')}</h3><button class="btn ghost sm" data-act="go" data-to="expiry">${t('common.viewAll')} ${I('chevron', 'flip')}</button></div>
          <div class="list">${expSoon.map(({ m, b }) => `<div class="list-item"><div class="grow"><div class="bold">${PM.medTitle(m)} <span class="faint sm"><bdi>${m.strength}</bdi></span></div>
            <div class="xs faint">${t('stock.batch')} <span class="mono">${b.no}</span> · ${PM.n(b.qty)} ${PM.formName(m.form)}</div></div>${PM.expBadge(b.exp)}</div>`).join('')}</div></div>
        <div class="card"><div class="card-head"><h3>${t('dash.low')}</h3><button class="btn ghost sm" data-act="go" data-to="reorder">${t('common.viewAll')} ${I('chevron', 'flip')}</button></div>
          <div class="list">${low.map((m) => `<div class="list-item"><div class="grow"><div class="bold">${PM.medTitle(m)} <span class="faint sm"><bdi>${m.strength}</bdi></span></div>
            <div class="progress mt-2" style="height:6px"><span style="width:${Math.min(100, (m.stock / m.min) * 100)}%;background:var(--${PM.stockLevel(m)})"></span></div></div>
            <span class="badge ${PM.stockLevel(m)}">${PM.stockText(m)}</span></div>`).join('')}</div></div>
        <div class="card"><div class="card-head"><h3>${t('dash.recent')}</h3><button class="btn ghost sm" data-act="go" data-to="sales">${t('common.viewAll')} ${I('chevron', 'flip')}</button></div>
          <div class="list">${D.sales.slice(0, 5).map((s) => `<div class="list-item clickable" data-act="sale-detail" data-v="${s.no}">
            <div class="avatar" style="background:var(--surface-2);color:var(--text-2)">${I(s.pay === 'cash' ? 'cash' : s.pay === 'card' ? 'card' : 'user')}</div>
            <div class="grow"><div class="bold mono">${s.no}</div><div class="xs faint">${PM.digits(s.time)} · ${PM.nm(PM.user(s.user))}</div></div>
            <div class="col gap-1" style="align-items:flex-end">${PM.money(s.total)}${statusBadge(s.status)}</div></div>`).join('')}</div></div>
      </div>
      <div class="grid grid-4">
        ${tile('truck', t('nav.receive'), t('dash.t.receive'), 'receive')}${tile('wallet', t('nav.close'), t('dash.t.close'), 'close')}
        ${tile('label', t('nav.labels'), t('dash.t.labels'), 'labels')}${tile('dollar', t('nav.pricing'), t('dash.t.pricing'), 'pricing')}
      </div>`;
    },
  };
  const att = (icon, kind, label, to) => `<div class="list-item clickable" data-act="go" data-to="${to}"><span style="color:var(--${kind})">${I(icon)}</span><span class="grow">${label}</span>${I('chevron', 'flip faint')}</div>`;
  const tile = (icon, title, sub, to) => `<button class="tile-btn" data-act="go" data-to="${to}"><div class="tile-icon">${I(icon)}</div><div><div class="bold">${title}</div><div class="sm muted">${sub}</div></div></button>`;
  const statusBadge = (s) => `<span class="badge ${s === 'completed' ? 'success' : s === 'returned' ? 'warning' : 'danger'}">${t('sale.st.' + s)}</span>`;
  PM.statusBadge = statusBadge;

  /* ======================= Sales counter ======================= */
  const CATS = ['all', 'pain', 'antibiotic', 'diabetes', 'heart', 'stomach', 'resp', 'allergy', 'skin', 'vitamins'];
  const unitPrice = (m, n) => m.units.find((u) => u.n === n).price;
  const officialFor = (m, n) => (m.official ? Math.round((m.official / m.units[0].per) * m.units.find((u) => u.n === n).per) : null);
  const lineTotal = (l) => unitPrice(PM.med(l.med), l.unit) * l.qty;
  const cartTotals = () => { const sub = ST.cart.reduce((a, l) => a + lineTotal(l), 0); return { sub, disc: ST.discount, total: Math.max(0, sub - ST.discount) }; };

  const resultsHTML = () => {
    const meds = D.medicines.filter((m) => (ST.cat === 'all' || m.cat === ST.cat) && PM.matches(m, ST.search));
    if (!meds.length) return `<div style="grid-column:1/-1">${U.empty('search', t('pos.noResults'), t('pos.noResultsSub', { q: PM.esc(ST.search) }), `<button class="btn soft" data-act="add-medicine">${I('plus')} ${t('stock.add')}</button>`)}</div>`;
    return meds.map((m) => {
      const out = m.stock === 0, u = m.units[0];
      return `<button class="pcard ${out ? 'out' : ''}" data-act="${out ? 'show-alts' : 'add-to-cart'}" data-v="${m.id}">
        ${m.rx ? `<span class="badge info rx">${t('pos.rx')}</span>` : m.cold ? `<span class="badge info rx">${I('snow')}</span>` : ''}
        <div class="row top gap-3"><div class="pcard-icon">${I({ inhaler: 'flask', spray: 'flask', cream: 'flask', pen: 'thermo' }[m.form] || 'pill')}</div>
          <div class="grow" style="min-width:0"><div class="pcard-name">${PM.medTitle(m)}</div><div class="pcard-sci">${m.sci}</div></div></div>
        <div class="row wrap gap-1"><span class="badge"><bdi>${m.strength}</bdi></span><span class="badge">${PM.formName(m.form)}</span></div>
        <div class="pcard-foot"><span class="badge ${PM.stockLevel(m)}">${out ? t('stock.out') : PM.stockText(m)}</span>
          <div style="text-align:end"><div class="pcard-price">${PM.money(u.price)}</div><div class="xs faint">/${PM.unitName(u.n)}</div></div></div>
        ${out && PM.alternatives(m).some((a) => a.stock) ? `<div class="xs" style="color:var(--accent-strong);font-weight:600">${I('swap')} ${t('pos.altAvail', { n: PM.alternatives(m).filter((a) => a.stock).length })}</div>` : ''}
      </button>`;
    }).join('');
  };

  const cartHTML = () => {
    const tt = cartTotals();
    const cust = ST.customer && PM.cust(ST.customer);
    const lines = ST.cart.length ? ST.cart.map((l, i) => {
      const m = PM.med(l.med), price = unitPrice(m, l.unit), off = officialFor(m, l.unit), b = m.batches.find((x) => x.no === l.batch);
      return `<div class="cart-line ${l.flash ? 'flash' : ''}">
        <div><div class="name">${PM.medTitle(m)} <span class="faint sm"><bdi>${m.strength}</bdi></span></div>
          <div class="meta">${t('stock.batch')} <button class="btn ghost sm" style="height:auto;padding:0 4px" data-act="pick-batch" data-i="${i}"><span class="mono">${l.batch}</span> · ${PM.date(b.exp, { month: 'short', year: '2-digit' })} ${I('chevronDown')}</button></div>
          ${off && price > off ? `<div class="xs" style="color:var(--warning);font-weight:600">${I('alert')} ${t('pos.aboveOfficial', { p: PM.money(off, { plain: true }) })}</div>` : ''}</div>
        <div class="line-total">${PM.money(price * l.qty)}<div class="xs faint">${PM.n(l.qty)} × ${PM.money(price, { plain: true })}</div></div>
        <div class="controls">
          <div class="unit-seg">${m.units.map((u) => `<button class="${u.n === l.unit ? 'on' : ''}" data-act="line-unit" data-i="${i}" data-v="${u.n}">${PM.unitName(u.n)}</button>`).join('')}</div>
          <div class="stepper"><button data-act="line-qty" data-i="${i}" data-v="-1" aria-label="−">${I('minus')}</button><span>${PM.n(l.qty)}</span><button data-act="line-qty" data-i="${i}" data-v="1" aria-label="+">${I('plus')}</button></div>
          <span class="grow"></span>
          <button class="btn ghost icon sm" data-act="line-label" data-i="${i}" title="${t('pos.label')}">${I('label')}</button>
          <button class="btn danger-ghost icon sm" data-act="line-remove" data-i="${i}" title="${t('common.remove')}">${I('trash')}</button>
        </div></div>`;
    }).join('') : U.empty('cart', t('pos.empty'), t('pos.emptySub'));
    ST.cart.forEach((l) => delete l.flash);
    return `<div class="cart-head"><h3 class="grow">${t('pos.cart')} ${ST.cart.length ? `<span class="badge accent">${PM.n(ST.cart.length)}</span>` : ''}</h3>
        <button class="btn ghost sm" data-act="hold-sale" ${ST.cart.length ? '' : 'disabled'}>${I('clock')} ${t('pos.hold')}</button>
        <button class="btn danger-ghost sm" data-act="clear-cart" ${ST.cart.length ? '' : 'disabled'}>${I('trash')} ${t('pos.clear')}</button></div>
      <div class="cart-lines">${lines}</div>
      <div class="cart-totals">
        <div class="seg block">${[['cash', 'cash'], ['account', 'user'], ['card', 'card']].map(([p, ic]) => `<button class="${ST.payment === p ? 'on' : ''}" data-act="pay-method" data-v="${p}">${I(ic)} ${t('pay.' + p)}</button>`).join('')}</div>
        ${ST.payment === 'account' ? `<button class="btn secondary block" data-act="pick-customer" style="justify-content:space-between">${cust ? `<span class="row">${U.avatarFor(cust)}<span><b>${PM.nm(cust)}</b> <span class="xs faint">${t('cust.owes', { v: PM.money(cust.balance, { plain: true }) })}</span></span></span>` : `<span class="row">${I('user')} ${t('pos.pickCustomer')}</span>`}${I('chevronDown')}</button>
          ${cust && cust.balance + tt.total > cust.limit ? `<div class="alert warning" style="padding:8px 12px">${I('alert')}<span>${t('pos.overLimit', { v: PM.money(cust.limit, { plain: true }) })}</span></div>` : ''}` : ''}
        ${ST.payment === 'card' ? `<div class="xs faint">${I('info')} ${t('pos.cardNote')}</div>` : ''}
        <div class="tot-row"><span>${t('pos.subtotal')}</span>${PM.money(tt.sub)}</div>
        <div class="tot-row"><button class="btn ghost sm" style="padding:0;height:auto" data-act="discount">${I('percent')} ${t('pos.discount')}</button>${tt.disc ? PM.money(-tt.disc) : `<span class="faint">—</span>`}</div>
        <div class="tot-grand"><span>${t('pos.total')}</span>${PM.money(tt.total)}</div>
        <button class="btn primary block pay-btn" data-act="checkout" ${ST.cart.length ? '' : 'disabled'}>${I('check')} ${t('pos.confirm')} <span class="kbd">F9</span></button>
      </div>`;
  };
  PM.refreshCart = () => PM.part('pos-cart', cartHTML());

  PM.screens.pos = {
    title: 'nav.pos', full: true,
    render: () => `<div class="pos">
      <section class="pos-left">
        <div class="pos-search">
          <div class="row">
            <div class="input-wrap grow">${I('search')}<input class="input" id="pos-q" placeholder="${t('pos.search')}" value="${PM.esc(ST.search)}" data-input="pos-search" autocomplete="off">
              <span class="suffix"><span class="kbd">F2</span></span></div>
            <button class="btn secondary lg icon" data-act="scan-barcode" title="${t('pos.scan')}">${I('scan')}</button>
          </div>
          <div class="row" style="overflow-x:auto;padding-bottom:2px">${CATS.map((c) => `<button class="chip ${ST.cat === c ? 'on' : ''}" data-act="pos-cat" data-v="${c}">${t('cat.' + c)}
            <span class="count">${PM.n(c === 'all' ? D.medicines.length : D.medicines.filter((m) => m.cat === c).length)}</span></button>`).join('')}</div>
        </div>
        <div class="pos-results" id="pos-results">${resultsHTML()}</div>
      </section>
      <aside class="pos-cart" id="pos-cart">${cartHTML()}</aside>
    </div>`,
    mount: () => setTimeout(() => document.getElementById('pos-q')?.focus(), 0),
  };

  const addToCart = (id, unit) => {
    const m = PM.med(id), b = PM.nearestBatch(m);
    if (!b) return;
    const u = unit || m.units[0].n;
    const ex = ST.cart.find((l) => l.med === id && l.unit === u && l.batch === b.no);
    if (ex) { ex.qty++; ex.flash = true; } else ST.cart.push({ med: id, unit: u, qty: 1, batch: b.no, flash: true });
    PM.refreshCart();
  };

  PM.on.input['pos-search'] = (el) => { ST.search = el.value; PM.part('pos-results', resultsHTML()); };
  Object.assign(PM.act, {
    'pos-cat': (el) => { ST.cat = el.dataset.v; document.querySelectorAll('[data-act="pos-cat"]').forEach((c) => c.classList.toggle('on', c === el)); PM.part('pos-results', resultsHTML()); },
    'add-to-cart': (el) => { addToCart(el.dataset.v); PM.close(); },
    'line-unit': (el) => { const l = ST.cart[el.dataset.i]; l.unit = el.dataset.v; PM.refreshCart(); },
    'line-qty': (el) => {
      const l = ST.cart[el.dataset.i]; const m = PM.med(l.med); const b = m.batches.find((x) => x.no === l.batch);
      const per = m.units.find((u) => u.n === l.unit).per; const nq = l.qty + Number(el.dataset.v);
      if (nq < 1) { ST.cart.splice(el.dataset.i, 1); } else if (nq * per > b.qty) { PM.toast(t('pos.notEnough', { n: Math.floor(b.qty / per), u: PM.unitName(l.unit, 2) }), 'warn'); return; } else l.qty = nq;
      PM.refreshCart();
    },
    'line-remove': (el) => { ST.cart.splice(el.dataset.i, 1); PM.refreshCart(); },
    'clear-cart': () => PM.confirm({ title: t('pos.clearQ'), text: t('pos.clearBody'), ok: t('pos.clear'), danger: true, onOk: () => { ST.cart = []; ST.discount = 0; PM.refreshCart(); } }),
    'hold-sale': () => { ST.held = [...ST.cart]; ST.cart = []; PM.refreshCart(); PM.toast(t('pos.held')); },
    'pay-method': (el) => { ST.payment = el.dataset.v; PM.refreshCart(); if (ST.payment === 'account' && !ST.customer) PM.act['pick-customer'](); },
    'pick-batch': (el) => {
      const i = el.dataset.i, l = ST.cart[i], m = PM.med(l.med);
      PM.modal({ title: t('pos.pickBatch'), body: `<p class="sm muted">${t('pos.pickBatchSub')}</p><div class="card flat list">${m.batches.filter((b) => b.qty > 0).map((b) => `
        <div class="list-item clickable ${b.no === l.batch ? 'on' : ''}" data-act="set-batch" data-i="${i}" data-v="${b.no}"><div class="grow"><div class="bold mono">${b.no}</div>
          <div class="xs faint">${PM.nm(PM.sup(b.sup))} · ${PM.n(b.qty)} ${PM.formName(m.form)}</div></div>${PM.expBadge(b.exp)}${PM.daysUntil(b.exp) < 0 ? `<span class="badge danger">${t('pos.cannotSell')}</span>` : ''}</div>`).join('')}</div>` });
    },
    'set-batch': (el) => { const b = PM.med(ST.cart[el.dataset.i].med).batches.find((x) => x.no === el.dataset.v); if (PM.daysUntil(b.exp) < 0) { PM.toast(t('pos.expiredBatch'), 'err'); return; } ST.cart[el.dataset.i].batch = el.dataset.v; PM.close(); PM.refreshCart(); },
    'show-alts': (el) => {
      const m = PM.med(el.dataset.v), alts = PM.alternatives(m);
      PM.modal({ title: t('pos.altTitle'), icon: 'swap', size: 'wide', body: `
        <div class="alert warning">${I('alert')}<div><b>${PM.medTitle(m)} <bdi>${m.strength}</bdi></b> — ${t('pos.altOut')}<br><span class="sm">${t('pos.altSame', { s: m.sci, st: m.strength, f: PM.formName(m.form) })}</span></div></div>
        ${alts.length ? `<div class="table-wrap card flat"><table class="table"><thead><tr><th>${t('stock.medicine')}</th><th>${t('stock.onHand')}</th><th>${t('stock.expiry')}</th><th class="end">${t('stock.price')}</th><th></th></tr></thead><tbody>
          ${alts.map((a) => { const nb = PM.nearestBatch(a); return `<tr><td><div class="cell-title">${PM.medTitle(a)}</div><div class="cell-sub">${a.en === PM.medTitle(a) ? a.ar : a.en}</div></td>
            <td><span class="badge ${PM.stockLevel(a)}">${PM.stockText(a)}</span></td><td>${nb ? PM.expBadge(nb.exp) : '—'}</td>
            <td class="end">${PM.money(a.units[0].price)}<div class="cell-sub">${t('pos.diff', { v: PM.money(a.units[0].price - m.units[0].price, { plain: true, sign: true }) })}</div></td>
            <td class="end">${a.stock ? `<button class="btn primary sm" data-act="add-to-cart" data-v="${a.id}">${I('plus')} ${t('pos.add')}</button>` : `<span class="badge danger">${t('stock.out')}</span>`}</td></tr>`; }).join('')}
          </tbody></table></div>` : U.empty('search', t('pos.noAlts'), t('pos.noAltsSub'))}`,
        foot: `<button class="btn secondary" data-act="add-reorder" data-v="${m.id}">${I('list')} ${t('pos.addReorder')}</button><button class="btn ghost" data-act="close">${t('common.close')}</button>` });
    },
    'add-reorder': () => { PM.close(); PM.toast(t('pos.reorderAdded')); },
    'pick-customer': () => {
      PM.modal({ title: t('pos.pickCustomer'), body: `${U.search('cust-q', t('cust.search'))}<div class="card flat list">${D.customers.map((c) => `
        <div class="list-item clickable ${ST.customer === c.id ? 'on' : ''}" data-act="set-customer" data-v="${c.id}">${U.avatarFor(c)}<div class="grow"><div class="bold">${PM.nm(c)}</div><div class="xs faint ltr">${c.phone}</div></div>
          <div style="text-align:end">${c.balance ? PM.money(c.balance) : `<span class="faint sm">${t('cust.clear')}</span>`}${c.balance > c.limit ? `<div><span class="badge danger">${t('cust.over')}</span></div>` : ''}</div></div>`).join('')}</div>`,
        foot: `<button class="btn secondary" data-act="new-customer">${I('plus')} ${t('cust.new')}</button>` });
    },
    'set-customer': (el) => { ST.customer = el.dataset.v; ST.payment = 'account'; PM.close(); PM.refreshCart(); },
    discount: () => PM.modal({ title: t('pos.discount'), size: 'narrow', body: `${U.field(t('pos.discountAmt'), `<input class="input lg num" id="disc" type="number" step="250" value="${ST.discount || ''}" placeholder="0" autofocus>`, t('pos.discountHint'))}
      <div class="row wrap">${[250, 500, 1000, 2000].map((v) => `<button class="chip" data-act="disc-quick" data-v="${v}">${PM.money(v, { plain: true })}</button>`).join('')}</div>`,
      foot: `<button class="btn ghost" data-act="disc-clear">${t('pos.noDiscount')}</button><button class="btn primary" data-act="disc-apply">${t('common.apply')}</button>` }),
    'disc-quick': (el) => { document.getElementById('disc').value = el.dataset.v; },
    'disc-apply': () => { ST.discount = Math.max(0, Number(document.getElementById('disc').value) || 0); PM.close(); PM.refreshCart(); },
    'disc-clear': () => { ST.discount = 0; PM.close(); PM.refreshCart(); },
    'scan-barcode': () => PM.modal({ title: t('pos.scan'), size: 'narrow', body: `<div class="scan-frame"><span class="sm" style="position:absolute;bottom:12px;opacity:.7">${t('pos.scanHint')}</span></div>
      <div class="alert info">${I('keyboard')}<span>${t('pos.usbHint')}</span></div>`,
      foot: `<button class="btn secondary" data-act="close">${t('common.cancel')}</button><button class="btn primary" data-act="fake-barcode">${t('act.simulate')}</button>` }),
    'fake-barcode': () => { PM.close(); addToCart('m1'); PM.toast(t('pos.scanned', { m: PM.medTitle(PM.med('m1')) })); },
    checkout: () => {
      if (!ST.cart.length) return;
      if (ST.payment === 'account' && !ST.customer) { PM.act['pick-customer'](); return; }
      const tt = cartTotals();
      if (ST.payment === 'cash') {
        PM.modal({ title: t('pos.cashTitle'), size: 'narrow', icon: 'cash', body: `<div style="text-align:center"><div class="muted">${t('pos.total')}</div><div class="big-total">${PM.money(tt.total)}</div></div>
          ${U.field(t('pos.received'), `<input class="input lg num" id="cash-in" type="number" step="250" placeholder="${tt.total}" data-input="cash-in" autofocus>`)}
          <div class="row wrap">${[tt.total, Math.ceil(tt.total / 5000) * 5000, Math.ceil(tt.total / 10000) * 10000, 25000, 50000].filter((v, i, a) => v >= tt.total && a.indexOf(v) === i).slice(0, 4)
            .map((v) => `<button class="chip" data-act="cash-quick" data-v="${v}">${PM.money(v, { plain: true })}</button>`).join('')}</div>
          <div class="card flat card-pad row between"><span class="muted">${t('pos.change')}</span><span class="bold lg" id="cash-change">${PM.money(0)}</span></div>`,
          foot: `<button class="btn secondary" data-act="close">${t('common.back')}</button><button class="btn primary lg" data-act="finish-sale">${I('check')} ${t('pos.saveSale')}</button>` });
      } else PM.act['finish-sale']();
    },
    'cash-quick': (el) => { const i = document.getElementById('cash-in'); i.value = el.dataset.v; PM.on.input['cash-in'](i); },
    'finish-sale': () => {
      const tt = cartTotals(), no = 'A-00' + D.receiptSeq++;
      const sale = { no, time: PM.digits('10:44'), user: PM.prefs.userId, total: tt.total, pay: ST.payment, cust: ST.customer, status: 'completed', lines: ST.cart.map((l) => [l.med, l.unit, l.qty, unitPrice(PM.med(l.med), l.unit)]), disc: tt.disc };
      D.sales.unshift(sale);
      const received = Number(document.getElementById('cash-in')?.value) || tt.total;
      PM.closeAll();
      PM.modal({ title: t('pos.saved'), icon: 'checkCircle', iconKind: 'success', size: 'wide', body: `
        <div class="grid" style="grid-template-columns:minmax(0,1fr) auto;align-items:start">
          <div class="col gap-4"><dl class="dl"><dt>${t('sale.no')}</dt><dd class="mono">${no}</dd><dt>${t('pos.total')}</dt><dd>${PM.money(tt.total)}</dd>
            <dt>${t('sale.payment')}</dt><dd>${t('pay.' + sale.pay)}${sale.cust ? ' · ' + PM.nm(PM.cust(sale.cust)) : ''}</dd>
            ${sale.pay === 'cash' ? `<dt>${t('pos.change')}</dt><dd class="lg" style="color:var(--success)">${PM.money(Math.max(0, received - tt.total))}</dd>` : ''}</dl>
            <div class="alert success">${I('shield')}<span>${t('pos.savedNote')}</span></div>
            <div class="col"><button class="btn secondary" data-act="toast" data-msg="${t('print.sent')}">${I('printer')} ${t('pos.printReceipt')}</button>
              <button class="btn secondary" data-act="sale-labels" data-v="${no}">${I('label')} ${t('pos.printLabels')}</button>
              <button class="btn ghost" data-act="toast" data-msg="${t('pos.waSent')}">${I('message')} ${t('pos.sendWa')}</button></div></div>
          <div class="printer-stage">${PM.receiptHTML(sale)}</div></div>`,
        foot: `<button class="btn primary lg" data-act="new-sale">${I('plus')} ${t('pos.newSale')} <span class="kbd">Enter</span></button>`, onClose: () => PM.act['new-sale-reset']() });
    },
    'new-sale-reset': () => { ST.cart = []; ST.discount = 0; ST.customer = null; ST.payment = 'cash'; ST.search = ''; if (PM.route() === 'pos') PM.render(); },
    'new-sale': () => PM.close(),
    'line-label': (el) => { const l = ST.cart[el.dataset.i]; PM.labelModal(l.med); },
    'sale-labels': (el) => { const s = D.sales.find((x) => x.no === el.dataset.v); PM.labelModal(s.lines[0][0]); },
  });
  PM.on.input['cash-in'] = (el) => { const tt = cartTotals(); const ch = Number(el.value || 0) - tt.total; const c = document.getElementById('cash-change'); if (c) { c.innerHTML = PM.money(Math.max(0, ch)); c.style.color = ch < 0 ? 'var(--danger)' : 'var(--success)'; } };

  // Keyboard shortcuts
  PM.keys = (e) => {
    if (e.key === 'F2') { e.preventDefault(); if (PM.route() !== 'pos') PM.go('pos'); else document.getElementById('pos-q')?.focus(); }
    if (e.key === 'F9' && PM.route() === 'pos' && !document.querySelector('.overlay')) { e.preventDefault(); PM.act.checkout(); }
    if (e.key === 'Enter' && e.target.id === 'pos-q') { const first = document.querySelector('#pos-results .pcard'); first && first.click(); e.target.select(); }
    if (e.key === 'Enter' && document.querySelector('[data-act="new-sale"]') && e.target.tagName !== 'INPUT') { e.preventDefault(); PM.close(); }
  };

  /* ---------- Receipt rendering (F15) ---------- */
  PM.receiptHTML = (sale, w = PM.prefs.printer) => {
    const ar = PM.isAr();
    const lines = sale.lines.map(([id, unit, qty, price]) => { const m = PM.med(id); return `<div class="r-line"><div class="r-row"><b>${ar ? m.ar : m.en} <bdi>${m.strength}</bdi></b><b>${PM.n(qty * price)}</b></div>
      <div class="r-row"><span>${PM.n(qty)} ${PM.unitName(unit, qty)} × ${PM.n(price)}</span></div></div>`; }).join('');
    const sub = sale.lines.reduce((a, [, , q, p]) => a + q * p, 0);
    return `<div class="paper receipt ${w === 80 ? 'w80' : ''}" dir="${ar ? 'rtl' : 'ltr'}">
      <div class="r-center"><div class="r-logo">${I('pill', 'lg')}</div><div class="r-title">${ar ? 'صيدلية النور' : 'Al-Noor Pharmacy'}</div>
        <div>${ar ? 'بغداد، الكرادة، شارع ٦٢' : 'Baghdad, Karrada, 62nd St.'}</div><div style="direction:ltr">0770 123 0000</div></div>
      <div class="r-rule"></div>
      <div class="r-row"><span>${t('sale.no')}</span><b style="direction:ltr">${sale.no}</b></div>
      <div class="r-row"><span>${PM.date(D.day(0))}</span><span>${PM.digits(sale.time)}</span></div>
      <div class="r-row"><span>${t('sale.clerk')}</span><span>${PM.nm(PM.user(sale.user))}</span></div>
      <div class="r-rule"></div>${lines}<div class="r-rule"></div>
      <div class="r-row"><span>${t('pos.subtotal')}</span><span>${PM.n(sub)}</span></div>
      ${sale.disc ? `<div class="r-row"><span>${t('pos.discount')}</span><span>−${PM.n(sale.disc)}</span></div>` : ''}
      <div class="r-row r-total"><span>${t('pos.total')}</span><span>${PM.money(sale.total, { plain: true })}</span></div>
      <div class="r-row"><span>${t('sale.payment')}</span><span>${t('pay.' + sale.pay)}</span></div>
      ${sale.cust ? `<div class="r-row"><span>${PM.nm(PM.cust(sale.cust))}</span><span>${t('receipt.balance')}: ${PM.n(PM.cust(sale.cust).balance + sale.total)}</span></div>` : ''}
      <div class="r-rule"></div>
      <div class="r-center">${ar ? 'شفاكم الله · الأدوية المباعة لا ترد بعد ٣ أيام' : 'Get well soon · No returns after 3 days'}</div>
      <div class="r-bar"></div><div class="r-center" style="direction:ltr;font-size:10px">${sale.no}</div></div>`;
  };

  /* ======================= Sales history & returns ======================= */
  PM.screens.sales = {
    title: 'nav.sales',
    render: () => {
      const f = ST.ui.salesFilter || 'all';
      const list = D.sales.filter((s) => f === 'all' || s.status === f || s.pay === f).filter((s) => !ST.ui.salesQ || s.no.toLowerCase().includes(ST.ui.salesQ.toLowerCase()));
      return `${U.head(t('nav.sales'), t('sales.sub'), `${U.search('sales-q', t('sales.search'), ST.ui.salesQ || '', 'sales-q')}<button class="btn secondary">${I('calendar')} ${t('sales.today')}</button><button class="btn secondary" data-act="toast" data-msg="${t('common.exported')}">${I('download')} ${t('common.export')}</button>`)}
      <div class="row wrap">${['all', 'completed', 'returned', 'voided', 'cash', 'account', 'card'].map((k) => `<button class="chip ${f === k ? 'on' : ''}" data-act="sales-filter" data-v="${k}">${k === 'all' ? t('common.all') : ['cash', 'account', 'card'].includes(k) ? t('pay.' + k) : t('sale.st.' + k)}</button>`).join('')}</div>
      <div class="card"><div class="table-wrap"><table class="table"><thead><tr><th>${t('sale.no')}</th><th>${t('sale.time')}</th><th>${t('sale.clerk')}</th><th>${t('sale.items')}</th><th>${t('sale.payment')}</th><th>${t('sale.status')}</th><th class="end">${t('pos.total')}</th></tr></thead>
        <tbody>${list.map((s) => `<tr class="clickable" data-act="sale-detail" data-v="${s.no}"><td class="mono bold">${s.no}</td><td class="num">${PM.digits(s.time)}</td><td>${PM.nm(PM.user(s.user))}</td>
          <td>${PM.n(s.lines.length)}</td><td>${t('pay.' + s.pay)}${s.cust ? `<div class="cell-sub">${PM.nm(PM.cust(s.cust))}</div>` : ''}</td><td>${statusBadge(s.status)}</td><td class="end bold">${PM.money(s.total)}</td></tr>`).join('')}</tbody></table>
        ${list.length ? '' : U.empty('receipt', t('sales.none'), t('sales.noneSub'))}</div>
        <div class="card-foot row between sm muted"><span>${t('sales.showing', { n: list.length })}</span><span>${t('pos.total')}: <b>${PM.money(list.filter((s) => s.status === 'completed').reduce((a, s) => a + s.total, 0))}</b></span></div></div>`;
    },
  };
  PM.on.input['sales-q'] = (el) => { ST.ui.salesQ = el.value; const pos = el.selectionStart; PM.render(); const n = document.getElementById('sales-q'); n.focus(); n.setSelectionRange(pos, pos); };
  Object.assign(PM.act, {
    'sales-filter': (el) => { ST.ui.salesFilter = el.dataset.v; PM.render(); },
    'sale-detail': (el) => {
      const s = D.sales.find((x) => x.no === el.dataset.v);
      PM.drawer({ title: `${t('sale.sale')} <span class="mono">${s.no}</span>`, sub: `${PM.date(D.day(0))} · ${PM.digits(s.time)} · ${PM.nm(PM.user(s.user))}`, wide: true, body: `
        <div class="row">${statusBadge(s.status)}<span class="badge">${t('pay.' + s.pay)}</span>${s.cust ? `<span class="badge accent">${I('user')} ${PM.nm(PM.cust(s.cust))}</span>` : ''}</div>
        <div class="grid" style="grid-template-columns:minmax(0,1fr) auto;align-items:start">
          <div class="card flat"><table class="table"><thead><tr><th>${t('stock.medicine')}</th><th>${t('sale.qty')}</th><th class="end">${t('pos.total')}</th></tr></thead><tbody>
            ${s.lines.map(([id, u, q, p]) => `<tr><td><div class="cell-title">${PM.medTitle(PM.med(id))}</div><div class="cell-sub"><bdi>${PM.med(id).strength}</bdi></div></td><td>${PM.n(q)} ${PM.unitName(u, q)}</td><td class="end">${PM.money(q * p)}</td></tr>`).join('')}
            </tbody></table><div class="card-foot row between"><b>${t('pos.total')}</b><b>${PM.money(s.total)}</b></div></div>
          <div class="printer-stage" style="padding:16px">${PM.receiptHTML(s, 58)}</div></div>
        ${s.status !== 'completed' ? `<div class="alert ${s.status === 'voided' ? 'danger' : 'warning'}">${I('info')}<span>${t(s.status === 'voided' ? 'sale.voidedNote' : 'sale.returnedNote')}</span></div>` : ''}`,
        foot: `<button class="btn secondary" data-act="toast" data-msg="${t('print.sent')}">${I('printer')} ${t('sale.reprint')}</button>
          ${s.status === 'completed' ? `<button class="btn secondary" data-act="return-sale" data-v="${s.no}">${I('return')} ${t('sale.return')}</button>
          ${PM.isOwner() ? `<button class="btn danger-ghost" data-act="void-sale" data-v="${s.no}">${I('x')} ${t('sale.void')}</button>` : ''}` : ''}` });
    },
    'return-sale': (el) => {
      const s = D.sales.find((x) => x.no === el.dataset.v);
      PM.modal({ title: t('sale.returnTitle', { n: s.no }), icon: 'return', size: 'wide', body: `<p class="sm muted">${t('sale.returnSub')}</p>
        <div class="card flat"><table class="table"><thead><tr><th></th><th>${t('stock.medicine')}</th><th>${t('sale.sold')}</th><th>${t('sale.returnQty')}</th><th class="end">${t('sale.refund')}</th></tr></thead><tbody>
          ${s.lines.map(([id, u, q, p], i) => `<tr><td><input type="checkbox" checked style="accent-color:var(--accent);width:18px;height:18px"></td><td class="cell-title">${PM.medTitle(PM.med(id))}</td><td>${PM.n(q)} ${PM.unitName(u, q)}</td>
            <td><div class="stepper"><button>${I('minus')}</button><span>${PM.n(q)}</span><button>${I('plus')}</button></div></td><td class="end">${PM.money(q * p)}</td></tr>`).join('')}</tbody></table></div>
        <div class="grid grid-2">${U.field(t('sale.refundTo'), U.seg('noop', [['cash', t('pay.cash')], ['account', t('sale.toAccount')]], s.cust ? 'account' : 'cash', 'block'))}
          ${U.field(t('sale.reason'), `<select class="select"><option>${t('sale.r1')}</option><option>${t('sale.r2')}</option><option>${t('sale.r3')}</option><option>${t('sale.r4')}</option></select>`)}</div>
        <div class="alert info">${I('info')}<span>${t('sale.returnNote')}</span></div>`,
        foot: `<button class="btn secondary" data-act="close">${t('common.cancel')}</button><button class="btn primary" data-act="do-return" data-v="${s.no}">${I('return')} ${t('sale.confirmReturn', { v: PM.money(s.total, { plain: true }) })}</button>` });
    },
    'do-return': (el) => { D.sales.find((x) => x.no === el.dataset.v).status = 'returned'; PM.closeAll(); PM.render(); PM.toast(t('sale.returned')); },
    'void-sale': (el) => PM.modal({ title: t('sale.voidQ'), icon: 'alert', iconKind: 'danger', size: 'narrow', body: `<p class="muted">${t('sale.voidBody')}</p>${U.field(t('sale.reason'), `<textarea class="textarea" placeholder="${t('sale.reasonPh')}"></textarea>`)}`,
      foot: `<button class="btn secondary" data-act="close">${t('common.cancel')}</button><button class="btn danger" data-act="do-void" data-v="${el.dataset.v}">${t('sale.void')}</button>` }),
    'do-void': (el) => { D.sales.find((x) => x.no === el.dataset.v).status = 'voided'; PM.closeAll(); PM.render(); PM.toast(t('sale.voided')); },
    noop: (el) => { el.parentElement.querySelectorAll('button').forEach((b) => b.classList.toggle('on', b === el)); },
  });
})();
