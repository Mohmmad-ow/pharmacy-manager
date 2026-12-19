/* Catalogue & stock (F06), receive purchase (F06), expiry (F07), reorder (F08), pricing (F05). */
(() => {
  const I = PM.icon, t = PM.t, U = PM.ui, D = PM.data, ST = PM.state;
  const CATS = ['pain', 'antibiotic', 'diabetes', 'heart', 'stomach', 'resp', 'allergy', 'skin', 'vitamins'];
  const r250 = (v) => Math.round(v / 250) * 250;

  /* ======================= Stock list ======================= */
  const stockFilter = (m) => {
    const f = ST.ui.stockFilter || 'all';
    const nb = PM.nearestBatch(m);
    return f === 'all' || (f === 'low' && m.stock > 0 && m.stock < m.min) || (f === 'out' && m.stock === 0) || (f === 'expiring' && nb && PM.daysUntil(nb.exp) <= 90) || (f === 'rx' && m.rx) || (f === 'chronic' && m.chronic);
  };
  const stockRows = () => {
    const meds = D.medicines.filter((m) => PM.matches(m, ST.ui.stockQ || '') && stockFilter(m) && (!ST.ui.stockCat || ST.ui.stockCat === 'all' || m.cat === ST.ui.stockCat));
    if (!meds.length) return `<tr><td colspan="7">${U.empty('pill', t('stock.none'), t('stock.noneSub'))}</td></tr>`;
    return meds.map((m) => { const nb = PM.nearestBatch(m), u = m.units[0];
      return `<tr class="clickable" data-act="med-detail" data-v="${m.id}"><td><div class="row gap-3"><div class="pcard-icon" style="width:36px;height:36px">${I('pill')}</div><div><div class="cell-title">${PM.medTitle(m)} ${m.rx ? `<span class="badge info">${t('pos.rx')}</span>` : ''}</div><div class="cell-sub">${m.sci}</div></div></div></td>
        <td><bdi>${m.strength}</bdi><div class="cell-sub">${PM.formName(m.form)}</div></td>
        <td><span class="badge ${PM.stockLevel(m)}">${PM.stockText(m)}</span><div class="cell-sub">${t('stock.minShort', { n: m.min })}</div></td>
        <td>${nb ? PM.expBadge(nb.exp) : '<span class="faint">—</span>'}<div class="cell-sub">${PM.n(m.batches.length)} ${t('stock.batches')}</div></td>
        <td class="end">${PM.money(u.price)}<div class="cell-sub">/${PM.unitName(u.n)}</div></td>
        <td class="end">${m.official ? PM.money(m.official) : '<span class="faint">—</span>'}${m.official && u.price > m.official ? `<div class="cell-sub" style="color:var(--warning)">${I('alert')} ${t('stock.above')}</div>` : ''}</td>
        <td class="end">${I('chevron', 'flip faint')}</td></tr>`; }).join('');
  };
  PM.screens.stock = {
    title: 'nav.stock',
    render: () => {
      const value = D.medicines.reduce((a, m) => a + m.batches.reduce((s, b) => s + b.qty * b.cost, 0), 0);
      const f = ST.ui.stockFilter || 'all';
      return `${U.head(t('nav.stock'), t('stock.sub'), `<button class="btn secondary" data-act="toast" data-msg="${t('common.exported')}">${I('download')} ${t('common.export')}</button>
        <button class="btn secondary" data-act="go" data-to="receive">${I('truck')} ${t('nav.receive')}</button><button class="btn primary" data-act="add-medicine">${I('plus')} ${t('stock.add')}</button>`)}
      <div class="grid grid-4">${U.kpi('pill', t('stock.items'), PM.n(D.medicines.length), t('stock.itemsSub', { n: D.medicines.reduce((a, m) => a + m.batches.length, 0) }))}
        ${PM.isOwner() ? U.kpi('wallet', t('stock.value'), PM.money(value), t('stock.valueSub'), 'success') : ''}
        ${U.kpi('calendar', t('stock.expiring90'), PM.n(D.medicines.filter((m) => { const b = PM.nearestBatch(m); return b && PM.daysUntil(b.exp) <= 90; }).length), t('stock.expiringSub'), 'warning')}
        ${U.kpi('alert', t('stock.lowOut'), `${PM.n(D.medicines.filter((m) => m.stock && m.stock < m.min).length)} <small>/ ${PM.n(D.medicines.filter((m) => !m.stock).length)}</small>`, t('stock.lowOutSub'), 'danger')}</div>
      <div class="card"><div class="card-head" style="flex-wrap:wrap">
        <div class="row wrap">${['all', 'low', 'out', 'expiring', 'rx', 'chronic'].map((k) => `<button class="chip ${f === k ? 'on' : ''}" data-act="stock-filter" data-v="${k}">${t('stock.f.' + k)}</button>`).join('')}</div>
        <div class="row"><select class="select" style="width:auto" data-change="stock-cat"><option value="all">${t('cat.all')}</option>${CATS.map((c) => `<option value="${c}" ${ST.ui.stockCat === c ? 'selected' : ''}>${t('cat.' + c)}</option>`).join('')}</select>
          ${U.search('stock-q', t('stock.search'), ST.ui.stockQ || '', 'stock-q')}</div></div>
        <div class="table-wrap"><table class="table"><thead><tr><th>${t('stock.medicine')}</th><th>${t('stock.strength')}</th><th>${t('stock.onHand')}</th><th>${t('stock.nearest')}</th><th class="end">${t('stock.price')}</th><th class="end">${t('stock.official')}</th><th></th></tr></thead>
          <tbody id="stock-rows">${stockRows()}</tbody></table></div></div>`;
    },
  };
  PM.on.input['stock-q'] = (el) => { ST.ui.stockQ = el.value; PM.part('stock-rows', stockRows()); };
  PM.on.change['stock-cat'] = (el) => { ST.ui.stockCat = el.value; PM.part('stock-rows', stockRows()); };

  const medDrawer = (id, tab = 'overview') => {
    const m = PM.med(id), tabs = ['overview', 'batches', 'units', 'history'];
    const body = {
      overview: () => `<div class="grid grid-2">
          <div class="card flat card-pad col"><span class="sm muted">${t('stock.onHand')}</span><span class="big-total" style="font-size:1.6rem">${PM.stockText(m)}</span><span class="xs faint">${PM.n(m.stock)} ${PM.formName(m.form)} · ${t('stock.minShort', { n: m.min })}</span></div>
          <div class="card flat card-pad col"><span class="sm muted">${t('stock.price')} / ${PM.unitName(m.units[0].n)}</span><span class="big-total" style="font-size:1.6rem">${PM.money(m.units[0].price)}</span><span class="xs faint">${m.official ? t('stock.officialIs', { v: PM.money(m.official, { plain: true }) }) : t('stock.noOfficial')}</span></div></div>
        <dl class="dl"><dt>${t('stock.tradeAr')}</dt><dd>${m.ar}</dd><dt>${t('stock.tradeEn')}</dt><dd class="ltr">${m.en}</dd><dt>${t('stock.sci')}</dt><dd>${m.sci}</dd>
          <dt>${t('stock.strength')}</dt><dd><bdi>${m.strength}</bdi> · ${PM.formName(m.form)}</dd><dt>${t('stock.category')}</dt><dd>${t('cat.' + m.cat)}</dd>
          <dt>${t('stock.barcode')}</dt><dd class="mono ltr">${m.barcode}</dd><dt>${t('stock.source')}</dt><dd><span class="badge accent">${I('book')} ${t('stock.fromLibrary')}</span></dd>
          <dt>${t('stock.flags')}</dt><dd class="row wrap">${m.rx ? `<span class="badge info">${t('pos.rx')}</span>` : ''}${m.chronic ? `<span class="badge">${t('stock.chronic')}</span>` : ''}${m.cold ? `<span class="badge info">${I('snow')} ${t('stock.cold')}</span>` : ''}${!m.rx && !m.chronic && !m.cold ? '—' : ''}</dd></dl>
        <div class="card flat"><div class="card-head"><h3>${I('label')} ${t('stock.defaultLabel')}</h3><button class="btn ghost sm" data-act="label-for" data-v="${m.id}">${t('common.edit')}</button></div>
          <div class="card-body sm">${m.instr ? PM.nm(D.instructions.find((i) => i.id === m.instr)) : `<span class="faint">${t('stock.noLabel')}</span>`}</div></div>
        ${PM.alternatives(m).length ? `<div class="card flat"><div class="card-head"><h3>${I('swap')} ${t('stock.alts')}</h3></div><div class="list">${PM.alternatives(m).map((a) => `<div class="list-item clickable" data-act="med-detail" data-v="${a.id}"><div class="grow bold">${PM.medTitle(a)}</div><span class="badge ${PM.stockLevel(a)}">${PM.stockText(a)}</span>${PM.money(a.units[0].price)}</div>`).join('')}</div></div>` : ''}`,
      batches: () => m.batches.length ? `<div class="card flat"><table class="table"><thead><tr><th>${t('stock.batch')}</th><th>${t('stock.expiry')}</th><th>${t('stock.qty')}</th><th>${t('stock.supplier')}</th>${PM.isOwner() ? `<th class="end">${t('stock.costBase')}</th>` : ''}</tr></thead><tbody>
        ${[...m.batches].sort((a, b) => a.exp.localeCompare(b.exp)).map((b, i) => `<tr><td class="mono bold">${b.no}${i === 0 ? ` <span class="badge accent">${t('stock.sellFirst')}</span>` : ''}</td><td>${PM.date(b.exp)}<div>${PM.expBadge(b.exp)}</div></td><td>${PM.n(b.qty)}</td><td>${PM.nm(PM.sup(b.sup))}</td>${PM.isOwner() ? `<td class="end">${PM.money(b.cost)}</td>` : ''}</tr>`).join('')}</tbody></table></div>
        <div class="alert info">${I('info')}<span>${t('stock.fefo')}</span></div>` : U.empty('box', t('stock.noBatches'), t('stock.noBatchesSub'), `<button class="btn primary" data-act="go" data-to="receive">${I('truck')} ${t('nav.receive')}</button>`),
      units: () => `<div class="card flat"><table class="table"><thead><tr><th>${t('stock.unit')}</th><th>${t('stock.contains')}</th><th class="end">${t('stock.price')}</th><th class="end">${t('stock.official')}</th><th>${t('stock.default')}</th></tr></thead><tbody>
        ${m.units.map((u, i) => `<tr><td class="bold">${PM.unitName(u.n)}</td><td>${PM.n(u.per)} ${PM.formName(m.form)}</td><td class="end"><input class="input num" style="width:120px;text-align:end" value="${u.price}"></td>
          <td class="end">${m.official ? PM.money(Math.round((m.official / m.units[0].per) * u.per)) : '—'}</td><td><input type="radio" name="du" ${i === 0 ? 'checked' : ''} style="accent-color:var(--accent)"></td></tr>`).join('')}</tbody></table></div>
        <div class="alert info">${I('info')}<span>${t('stock.unitsHint')}</span></div>`,
      history: () => `<div class="timeline">${[['truck', t('hist.purchase', { n: 240, s: PM.nm(PM.sup('s1')) }), D.day(-12)], ['cart', t('hist.sold', { n: 36 }), D.day(-1)], ['tag', t('hist.price', { a: PM.money(2750, { plain: true }), b: PM.money(3000, { plain: true }) }), D.day(0)], ['sliders', t('hist.adjust', { n: -2 }), D.day(-4)]]
        .map(([ic, txt, d]) => `<div class="tl-item"><div class="tl-icon">${I(ic)}</div><div>${txt}<div class="xs faint">${PM.nm(PM.user('u1'))}</div></div><span class="xs faint">${PM.date(d)}</span></div>`).join('')}</div>`,
    }[tab]();
    return { title: `${PM.medTitle(m)} <span class="muted" style="font-weight:500"><bdi>${m.strength}</bdi></span>`, sub: m.sci, wide: true,
      body: `<div class="tabs">${tabs.map((k) => `<button class="tab ${k === tab ? 'on' : ''}" data-act="med-tab" data-v="${m.id}" data-tab="${k}">${t('stock.tab.' + k)}</button>`).join('')}</div>${body}`,
      foot: `<button class="btn secondary" data-act="adjust-stock" data-v="${m.id}">${I('sliders')} ${t('stock.adjust')}</button><button class="btn secondary" data-act="label-for" data-v="${m.id}">${I('label')} ${t('stock.printLabel')}</button><button class="btn primary" data-act="edit-medicine" data-v="${m.id}">${I('edit')} ${t('common.edit')}</button>` };
  };
  Object.assign(PM.act, {
    'stock-filter': (el) => { ST.ui.stockFilter = el.dataset.v; PM.render(); },
    'med-detail': (el) => { PM.closeAll(); PM.drawer(medDrawer(el.dataset.v)); },
    'med-tab': (el) => { PM.close(); PM.drawer(medDrawer(el.dataset.v, el.dataset.tab)); },
    'label-for': (el) => PM.labelModal(el.dataset.v),
    'adjust-stock': (el) => { const m = PM.med(el.dataset.v);
      PM.modal({ title: t('stock.adjustTitle', { m: PM.medTitle(m) }), icon: 'sliders', body: `<p class="sm muted">${t('stock.adjustSub')}</p>
        <div class="grid grid-2">${U.field(t('stock.batch'), `<select class="select">${m.batches.map((b) => `<option>${b.no} · ${PM.n(b.qty)}</option>`).join('')}</select>`)}
          ${U.field(t('stock.change'), `<input class="input num" type="number" value="-2">`, t('stock.changeHint'))}</div>
        ${U.field(t('sale.reason'), `<select class="select"><option>${t('adj.r1')}</option><option>${t('adj.r2')}</option><option>${t('adj.r3')}</option><option>${t('adj.r4')}</option></select>`)}
        ${U.field(t('common.note'), `<textarea class="textarea"></textarea>`)}<div class="alert info">${I('history')}<span>${t('stock.adjustNote')}</span></div>`,
        foot: `<button class="btn secondary" data-act="close">${t('common.cancel')}</button><button class="btn primary" data-act="close-toast" data-msg="${t('stock.adjusted')}">${t('common.save')}</button>` }); },
    'close-toast': (el) => { PM.closeAll(); PM.toast(el.dataset.msg); },
    'add-medicine': () => medForm(),
    'edit-medicine': (el) => medForm(PM.med(el.dataset.v)),
  });
  const medForm = (m) => PM.modal({ title: m ? t('stock.editTitle') : t('stock.add'), icon: 'pill', size: 'wide', body: `
    ${m ? '' : `<div class="alert info">${I('book')}<div><b>${t('stock.fromLib')}</b><br><span class="sm">${t('stock.fromLibSub')}</span></div></div>${U.search('lib-q', t('stock.libSearch'))}`}
    <div class="grid grid-2">${U.field(t('stock.tradeAr'), `<input class="input" dir="rtl" value="${m ? m.ar : ''}">`)}${U.field(t('stock.tradeEn'), `<input class="input" dir="ltr" value="${m ? m.en : ''}">`)}
      ${U.field(t('stock.sci'), `<input class="input" dir="ltr" value="${m ? m.sci : ''}">`, t('stock.sciHint'))}${U.field(t('stock.barcode'), `<div class="input-wrap">${I('scan')}<input class="input mono" dir="ltr" value="${m ? m.barcode : ''}"></div>`)}
      ${U.field(t('stock.strength'), `<input class="input" dir="ltr" value="${m ? m.strength : ''}" placeholder="500 mg">`)}${U.field(t('stock.form'), `<select class="select">${['tablet', 'capsule', 'syrup', 'inhaler', 'spray', 'cream', 'pen', 'lozenge'].map((f) => `<option ${m && m.form === f ? 'selected' : ''}>${PM.formName(f)}</option>`).join('')}</select>`)}
      ${U.field(t('stock.category'), `<select class="select">${CATS.map((c) => `<option ${m && m.cat === c ? 'selected' : ''}>${t('cat.' + c)}</option>`).join('')}</select>`)}${U.field(t('stock.min'), `<input class="input num" type="number" value="${m ? m.min : 30}">`, t('stock.minHint'))}</div>
    <div class="label">${t('stock.unitsPrices')}</div>
    <div class="card flat"><table class="table"><thead><tr><th>${t('stock.unit')}</th><th>${t('stock.contains')}</th><th>${t('stock.price')}</th></tr></thead><tbody>
      ${(m ? m.units : [{ n: 'box', per: 30, price: '' }, { n: 'strip', per: 10, price: '' }, { n: 'unit', per: 1, price: '' }]).map((u) => `<tr><td class="bold">${PM.unitName(u.n)}</td><td><input class="input num" style="width:100px" value="${u.per}"></td><td><input class="input num" style="width:140px" value="${u.price}" placeholder="0"></td></tr>`).join('')}</tbody></table></div>
    <div class="row wrap gap-4"><label class="check"><input type="checkbox" ${m && m.rx ? 'checked' : ''}> ${t('pos.rx')}</label><label class="check"><input type="checkbox" ${m && m.chronic ? 'checked' : ''}> ${t('stock.chronic')}</label><label class="check"><input type="checkbox" ${m && m.cold ? 'checked' : ''}> ${t('stock.cold')}</label></div>`,
    foot: `<button class="btn secondary" data-act="close">${t('common.cancel')}</button><button class="btn primary" data-act="close-toast" data-msg="${t('stock.saved')}">${t('common.save')}</button>` });

  /* ======================= Receive purchase ======================= */
  const rcv = () => (ST.ui.rcv ||= { sup: 's1', inv: 'SH-24-11820', date: D.day(0), cur: 'IQD', rate: D.rate,
    lines: [{ med: 'm1', unit: 'box', qty: 10, bonus: 2, cost: 2200, batch: 'PN2502', exp: '2028-06-30' }, { med: 'm22', unit: 'box', qty: 5, bonus: 0, cost: 12300, batch: 'NX4410', exp: '2028-01-31' }, { med: 'm15', unit: 'box', qty: 6, bonus: 1, cost: 6800, batch: 'NV1290', exp: '2027-11-30' }] });
  const costIQD = (c) => (rcv().cur === 'USD' ? Math.round((c / 100) * (rcv().rate / 100)) : c);
  const rcvCalc = () => { const r = rcv(); let total = 0, units = 0, bonus = 0;
    r.lines.forEach((l) => { const m = PM.med(l.med), per = m.units.find((u) => u.n === l.unit).per; l.real = Math.round((costIQD(l.cost) * l.qty) / ((l.qty + l.bonus) * per)); total += costIQD(l.cost) * l.qty; units += l.qty * per; bonus += l.bonus * per; });
    return { total, units, bonus }; };
  const rcvLines = () => { const r = rcv(); rcvCalc();
    return r.lines.map((l, i) => { const m = PM.med(l.med);
      return `<tr><td><div class="cell-title">${PM.medTitle(m)}</div><div class="cell-sub"><bdi>${m.strength}</bdi> · ${PM.formName(m.form)}</div></td>
        <td><select class="select" style="width:96px" data-change="rcv" data-i="${i}" data-f="unit">${m.units.map((u) => `<option value="${u.n}" ${u.n === l.unit ? 'selected' : ''}>${PM.unitName(u.n)}</option>`).join('')}</select></td>
        <td><input class="input num" style="width:72px" type="number" min="1" value="${l.qty}" data-input="rcv" data-i="${i}" data-f="qty"></td>
        <td><input class="input num" style="width:64px" type="number" min="0" value="${l.bonus}" data-input="rcv" data-i="${i}" data-f="bonus"></td>
        <td><input class="input num" style="width:104px" type="number" value="${l.cost}" data-input="rcv" data-i="${i}" data-f="cost"><div class="cell-sub">${r.cur === 'USD' ? t('rcv.cents') : 'IQD'}</div></td>
        <td><input class="input mono" style="width:104px" value="${l.batch}" dir="ltr"></td>
        <td><input class="input" style="width:150px" type="date" value="${l.exp}"></td>
        <td class="end" id="real-${i}"><b>${PM.money(l.real)}</b><div class="cell-sub">/${PM.formName(m.form)}</div></td>
        <td><button class="btn danger-ghost icon sm" data-act="rcv-remove" data-i="${i}">${I('trash')}</button></td></tr>`; }).join(''); };
  const rcvSummary = () => { const c = rcvCalc(), s = PM.sup(rcv().sup);
    return `<div class="tot-row row between"><span class="muted">${t('rcv.lines')}</span><b>${PM.n(rcv().lines.length)}</b></div>
      <div class="row between"><span class="muted">${t('rcv.units')}</span><b>${PM.n(c.units)}</b></div>
      <div class="row between"><span class="muted">${t('rcv.bonus')}</span><b style="color:var(--success)">+${PM.n(c.bonus)}</b></div>
      <hr style="margin:4px 0"><div class="row between"><span class="bold">${t('rcv.total')}</span><span class="big-total" style="font-size:1.5rem">${PM.money(c.total)}</span></div>
      ${rcv().cur === 'USD' ? `<div class="xs faint">${t('rcv.atRate', { r: PM.rate(rcv().rate) })}</div>` : ''}
      <div class="alert info">${I('box')}<span>${t('rcv.balanceAfter', { s: PM.nm(s), v: PM.money(s.balance + c.total, { plain: true }) })}</span></div>`; };
  PM.screens.receive = {
    title: 'nav.receive',
    render: () => { const r = rcv();
      return `${U.head(t('rcv.title'), t('rcv.sub'), `<button class="btn secondary" data-act="toast" data-msg="${t('rcv.draftSaved')}">${I('archive')} ${t('rcv.draft')}</button>`)}
      <div class="grid" style="grid-template-columns:minmax(0,1fr) 340px;align-items:start">
        <div class="col gap-4">
          <div class="card card-body grid grid-4">
            ${U.field(t('stock.supplier'), `<select class="select" data-change="rcv-sup">${D.suppliers.map((s) => `<option value="${s.id}" ${s.id === r.sup ? 'selected' : ''}>${PM.nm(s)}</option>`).join('')}</select>`)}
            ${U.field(t('rcv.invoice'), `<input class="input mono" dir="ltr" value="${r.inv}">`)}
            ${U.field(t('rcv.date'), `<input class="input" type="date" value="${r.date}">`)}
            ${U.field(t('rcv.currency'), U.seg('rcv-cur', [['IQD', 'IQD'], ['USD', 'USD']], r.cur, 'block'))}
            ${r.cur === 'USD' ? U.field(t('rcv.rate'), `<input class="input num" dir="ltr" value="${(r.rate / 100).toFixed(2)}" data-input="rcv-rate">`, t('rcv.rateHint')) : ''}
          </div>
          <div class="card"><div class="card-head"><h3>${t('rcv.items')}</h3>${U.search('rcv-add', t('rcv.addItem'), '', 'rcv-add')}</div>
            <div id="rcv-suggest"></div>
            <div class="table-wrap"><table class="table"><thead><tr><th>${t('stock.medicine')}</th><th>${t('stock.unit')}</th><th>${t('stock.qty')}</th><th>${t('rcv.bonusShort')}</th><th>${t('rcv.unitCost')}</th><th>${t('stock.batch')}</th><th>${t('stock.expiry')}</th><th class="end">${t('rcv.realCost')}</th><th></th></tr></thead>
              <tbody id="rcv-lines">${rcvLines()}</tbody></table></div>
            <div class="card-foot sm muted">${I('info')} ${t('rcv.realHint')}</div></div>
        </div>
        <div class="card" style="position:sticky;top:calc(var(--topbar-h) + 24px)"><div class="card-head"><h3>${t('rcv.summary')}</h3></div>
          <div class="card-body col gap-3" id="rcv-sum">${rcvSummary()}</div>
          <div class="card-foot col"><label class="check sm"><input type="checkbox"> ${t('rcv.paidNow')}</label>
            <button class="btn primary lg block" data-act="rcv-save">${I('check')} ${t('rcv.save')}</button></div></div>
      </div>`; },
  };
  const rcvRefresh = (full) => { if (full) PM.part('rcv-lines', rcvLines()); else rcv().lines.forEach((l, i) => PM.part('real-' + i, `<b>${PM.money(l.real)}</b><div class="cell-sub">/${PM.formName(PM.med(l.med).form)}</div>`)); PM.part('rcv-sum', rcvSummary()); };
  PM.on.input.rcv = (el) => { const l = rcv().lines[el.dataset.i]; l[el.dataset.f] = Math.max(0, Number(el.value) || 0); rcvCalc(); rcvRefresh(false); };
  PM.on.change.rcv = (el) => { rcv().lines[el.dataset.i][el.dataset.f] = el.value; rcvRefresh(true); };
  PM.on.change['rcv-sup'] = (el) => { rcv().sup = el.value; rcvRefresh(false); };
  PM.on.input['rcv-rate'] = (el) => { rcv().rate = Math.round(parseFloat(el.value) * 100) || D.rate; rcvRefresh(true); };
  PM.on.input['rcv-add'] = (el) => { const q = el.value; PM.part('rcv-suggest', q ? `<div class="list" style="border-bottom:1px solid var(--border)">${D.medicines.filter((m) => PM.matches(m, q)).slice(0, 5).map((m) => `<div class="list-item clickable" data-act="rcv-pick" data-v="${m.id}">${I('plus', 'faint')}<div class="grow"><b>${PM.medTitle(m)}</b> <span class="sm faint"><bdi>${m.strength}</bdi> · ${m.sci}</span></div><span class="badge ${PM.stockLevel(m)}">${PM.stockText(m)}</span></div>`).join('')}</div>` : ''); };
  Object.assign(PM.act, {
    'rcv-cur': (el) => { const r = rcv(); if (r.cur === el.dataset.v) return; r.lines.forEach((l) => { l.cost = el.dataset.v === 'USD' ? Math.round((l.cost / (r.rate / 100)) * 100) : Math.round((l.cost / 100) * (r.rate / 100)); }); r.cur = el.dataset.v; PM.render(); },
    'rcv-pick': (el) => { const m = PM.med(el.dataset.v); rcv().lines.push({ med: m.id, unit: m.units[0].n, qty: 1, bonus: 0, cost: Math.round(m.units[0].price * 0.75), batch: '', exp: D.day(365) }); document.getElementById('rcv-add').value = ''; PM.part('rcv-suggest', ''); rcvRefresh(true); },
    'rcv-remove': (el) => { rcv().lines.splice(el.dataset.i, 1); rcvRefresh(true); },
    'rcv-save': () => PM.confirm({ title: t('rcv.saveQ'), text: t('rcv.saveBody', { n: rcv().lines.length, v: PM.money(rcvCalc().total, { plain: true }), s: PM.nm(PM.sup(rcv().sup)) }), ok: t('rcv.save'), icon: 'truck',
      onOk: () => { ST.ui.rcv = null; PM.go('stock'); PM.toast(t('rcv.saved')); } }),
  });

  /* ======================= Expiry list ======================= */
  PM.screens.expiry = {
    title: 'nav.expiry',
    render: () => {
      const tab = ST.ui.expTab || '30';
      const all = D.medicines.flatMap((m) => m.batches.filter((b) => b.qty > 0).map((b) => ({ m, b, d: PM.daysUntil(b.exp) })));
      const inTab = (x, k) => (k === 'expired' ? x.d < 0 : x.d >= 0 && x.d <= Number(k));
      const rows = all.filter((x) => inTab(x, tab)).sort((a, b) => a.d - b.d);
      const atRisk = rows.reduce((a, x) => a + x.b.qty * x.b.cost, 0);
      return `${U.head(t('nav.expiry'), t('exp.sub'), `<button class="btn secondary" data-act="toast" data-msg="${t('print.sent')}">${I('printer')} ${t('common.print')}</button><button class="btn secondary" data-act="toast" data-msg="${t('pos.waSent')}">${I('message')} ${t('common.share')}</button>`)}
      <div class="tabs">${['30', '60', '90', 'expired'].map((k) => `<button class="tab ${tab === k ? 'on' : ''}" data-act="exp-tab" data-v="${k}">${k === 'expired' ? t('exp.expired') : t('exp.within', { d: Number(k) })} <span class="badge ${k === 'expired' ? 'danger' : k === '30' ? 'danger' : 'warning'}">${PM.n(all.filter((x) => inTab(x, k)).length)}</span></button>`).join('')}</div>
      <div class="grid grid-3">${U.kpi('layers', t('exp.batches'), PM.n(rows.length), '', 'warning')}${U.kpi('box', t('exp.units'), PM.n(rows.reduce((a, x) => a + x.b.qty, 0)), '', 'warning')}${PM.isOwner() ? U.kpi('wallet', t('exp.atRisk'), PM.money(atRisk), t('exp.atRiskSub'), 'danger') : ''}</div>
      ${tab === 'expired' && rows.length ? `<div class="alert danger">${I('alert')}<span>${t('exp.blocked')}</span></div>` : ''}
      <div class="card"><div class="table-wrap"><table class="table"><thead><tr><th>${t('stock.medicine')}</th><th>${t('stock.batch')}</th><th>${t('stock.supplier')}</th><th>${t('stock.qty')}</th><th>${t('stock.expiry')}</th>${PM.isOwner() ? `<th class="end">${t('exp.cost')}</th>` : ''}<th class="end">${t('common.actions')}</th></tr></thead><tbody>
        ${rows.map(({ m, b }) => `<tr><td><div class="cell-title">${PM.medTitle(m)}</div><div class="cell-sub"><bdi>${m.strength}</bdi> · ${m.sci}</div></td><td class="mono">${b.no}</td><td>${PM.nm(PM.sup(b.sup))}<div class="cell-sub ltr">${PM.sup(b.sup).phone}</div></td>
          <td>${PM.n(b.qty)} ${PM.formName(m.form)}</td><td>${PM.date(b.exp)}<div>${PM.expBadge(b.exp)}</div></td>${PM.isOwner() ? `<td class="end">${PM.money(b.qty * b.cost)}</td>` : ''}
          <td class="end"><div class="row end"><button class="btn secondary sm" data-act="toast" data-msg="${t('exp.returnNoted')}">${I('return')} ${t('exp.return')}</button><button class="btn danger-ghost sm" data-act="write-off" data-v="${b.no}">${t('exp.writeOff')}</button></div></td></tr>`).join('')}
        </tbody></table>${rows.length ? '' : U.empty('checkCircle', t('exp.none'), t('exp.noneSub'))}</div></div>`;
    },
  };
  Object.assign(PM.act, {
    'exp-tab': (el) => { ST.ui.expTab = el.dataset.v; PM.render(); },
    'write-off': (el) => PM.confirm({ title: t('exp.writeOffQ'), text: t('exp.writeOffBody', { b: el.dataset.v }), ok: t('exp.writeOff'), danger: true, onOk: () => { D.medicines.forEach((m) => m.batches.forEach((b) => { if (b.no === el.dataset.v) b.qty = 0; })); PM.render(); PM.toast(t('exp.writtenOff')); } }),
  });

  /* ======================= Reorder list ======================= */
  PM.screens.reorder = {
    title: 'nav.reorder',
    render: () => {
      const low = D.medicines.filter((m) => m.stock < m.min);
      const by = {}; low.forEach((m) => { const sup = (m.batches[m.batches.length - 1] || {}).sup || 's4'; (by[sup] ||= []).push(m); });
      return `${U.head(t('nav.reorder'), t('reo.sub'), `<button class="btn secondary" data-act="toast" data-msg="${t('print.sent')}">${I('printer')} ${t('reo.printAll')}</button>`)}
      <div class="alert info">${I('info')}<span>${t('reo.hint')}</span></div>
      <div class="grid grid-2">${Object.entries(by).map(([sid, meds]) => { const s = PM.sup(sid);
        return `<div class="card"><div class="card-head"><div class="row gap-3">${U.avatarFor(s)}<div><h3>${PM.nm(s)}</h3><div class="xs faint ltr">${s.phone}</div></div></div><span class="badge">${t('reo.items', { n: meds.length })}</span></div>
          <table class="table"><thead><tr><th>${t('stock.medicine')}</th><th>${t('stock.onHand')}</th><th>${t('reo.order')}</th></tr></thead><tbody>
          ${meds.map((m) => { const u = m.units[0], need = Math.max(1, Math.ceil((m.min * 2 - m.stock) / u.per));
            return `<tr><td><div class="cell-title">${PM.medTitle(m)}</div><div class="cell-sub"><bdi>${m.strength}</bdi> · ${t('stock.minShort', { n: m.min })}</div></td><td><span class="badge ${PM.stockLevel(m)}">${PM.stockText(m)}</span></td>
              <td><div class="row"><input class="input num" style="width:70px" type="number" value="${need}"><span class="sm muted">${PM.unitName(u.n, need)}</span></div></td></tr>`; }).join('')}</tbody></table>
          <div class="card-foot row end"><button class="btn ghost sm" data-act="toast" data-msg="${t('print.sent')}">${I('printer')} ${t('common.print')}</button><button class="btn primary sm" data-act="reorder-wa" data-v="${sid}">${I('message')} ${t('reo.sendWa')}</button></div></div>`; }).join('')}</div>`;
    },
  };
  PM.act['reorder-wa'] = (el) => { const s = PM.sup(el.dataset.v), meds = D.medicines.filter((m) => m.stock < m.min && ((m.batches[m.batches.length - 1] || {}).sup || 's4') === s.id);
    const msg = `${t('reo.waHello', { s: PM.nm(s) })}\n${meds.map((m) => `• ${m.en} ${m.strength} — ${PM.n(Math.max(1, Math.ceil((m.min * 2 - m.stock) / m.units[0].per)))} ${PM.unitName(m.units[0].n, 2)}`).join('\n')}\n${t('reo.waThanks')}`;
    PM.modal({ title: t('reo.waTitle'), icon: 'message', body: `<div class="card flat card-pad" style="background:color-mix(in oklab,#25d366 10%,var(--surface));white-space:pre-line">${PM.esc(msg)}</div><div class="xs faint">${t('reo.waHint')}</div>`,
      foot: `<button class="btn secondary" data-act="close">${t('common.cancel')}</button><button class="btn primary" data-act="close-toast" data-msg="${t('pos.waSent')}">${I('message')} ${t('reo.openWa')}</button>` }); };

  /* ======================= Pricing & exchange rate ======================= */
  PM.screens.pricing = {
    title: 'nav.pricing',
    render: () => {
      const oldR = D.rate, newR = ST.ui.newRate || 148000, f = newR / oldR;
      const rows = D.medicines.filter((m) => m.units[0].price >= 4000).slice(0, 14).map((m) => { const o = m.units[0].price, n = r250(o * f); return { m, o, n, warn: m.official && n > m.official }; });
      return `${U.head(t('nav.pricing'), t('price.sub'))}
      <div class="grid" style="grid-template-columns:360px minmax(0,1fr);align-items:start">
        <div class="col gap-4">
          <div class="card card-body col gap-4"><div class="row between"><span class="label">${t('price.current')}</span><span class="xs faint">${t('price.setOn', { d: PM.date(D.day(-1)) })}</span></div>
            <div class="big-total ltr">${PM.rate(oldR)} <span class="sm muted">IQD / $</span></div>
            ${U.field(t('price.new'), `<input class="input lg num" dir="ltr" value="${(newR / 100).toFixed(2)}" data-change="new-rate">`)}
            <div class="row between"><span class="muted">${t('price.change')}</span><span class="badge ${f >= 1 ? 'danger' : 'success'}">${f >= 1 ? '+' : ''}${PM.n((f - 1) * 100, 2)}%</span></div></div>
          <div class="card"><div class="card-head"><h3>${t('price.rules')}</h3><button class="btn ghost sm">${I('plus')}</button></div><div class="list">
            ${[['pain', 30], ['antibiotic', 25], ['heart', 22], ['diabetes', 20], ['vitamins', 35]].map(([c, p]) => `<div class="list-item"><span class="grow">${t('cat.' + c)}</span><div class="input-wrap" style="width:96px"><input class="input num" value="${p}" style="text-align:end;padding-inline-end:28px"><span class="suffix">%</span></div></div>`).join('')}
            </div><div class="card-foot xs faint">${t('price.rulesHint')}</div></div>
          <div class="card card-body"><div class="setting-row" style="padding:0"><div class="setting-text"><b>${t('price.round')}</b><span>${t('price.roundSub')}</span></div><select class="select" style="width:auto"><option>250</option><option>500</option><option>1000</option></select></div></div>
        </div>
        <div class="card"><div class="card-head"><div><h3>${t('price.preview')}</h3><div class="xs faint">${t('price.previewSub', { n: rows.length })}</div></div>
          <div class="row"><label class="check sm"><input type="checkbox" checked> ${t('common.selectAll')}</label></div></div>
          <div class="table-wrap"><table class="table"><thead><tr><th></th><th>${t('stock.medicine')}</th><th class="end">${t('price.old')}</th><th class="end">${t('price.newPrice')}</th><th class="end">${t('price.diff')}</th><th>${t('stock.official')}</th></tr></thead><tbody>
            ${rows.map((r) => `<tr><td><input type="checkbox" ${r.warn ? '' : 'checked'} style="width:18px;height:18px;accent-color:var(--accent)"></td><td><div class="cell-title">${PM.medTitle(r.m)}</div><div class="cell-sub"><bdi>${r.m.strength}</bdi> · /${PM.unitName(r.m.units[0].n)}</div></td>
              <td class="end muted">${PM.money(r.o)}</td><td class="end"><input class="input num" style="width:110px;text-align:end;font-weight:650" value="${r.n}"></td>
              <td class="end"><span class="badge ${r.n > r.o ? 'danger' : r.n < r.o ? 'success' : ''}">${PM.money(r.n - r.o, { plain: true, sign: true })}</span></td>
              <td>${r.m.official ? (r.warn ? `<span class="badge warning">${I('alert')} ${t('price.over', { v: PM.money(r.m.official, { plain: true }) })}</span>` : `<span class="xs faint">${PM.money(r.m.official)}</span>`) : '<span class="faint">—</span>'}</td></tr>`).join('')}</tbody></table></div>
          <div class="card-foot row between"><span class="sm muted">${I('history')} ${t('price.audit')}</span><button class="btn primary" data-act="apply-prices">${I('check')} ${t('price.apply')}</button></div></div>
      </div>`;
    },
  };
  PM.on.change['new-rate'] = (el) => { ST.ui.newRate = Math.round(parseFloat(el.value) * 100) || D.rate; PM.render(); };
  PM.act['apply-prices'] = () => PM.confirm({ title: t('price.applyQ'), text: t('price.applyBody'), ok: t('price.apply'), onOk: () => { D.prevRate = D.rate; D.rate = ST.ui.newRate || 148000; ST.ui.newRate = null; PM.render(); PM.toast(t('price.applied')); } });
})();
