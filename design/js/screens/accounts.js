/* Suppliers (F09), customers (F10), expenses and daily close (F11). */
(() => {
  const I = PM.icon, t = PM.t, U = PM.ui, D = PM.data, ST = PM.state;

  const statement = (party, kind) => {
    const rows = kind === 'sup'
      ? [[D.day(-21), 'purchase', 'SH-24-11702', 1450000, 0], [D.day(-14), 'payment', 'PAY-0091', 0, 1000000], [D.day(-9), 'purchase', 'SH-24-11766', 920000, 0], [D.day(-6), 'payment', 'PAY-0094', 0, 500000], [D.day(-2), 'purchase', 'SH-24-11801', 975000, 0]]
      : [[D.day(-30), 'sale', 'A-001102', 35000, 0], [D.day(-18), 'payment', 'RCV-0211', 0, 25000], [D.day(-9), 'sale', 'A-001190', 42500, 0], [D.day(-2), 'sale', 'A-001283', 35000, 0]];
    let bal = party.balance - rows.reduce((a, r) => a + r[3] - r[4], 0);
    return `<div class="card flat"><table class="table"><thead><tr><th>${t('acc.date')}</th><th>${t('acc.entry')}</th><th class="end">${t(kind === 'sup' ? 'acc.purchases' : 'acc.onAccount')}</th><th class="end">${t('acc.payments')}</th><th class="end">${t('acc.balance')}</th></tr></thead><tbody>
      <tr class="group"><td colspan="4">${t('acc.opening')}</td><td class="end">${PM.money(bal)}</td></tr>
      ${rows.map(([d, type, ref, dr, cr]) => { bal += dr - cr; return `<tr><td>${PM.date(d)}</td><td><div class="row">${I(type === 'payment' ? 'wallet' : type === 'purchase' ? 'truck' : 'cart', 'faint')}<div><div>${t('acc.t.' + type)}</div><div class="cell-sub mono">${ref}</div></div></div></td>
        <td class="end">${dr ? PM.money(dr) : ''}</td><td class="end" style="color:var(--success)">${cr ? PM.money(cr) : ''}</td><td class="end bold">${PM.money(bal)}</td></tr>`; }).join('')}
      </tbody></table></div>`;
  };
  const payModal = (party, kind) => PM.modal({ title: t(kind === 'sup' ? 'acc.paySupplier' : 'acc.receivePay'), icon: 'wallet', size: 'narrow', body: `
    <div class="card flat card-pad row between"><span>${PM.nm(party)}</span><span class="bold">${t('acc.owedNow')}: ${PM.money(party.balance)}</span></div>
    ${U.field(t('acc.amount'), `<input class="input lg num" type="number" step="1000" value="${party.balance}" autofocus>`)}
    <div class="row wrap"><button class="chip" data-act="noop">${t('acc.full')}</button><button class="chip" data-act="noop">${t('acc.half')}</button></div>
    ${U.field(t('acc.method'), U.seg('noop', [['cash', t('pay.cash')], ['transfer', t('acc.transfer')], ['card', t('pay.card')]], 'cash', 'block'))}
    ${U.field(t('common.note'), `<input class="input" placeholder="${t('acc.notePh')}">`)}`,
    foot: `<button class="btn secondary" data-act="close">${t('common.cancel')}</button><button class="btn primary" data-act="close-toast" data-msg="${t('acc.paid')}">${I('check')} ${t('acc.record')}</button>` });

  /* ======================= Suppliers ======================= */
  PM.screens.suppliers = {
    title: 'nav.suppliers',
    render: () => {
      const sel = PM.sup(ST.ui.sup || 's1'), owed = D.suppliers.reduce((a, s) => a + s.balance, 0);
      return `${U.head(t('nav.suppliers'), t('sup.sub'), `<button class="btn primary" data-act="new-supplier">${I('plus')} ${t('sup.new')}</button>`)}
      <div class="grid grid-3">${U.kpi('wallet', t('sup.totalOwed'), PM.money(owed), t('sup.totalSub', { n: D.suppliers.filter((s) => s.balance).length }), 'danger')}
        ${U.kpi('truck', t('sup.month'), PM.money(4850000), t('sup.monthSub', { n: 11 }))}${U.kpi('calendar', t('sup.nextDue'), PM.nm(PM.sup('s4')), t('sup.nextDueSub', { d: 21 }), 'warning')}</div>
      <div class="grid" style="grid-template-columns:360px minmax(0,1fr);align-items:start">
        <div class="card"><div class="card-head">${U.search('sup-q', t('sup.search'))}</div><div class="list">
          ${D.suppliers.map((s) => `<div class="list-item clickable ${s.id === sel.id ? 'on' : ''}" data-act="pick-sup" data-v="${s.id}">${U.avatarFor(s)}<div class="grow"><div class="bold">${PM.nm(s)}</div><div class="xs faint">${t('sup.k.' + s.kind)}</div></div>
            <div style="text-align:end">${s.balance ? `<div class="bold money-pos">${PM.money(s.balance)}</div>` : `<span class="badge success">${t('cust.clear')}</span>`}</div></div>`).join('')}</div></div>
        <div class="col gap-4">
          <div class="card card-body"><div class="row between wrap gap-4">
            <div class="row gap-4"><div class="avatar lg">${PM.esc(PM.nm(sel).replace(/^(مذخر |شركة )/, '').slice(0, 1))}</div><div><h2>${PM.nm(sel)}</h2><div class="row sm muted"><span>${t('sup.k.' + sel.kind)}</span>·<span class="ltr">${I('phone')} ${sel.phone}</span></div></div></div>
            <div style="text-align:end"><div class="sm muted">${t('acc.weOwe')}</div><div class="big-total ${sel.balance ? 'money-pos' : ''}">${PM.money(sel.balance)}</div><div class="xs faint">${t('acc.lastPay', { d: PM.date(sel.lastPay) })}</div></div></div>
            <div class="row wrap mt-4"><button class="btn primary" data-act="pay-sup" data-v="${sel.id}">${I('wallet')} ${t('acc.paySupplier')}</button><button class="btn secondary" data-act="go" data-to="receive">${I('truck')} ${t('nav.receive')}</button>
              <button class="btn secondary" data-act="toast" data-msg="${t('print.sent')}">${I('printer')} ${t('acc.printStatement')}</button><button class="btn ghost" data-act="toast" data-msg="${t('pos.waSent')}">${I('message')} ${t('common.whatsapp')}</button></div></div>
          <div class="card"><div class="card-head"><h3>${t('acc.statement')}</h3><div class="seg">${['30', '90', 'all'].map((k, i) => `<button class="${i === 0 ? 'on' : ''}" data-act="noop">${k === 'all' ? t('common.all') : t('acc.days', { d: Number(k) })}</button>`).join('')}</div></div>
            <div class="card-body">${statement(sel, 'sup')}</div></div>
        </div></div>`;
    },
  };
  Object.assign(PM.act, {
    'pick-sup': (el) => { ST.ui.sup = el.dataset.v; PM.render(); },
    'pay-sup': (el) => payModal(PM.sup(el.dataset.v), 'sup'),
    'new-supplier': () => PM.modal({ title: t('sup.new'), icon: 'box', body: `<div class="grid grid-2">${U.field(t('common.name'), '<input class="input">')}${U.field(t('common.phone'), '<input class="input" dir="ltr">')}
      ${U.field(t('sup.kind'), `<select class="select">${['wholesaler', 'company', 'other'].map((k) => `<option>${t('sup.k.' + k)}</option>`).join('')}</select>`)}${U.field(t('sup.opening'), '<input class="input num" type="number" value="0">', t('sup.openingHint'))}</div>${U.field(t('common.note'), '<textarea class="textarea"></textarea>')}`,
      foot: `<button class="btn secondary" data-act="close">${t('common.cancel')}</button><button class="btn primary" data-act="close-toast" data-msg="${t('common.saved')}">${t('common.save')}</button>` }),
  });

  /* ======================= Customers ======================= */
  PM.screens.customers = {
    title: 'nav.customers',
    render: () => {
      const f = ST.ui.custFilter || 'all';
      const list = D.customers.filter((c) => f === 'all' || (f === 'owing' && c.balance > 0) || (f === 'over' && c.balance > c.limit) || (f === 'chronic' && c.chronic));
      const owed = D.customers.reduce((a, c) => a + c.balance, 0);
      return `${U.head(t('nav.customers'), t('cust.sub'), `<button class="btn primary" data-act="new-customer">${I('plus')} ${t('cust.new')}</button>`)}
      <div class="grid grid-3">${U.kpi('wallet', t('cust.totalOwed'), PM.money(owed), t('cust.totalSub', { n: D.customers.filter((c) => c.balance).length }), 'warning')}
        ${U.kpi('alert', t('cust.overCount'), PM.n(D.customers.filter((c) => c.balance > c.limit).length), t('cust.overSub'), 'danger')}${U.kpi('heart', t('cust.chronicCount'), PM.n(D.customers.filter((c) => c.chronic).length), t('cust.chronicSub'), 'info')}</div>
      <div class="card"><div class="card-head"><div class="row wrap">${['all', 'owing', 'over', 'chronic'].map((k) => `<button class="chip ${f === k ? 'on' : ''}" data-act="cust-filter" data-v="${k}">${t('cust.f.' + k)}</button>`).join('')}</div>${U.search('cust-q2', t('cust.search'))}</div>
        <div class="table-wrap"><table class="table"><thead><tr><th>${t('common.name')}</th><th>${t('common.phone')}</th><th>${t('acc.balance')}</th><th>${t('cust.limit')}</th><th>${t('cust.last')}</th><th class="end">${t('common.actions')}</th></tr></thead><tbody>
          ${list.map((c) => { const pct = Math.min(100, (c.balance / c.limit) * 100), lvl = c.balance > c.limit ? 'danger' : pct > 70 ? 'warning' : 'success';
            return `<tr class="clickable" data-act="cust-detail" data-v="${c.id}"><td><div class="row gap-3">${U.avatarFor(c)}<div><div class="cell-title">${PM.nm(c)}</div>${c.chronic ? `<span class="badge info">${t('stock.chronic')}</span>` : ''}</div></div></td>
              <td class="ltr">${c.phone}</td><td class="bold">${c.balance ? PM.money(c.balance) : `<span class="badge success">${t('cust.clear')}</span>`}</td>
              <td style="min-width:160px"><div class="progress" style="height:6px"><span style="width:${pct}%;background:var(--${lvl})"></span></div><div class="cell-sub">${PM.money(c.limit, { plain: true })}${c.balance > c.limit ? ` · <span style="color:var(--danger)">${t('cust.over')}</span>` : ''}</div></td>
              <td>${PM.date(c.last)}</td><td class="end"><div class="row end">${c.balance ? `<button class="btn soft sm" data-act="remind" data-v="${c.id}">${I('message')} ${t('cust.remind')}</button>` : ''}</div></td></tr>`; }).join('')}
        </tbody></table></div></div>`;
    },
  };
  Object.assign(PM.act, {
    'cust-filter': (el) => { ST.ui.custFilter = el.dataset.v; PM.render(); },
    'cust-detail': (el, e) => { if (e.target.closest('[data-act="remind"]')) return; const c = PM.cust(el.dataset.v);
      PM.drawer({ title: PM.nm(c), sub: `<span class="ltr">${c.phone}</span>`, wide: true, body: `
        <div class="grid grid-3"><div class="card flat card-pad"><div class="sm muted">${t('acc.owesUs')}</div><div class="big-total" style="font-size:1.6rem">${PM.money(c.balance)}</div></div>
          <div class="card flat card-pad"><div class="sm muted">${t('cust.limit')}</div><div class="big-total" style="font-size:1.6rem">${PM.money(c.limit)}</div></div>
          <div class="card flat card-pad"><div class="sm muted">${t('cust.last')}</div><div class="big-total" style="font-size:1.6rem">${PM.date(c.last, { day: 'numeric', month: 'short' })}</div></div></div>
        ${c.balance > c.limit ? `<div class="alert danger">${I('alert')}<span>${t('cust.overAlert')}</span></div>` : ''}
        <h3>${t('acc.statement')}</h3>${statement(c, 'cust')}
        ${c.chronic ? `<div class="card flat"><div class="card-head"><h3>${I('heart')} ${t('cust.chronicMeds')}</h3><span class="badge">${t('common.soon')} 1.x</span></div><div class="list">
          ${[['m10', 30, 6], ['m14', 30, 12]].map(([id, every, left]) => `<div class="list-item"><div class="grow"><b>${PM.medTitle(PM.med(id))}</b> <span class="sm faint"><bdi>${PM.med(id).strength}</bdi></span><div class="xs faint">${t('cust.every', { d: every })}</div></div><span class="badge ${left < 8 ? 'warning' : ''}">${t('cust.dueIn', { d: left })}</span></div>`).join('')}</div></div>` : ''}`,
        foot: `<button class="btn secondary" data-act="toast" data-msg="${t('print.sent')}">${I('printer')} ${t('acc.printStatement')}</button>${c.balance ? `<button class="btn secondary" data-act="remind" data-v="${c.id}">${I('message')} ${t('cust.remind')}</button>` : ''}<button class="btn primary" data-act="cust-pay" data-v="${c.id}">${I('wallet')} ${t('acc.receivePay')}</button>` }); },
    'cust-pay': (el) => payModal(PM.cust(el.dataset.v), 'cust'),
    remind: (el) => { const c = PM.cust(el.dataset.v);
      const msg = t('cust.waMsg', { n: PM.nm(c), v: PM.money(c.balance, { plain: true }) });
      PM.modal({ title: t('cust.remindTitle'), icon: 'message', body: `<div class="row gap-3">${U.avatarFor(c)}<div><b>${PM.nm(c)}</b><div class="xs faint ltr">${c.phone}</div></div></div>
        <div class="card flat card-pad" style="background:color-mix(in oklab,#25d366 10%,var(--surface));white-space:pre-line">${PM.esc(msg)}</div>
        <div class="xs faint">${t('cust.waHint')}</div>`, foot: `<button class="btn secondary" data-act="close">${t('common.cancel')}</button><button class="btn primary" data-act="close-toast" data-msg="${t('pos.waSent')}">${I('message')} ${t('reo.openWa')}</button>` }); },
    'new-customer': () => PM.modal({ title: t('cust.new'), icon: 'user', body: `<div class="grid grid-2">${U.field(t('common.name'), '<input class="input" autofocus>')}${U.field(t('common.phone'), '<input class="input" dir="ltr" placeholder="07xx xxx xxxx">')}
      ${U.field(t('cust.limit'), '<input class="input num" type="number" value="100000">', t('cust.limitHint'))}${U.field(t('sup.opening'), '<input class="input num" type="number" value="0">')}</div>
      <label class="check"><input type="checkbox"> ${t('cust.isChronic')}</label>`,
      foot: `<button class="btn secondary" data-act="close">${t('common.cancel')}</button><button class="btn primary" data-act="close-toast" data-msg="${t('common.saved')}">${t('common.save')}</button>` }),
  });

  /* ======================= Daily close ======================= */
  const NOTES = [50000, 25000, 10000, 5000, 1000, 500, 250];
  const closeCalc = () => {
    const done = D.sales.filter((s) => s.status === 'completed');
    const cash = done.filter((s) => s.pay === 'cash').reduce((a, s) => a + s.total, 0);
    const account = done.filter((s) => s.pay === 'account').reduce((a, s) => a + s.total, 0);
    const card = done.filter((s) => s.pay === 'card').reduce((a, s) => a + s.total, 0);
    const refunds = D.sales.filter((s) => s.status === 'returned').reduce((a, s) => a + s.total, 0);
    const exp = D.expenses.reduce((a, e) => a + e.amount, 0);
    const opening = 50000, custPays = 25000;
    const expected = opening + cash - refunds - exp + custPays;
    const counted = NOTES.reduce((a, n) => a + n * ((ST.ui.notes || {})[n] || 0), 0);
    return { cash, account, card, refunds, exp, opening, custPays, expected, counted, total: cash + account + card, profit: Math.round((cash + account + card - refunds) * 0.27) };
  };
  const closeSummary = () => { const c = closeCalc(), diff = c.counted - c.expected;
    return `<div class="row between"><span class="muted">${t('close.opening')}</span>${PM.money(c.opening)}</div>
      <div class="row between"><span class="muted">${t('close.cashSales')}</span>${PM.money(c.cash, { sign: true })}</div>
      <div class="row between"><span class="muted">${t('close.custPays')}</span>${PM.money(c.custPays, { sign: true })}</div>
      <div class="row between"><span class="muted">${t('close.refunds')}</span>${PM.money(-c.refunds)}</div>
      <div class="row between"><span class="muted">${t('close.expenses')}</span>${PM.money(-c.exp)}</div>
      <hr style="margin:4px 0"><div class="row between"><b>${t('close.expected')}</b><b class="lg">${PM.money(c.expected)}</b></div>
      <div class="row between"><b>${t('close.counted')}</b><b class="lg">${PM.money(c.counted)}</b></div>
      <div class="card flat card-pad row between" style="background:var(--${!c.counted ? 'surface-2' : diff === 0 ? 'success-soft' : 'warning-soft'})"><b>${t('close.diff')}</b>
        <b class="lg" style="color:var(--${!c.counted ? 'text-3' : diff === 0 ? 'success' : 'warning'})">${c.counted ? (diff === 0 ? `${I('check')} ${t('close.balanced')}` : PM.money(diff, { sign: true })) : '—'}</b></div>`; };
  PM.screens.close = {
    title: 'nav.close',
    render: () => { const c = closeCalc();
      return `${U.head(t('close.title'), PM.date(D.day(0), { weekday: 'long', day: 'numeric', month: 'long' }) + ' · ' + t('close.sub'), `<button class="btn secondary" data-act="toast" data-msg="${t('print.sent')}">${I('printer')} ${t('close.printZ')}</button>`)}
      <div class="grid grid-4">${U.kpi('cash', t('pay.cash'), PM.money(c.cash))}${U.kpi('user', t('pay.account'), PM.money(c.account), '', 'warning')}${U.kpi('card', t('pay.card'), PM.money(c.card), '', 'info')}
        ${PM.isOwner() ? U.kpi('trend', t('dash.profit'), PM.money(c.profit), t('close.profitSub'), 'success') : ''}</div>
      <div class="grid" style="grid-template-columns:minmax(0,1fr) minmax(0,1fr) 360px;align-items:start">
        <div class="card"><div class="card-head"><h3>${I('cash')} ${t('close.count')}</h3><button class="btn ghost sm" data-act="notes-clear">${t('pin.clear')}</button></div>
          <table class="table"><thead><tr><th>${t('close.note')}</th><th>${t('close.pieces')}</th><th class="end">${t('pos.total')}</th></tr></thead><tbody>
          ${NOTES.map((n) => `<tr><td class="bold">${PM.money(n)}</td><td><input class="input num" style="width:90px" type="number" min="0" value="${(ST.ui.notes || {})[n] || ''}" placeholder="0" data-input="note" data-n="${n}"></td><td class="end" id="note-${n}">${PM.money(n * ((ST.ui.notes || {})[n] || 0))}</td></tr>`).join('')}</tbody></table>
          <div class="card-foot"><button class="btn soft sm" data-act="notes-demo">${I('sparkle')} ${t('close.fillDemo')}</button></div></div>
        <div class="card"><div class="card-head"><h3>${I('receipt')} ${t('close.expensesTitle')}</h3><button class="btn soft sm" data-act="add-expense">${I('plus')} ${t('close.addExpense')}</button></div>
          <div class="list">${D.expenses.map((e) => `<div class="list-item"><div class="kpi-icon" style="width:36px;height:36px;border-radius:8px;display:grid;place-items:center;background:var(--surface-2)">${I(e.kind === 'generator' ? 'zap' : e.kind === 'rent' ? 'home' : e.kind === 'salary' ? 'users' : 'tag')}</div>
            <div class="grow"><div class="bold">${t('exp.k.' + e.kind)}</div><div class="xs faint">${PM.nm(e.note)}</div></div><b>${PM.money(e.amount)}</b></div>`).join('')}</div>
          <div class="card-foot row between"><span class="muted">${t('pos.total')}</span><b>${PM.money(c.exp)}</b></div></div>
        <div class="card" style="position:sticky;top:calc(var(--topbar-h) + 24px)"><div class="card-head"><h3>${t('close.drawer')}</h3></div>
          <div class="card-body col gap-2" id="close-sum">${closeSummary()}</div>
          <div class="card-foot col">${U.field(t('close.leave'), `<input class="input num" type="number" value="50000">`, t('close.leaveHint'))}
            <button class="btn primary lg block" data-act="close-day">${I('lock')} ${t('close.button')}</button><div class="xs faint">${I('archive')} ${t('close.backupNote')}</div></div></div>
      </div>`; },
  };
  PM.on.input.note = (el) => { (ST.ui.notes ||= {})[el.dataset.n] = Number(el.value) || 0; PM.part('note-' + el.dataset.n, PM.money(el.dataset.n * ST.ui.notes[el.dataset.n])); PM.part('close-sum', closeSummary()); };
  Object.assign(PM.act, {
    'notes-clear': () => { ST.ui.notes = {}; PM.render(); },
    'notes-demo': () => { ST.ui.notes = { 50000: 1, 25000: 2, 10000: 6, 5000: 5, 1000: 9, 500: 2, 250: 2 }; PM.render(); },
    'add-expense': () => PM.modal({ title: t('close.addExpense'), icon: 'receipt', size: 'narrow', body: `${U.field(t('close.kind'), `<select class="select">${['generator', 'rent', 'salary', 'electricity', 'other'].map((k) => `<option>${t('exp.k.' + k)}</option>`).join('')}</select>`)}
      ${U.field(t('acc.amount'), '<input class="input lg num" type="number" step="1000" autofocus>')}${U.field(t('common.note'), '<input class="input">')}`,
      foot: `<button class="btn secondary" data-act="close">${t('common.cancel')}</button><button class="btn primary" data-act="close-toast" data-msg="${t('common.saved')}">${t('common.save')}</button>` }),
    'close-day': () => { const c = closeCalc();
      if (!c.counted) { PM.toast(t('close.countFirst'), 'warn'); return; }
      PM.confirm({ title: t('close.q'), text: t('close.qBody'), ok: t('close.button'), icon: 'lock', onOk: () => {
        PM.modal({ title: t('close.running'), size: 'narrow', icon: 'archive', body: `<div class="col gap-3" id="close-prog">${[t('close.p1'), t('close.p2'), t('close.p3'), t('close.p4')].map((s, i) => `<div class="row" data-step="${i}"><span class="faint">${I('clock')}</span><span class="grow">${s}</span></div>`).join('')}<div class="progress"><span id="close-bar" style="width:0"></span></div></div>` });
        let i = 0; const tick = () => { const row = document.querySelector(`#close-prog [data-step="${i}"]`); if (row) row.firstElementChild.outerHTML = `<span style="color:var(--success)">${I('checkCircle')}</span>`; i++; const bar = document.getElementById('close-bar'); if (bar) bar.style.width = (i * 25) + '%';
          if (i < 4) setTimeout(tick, 450); else setTimeout(() => { PM.closeAll(); PM.modal({ title: t('close.done'), icon: 'checkCircle', iconKind: 'success', body: `<p class="muted">${t('close.doneBody')}</p>
            <div class="card flat card-pad row">${I('archive')}<div class="grow"><div class="mono bold">pharmacy-2026-12-19-2204.phbk</div><div class="xs faint">4.9 MB · ${t('bk.encrypted')}</div></div></div>
            <div class="alert warning">${I('alert')}<span>${t('close.copyOff')}</span></div>`,
            foot: `<button class="btn secondary" data-act="close-toast" data-msg="${t('bk.copied')}">${I('usb')} ${t('bk.toUsb')}</button><button class="btn secondary" data-act="close-toast" data-msg="${t('pos.waSent')}">${I('message')} ${t('bk.toWa')}</button><button class="btn primary" data-act="close">${t('common.done')}</button>` }); }, 400); };
        setTimeout(tick, 400); } }); },
  });
})();
