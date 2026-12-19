/* Labels (F14), library (F13), backup (F16), users (F12), audit log (F17), settings (F19, F20). */
(() => {
  const I = PM.icon, t = PM.t, U = PM.ui, D = PM.data, ST = PM.state;

  /* ======================= Instruction labels ======================= */
  const TIMES = [['sunrise', 'lbl.morning'], ['sun', 'lbl.noon'], ['sunset', 'lbl.evening'], ['moon', 'lbl.night']];
  const lbl = () => (ST.ui.lbl ||= { med: 'm4', patient: PM.isAr() ? 'أحمد علي' : 'Ahmed Ali', dose: null, times: [1, 0, 1, 0], food: 'after', days: 7, note: '', large: false, tpl: 'i3' });
  PM.labelHTML = (L = lbl()) => {
    const m = PM.med(L.med), ar = PM.isAr();
    const tpl = D.instructions.find((i) => i.id === L.tpl);
    const dose = L.dose || (tpl ? PM.nm(tpl.dose) : '');
    return `<div class="paper label-paper ${L.large ? 'large' : ''}" dir="${ar ? 'rtl' : 'ltr'}">
      <div class="l-head"><span>${ar ? 'صيدلية النور' : 'Al-Noor Pharmacy'}</span><span style="font-size:11px">${PM.date(D.day(0))}</span></div>
      ${L.patient ? `<div style="font-weight:700">${PM.esc(L.patient)}</div>` : ''}
      <div class="l-med">${m.en} <bdi>${m.strength}</bdi></div>
      <div class="l-dose">${PM.esc(dose)}</div>
      <div class="l-times">${TIMES.map(([ic, k], i) => `<div class="l-time ${L.times[i] ? '' : 'off'}"><svg viewBox="0 0 24 24">${PM.ICONS[ic]}</svg>${t(k)}<div style="font-size:15px">${L.times[i] ? '✔' : '✘'}</div></div>`).join('')}</div>
      <div class="l-foot"><span>${t('lbl.food.' + L.food)}</span><span>${L.days ? t('lbl.forDays', { d: L.days }) : t('lbl.asNeeded')}</span></div>
      ${L.note ? `<div style="margin-top:6px;font-size:12px">${PM.esc(L.note)}</div>` : ''}</div>`;
  };
  const labelEditor = () => { const L = lbl();
    return `<div class="col gap-4">
      ${U.field(t('lbl.template'), `<div class="row wrap">${D.instructions.map((i) => `<button class="chip ${L.tpl === i.id ? 'on' : ''}" data-act="lbl-tpl" data-v="${i.id}">${PM.nm(i)}</button>`).join('')}</div>`)}
      <div class="grid grid-2">${U.field(t('stock.medicine'), `<select class="select" data-change="lbl" data-f="med">${D.medicines.map((m) => `<option value="${m.id}" ${m.id === L.med ? 'selected' : ''}>${PM.medTitle(m)} <bdi>${m.strength}</bdi></option>`).join('')}</select>`)}
        ${U.field(t('lbl.patient'), `<input class="input" value="${PM.esc(L.patient)}" data-input="lbl" data-f="patient" placeholder="${t('common.optional')}">`)}
        ${U.field(t('lbl.dose'), `<input class="input" value="${PM.esc(L.dose || PM.nm(D.instructions.find((i) => i.id === L.tpl)?.dose))}" data-input="lbl" data-f="dose">`)}
        ${U.field(t('lbl.days'), `<input class="input num" type="number" min="0" value="${L.days}" data-input="lbl" data-f="days">`, t('lbl.daysHint'))}</div>
      ${U.field(t('lbl.times'), `<div class="grid grid-4" style="gap:8px">${TIMES.map(([ic, k], i) => `<button class="btn ${L.times[i] ? 'soft' : 'secondary'}" style="height:64px;flex-direction:column;gap:2px" data-act="lbl-time" data-i="${i}">${I(ic, 'lg')}<span class="sm">${t(k)}</span></button>`).join('')}</div>`)}
      ${U.field(t('lbl.food'), U.seg('lbl-food', [['before', t('lbl.food.before')], ['with', t('lbl.food.with')], ['after', t('lbl.food.after')], ['any', t('lbl.food.any')]], L.food, 'block'))}
      ${U.field(t('common.note'), `<input class="input" value="${PM.esc(L.note)}" data-input="lbl" data-f="note" placeholder="${t('lbl.notePh')}">`)}
      <div class="setting-row"><div class="setting-text"><b>${t('lbl.large')}</b><span>${t('lbl.largeSub')}</span></div>${U.sw(L.large, 'lbl-large')}</div>
      <div class="alert info">${I('info')}<span>${t('lbl.disclaimer')}</span></div></div>`; };
  const labelRefresh = () => PM.part('lbl-preview', PM.labelHTML());
  PM.screens.labels = {
    title: 'nav.labels',
    render: () => `${U.head(t('nav.labels'), t('lbl.sub'), `<button class="btn secondary" data-act="lbl-save-default">${I('star')} ${t('lbl.saveDefault')}</button><button class="btn primary" data-act="toast" data-msg="${t('print.sent')}">${I('printer')} ${t('common.print')}</button>`)}
      <div class="grid" style="grid-template-columns:minmax(0,1.1fr) minmax(0,1fr);align-items:start">
        <div class="card card-body" id="lbl-editor">${labelEditor()}</div>
        <div class="col gap-4" style="position:sticky;top:calc(var(--topbar-h) + 24px)">
          <div class="card"><div class="card-head"><h3>${t('lbl.preview')}</h3><span class="badge">${t('lbl.paper', { w: PM.prefs.printer })}</span></div>
            <div class="printer-stage" id="lbl-preview">${PM.labelHTML()}</div></div>
          <div class="card"><div class="card-head"><h3>${t('lbl.templates')}</h3><button class="btn ghost sm">${I('plus')} ${t('lbl.newTpl')}</button></div>
            <div class="list">${D.instructions.map((i) => `<div class="list-item"><div class="grow"><div class="bold">${PM.nm(i)}</div><div class="xs faint">${PM.nm(i.dose)} · ${i.days ? t('lbl.forDays', { d: i.days }) : t('lbl.asNeeded')}</div></div>
              <span class="row gap-1 faint">${TIMES.map(([ic], k) => (i.times[k] ? I(ic) : '')).join('')}</span></div>`).join('')}</div></div>
        </div></div>`,
  };
  PM.on.input.lbl = (el) => { const L = lbl(); L[el.dataset.f] = el.dataset.f === 'days' ? Number(el.value) || 0 : el.value; labelRefresh(); };
  PM.on.change.lbl = (el) => { const L = lbl(); L[el.dataset.f] = el.value; const m = PM.med(el.value); if (m.instr) { L.tpl = m.instr; const tp = D.instructions.find((i) => i.id === m.instr); L.times = [...tp.times]; L.food = tp.food; L.days = tp.days; L.dose = null; } PM.part('lbl-editor', labelEditor()); labelRefresh(); };
  Object.assign(PM.act, {
    'lbl-time': (el) => { const L = lbl(); L.times[el.dataset.i] ^= 1; el.classList.toggle('soft'); el.classList.toggle('secondary'); labelRefresh(); },
    'lbl-food': (el) => { lbl().food = el.dataset.v; el.parentElement.querySelectorAll('button').forEach((b) => b.classList.toggle('on', b === el)); labelRefresh(); },
    'lbl-large': (el) => { lbl().large = el.checked; labelRefresh(); },
    'lbl-tpl': (el) => { const L = lbl(), tp = D.instructions.find((i) => i.id === el.dataset.v); Object.assign(L, { tpl: tp.id, times: [...tp.times], food: tp.food, days: tp.days, dose: null }); PM.part('lbl-editor', labelEditor()); labelRefresh(); },
    'lbl-save-default': () => PM.toast(t('lbl.defaultSaved', { m: PM.medTitle(PM.med(lbl().med)) })),
  });
  PM.labelModal = (medId) => { const L = lbl(); L.med = medId; const m = PM.med(medId); if (m.instr) { const tp = D.instructions.find((i) => i.id === m.instr); Object.assign(L, { tpl: tp.id, times: [...tp.times], food: tp.food, days: tp.days, dose: null }); }
    PM.modal({ title: t('lbl.forMed', { m: PM.medTitle(m) }), icon: 'label', size: 'wide', body: `<div class="grid grid-2" style="align-items:start"><div id="lbl-editor">${labelEditor()}</div><div class="printer-stage" id="lbl-preview">${PM.labelHTML()}</div></div>`,
      foot: `<button class="btn secondary" data-act="lbl-save-default">${I('star')} ${t('lbl.saveDefault')}</button><button class="btn primary" data-act="close-toast" data-msg="${t('print.sent')}">${I('printer')} ${t('common.print')}</button>` }); };

  /* ======================= Medicine library ======================= */
  PM.screens.library = {
    title: 'nav.library',
    render: () => `${U.head(t('nav.library'), t('lib.sub'))}
      <div class="grid grid-3">
        <div class="card card-body col gap-3"><div class="row between"><span class="label">${t('lib.installed')}</span><span class="badge success">${I('shield')} ${t('lib.signed')}</span></div>
          <div class="big-total ltr" style="font-size:1.8rem">2026-12</div><div class="sm muted">${t('lib.items', { n: 4812 })} · ${PM.date(D.day(-2))}</div></div>
        <div class="card card-body col gap-3"><div class="row between"><span class="label">${t('lib.available')}</span><span class="badge info">${t('lib.new')}</span></div>
          <div class="big-total ltr" style="font-size:1.8rem">2027-01</div><div class="sm muted">${t('lib.changes', { a: 46, c: 128 })}</div>
          <div class="row"><button class="btn primary sm" data-act="lib-update">${I('download')} ${t('lib.download')}</button><button class="btn secondary sm" data-act="lib-file">${I('usb')} ${t('lib.fromFile')}</button></div></div>
        <div class="card card-body col gap-3"><div class="row between"><span class="label">${t('lib.support')}</span><span class="badge success">${t('lib.active')}</span></div>
          <div class="big-total" style="font-size:1.8rem">${PM.date('2027-12-31', { month: 'short', year: 'numeric' })}</div><div class="sm muted">${t('lib.supportSub')}</div></div></div>
      <div class="card"><div class="card-head"><div><h3>${t('lib.diffs')}</h3><div class="xs faint">${t('lib.diffsSub')}</div></div>
        <div class="row"><button class="btn secondary sm" data-act="lib-all" data-v="mine">${t('lib.keepAll')}</button><button class="btn secondary sm" data-act="lib-all" data-v="lib">${t('lib.takeAll')}</button></div></div>
        <div class="table-wrap"><table class="table"><thead><tr><th>${t('stock.medicine')}</th><th>${t('lib.field')}</th><th>${t('lib.mine')}</th><th>${t('lib.theirs')}</th><th class="end">${t('lib.decision')}</th></tr></thead><tbody>
          ${D.libraryDiffs.map((d, i) => { const m = PM.med(d.med), fmt = (v) => (typeof v === 'number' ? PM.money(v) : PM.esc(v));
            return `<tr><td><div class="cell-title">${PM.medTitle(m)}</div><div class="cell-sub"><bdi>${m.strength}</bdi></div></td><td>${t('lib.f.' + d.field)}</td>
              <td><div class="diff-cell"><span class="bold">${fmt(d.mine)}</span><span class="xs faint">${t('lib.editedByYou')}</span></div></td><td><div class="diff-cell"><span class="diff-new">${fmt(d.lib)}</span></div></td>
              <td class="end">${U.seg('lib-pick', [['mine', t('lib.keep')], ['lib', t('lib.take')], ['later', t('lib.later')]], d.pick || 'later').replace(/data-act="lib-pick"/g, `data-act="lib-pick" data-i="${i}"`)}</td></tr>`; }).join('')}</tbody></table></div>
        <div class="card-foot row between"><span class="sm muted">${I('info')} ${t('lib.rule')}</span><button class="btn primary" data-act="lib-apply">${I('check')} ${t('lib.apply')}</button></div></div>
      <div class="card"><div class="card-head"><h3>${t('lib.history')}</h3></div><div class="list">
        ${[['2026-12', D.day(-2), 312, 'internet'], ['2026-11', D.day(-33), 188, 'file'], ['2026-10', D.day(-64), 2048, 'setup']].map(([v, d, n, via]) => `<div class="list-item"><span class="badge ltr">${v}</span><span class="grow">${t('lib.merged', { n })}</span><span class="badge">${t('lib.via.' + via)}</span><span class="xs faint">${PM.date(d)}</span></div>`).join('')}</div></div>`,
  };
  Object.assign(PM.act, {
    'lib-pick': (el) => { D.libraryDiffs[el.dataset.i].pick = el.dataset.v; el.parentElement.querySelectorAll('button').forEach((b) => b.classList.toggle('on', b === el)); },
    'lib-all': (el) => { D.libraryDiffs.forEach((d) => (d.pick = el.dataset.v)); PM.render(); },
    'lib-apply': () => { const n = D.libraryDiffs.filter((d) => d.pick && d.pick !== 'later').length; D.libraryDiffs = D.libraryDiffs.filter((d) => !d.pick || d.pick === 'later'); PM.render(); PM.toast(t('lib.applied', { n })); },
    'lib-update': () => { PM.modal({ title: t('lib.downloading'), icon: 'download', size: 'narrow', body: `<div class="col gap-3"><div class="row between sm"><span class="mono">library-2027-01.db</span><span>2.4 MB</span></div><div class="progress"><span id="lib-bar" style="width:5%"></span></div><div class="xs faint" id="lib-step">${t('lib.step1')}</div></div>` });
      let p = 5; const iv = setInterval(() => { p += 19; const b = document.getElementById('lib-bar'); if (!b) return clearInterval(iv); b.style.width = Math.min(p, 100) + '%'; if (p > 60) document.getElementById('lib-step').textContent = t('lib.step2');
        if (p >= 100) { clearInterval(iv); setTimeout(() => { PM.closeAll(); PM.toast(t('lib.updated')); }, 300); } }, 350); },
    'lib-file': () => PM.toast(t('lib.pickFile'), 'warn'),
  });

  /* ======================= Backup & restore ======================= */
  PM.screens.backup = {
    title: 'nav.backup',
    render: () => `${U.head(t('nav.backup'), t('bk.sub'), `<button class="btn secondary" data-act="restore-file">${I('upload')} ${t('bk.restore')}</button><button class="btn primary" data-act="backup-now">${I('archive')} ${t('bk.now')}</button>`)}
      <div class="alert warning">${I('alert')}<div><b>${t('alerts.offDevice')}</b><br><span class="sm">${t('bk.offWarn')}</span></div><button class="btn secondary sm" data-act="close-toast" data-msg="${t('bk.copied')}" style="margin-inline-start:auto">${I('usb')} ${t('bk.toUsb')}</button></div>
      <div class="grid grid-3">${U.kpi('clock', t('bk.last'), PM.digits('22:05'), PM.date(D.day(-1)), 'success')}${U.kpi('archive', t('bk.onDevice'), `${PM.n(D.backups.length)} <small>/ ${PM.n(14)}</small>`, t('bk.keep14'))}${U.kpi('usb', t('bk.lastOff'), PM.date(D.day(-3), { day: 'numeric', month: 'short' }), t('bk.lastOffSub'), 'warning')}</div>
      <div class="card"><div class="card-head"><h3>${t('bk.files')}</h3><span class="xs faint">${I('lock')} ${t('bk.encrypted')}</span></div>
        <div class="table-wrap"><table class="table"><thead><tr><th>${t('bk.file')}</th><th>${t('acc.date')}</th><th>${t('bk.kind')}</th><th>${t('bk.size')}</th><th>${t('bk.copy')}</th><th class="end">${t('common.actions')}</th></tr></thead><tbody>
          ${D.backups.map((b) => `<tr><td class="mono sm bold">${b.name}</td><td>${PM.dateTime(b.at)}</td><td><span class="badge ${b.kind === 'auto' ? '' : 'accent'}">${t('bk.k.' + b.kind)}</span></td><td class="ltr">${b.size}</td>
            <td>${b.off ? `<span class="badge success">${I('check')} ${t('bk.offDone')}</span>` : `<span class="badge warning">${t('bk.onlyHere')}</span>`}</td>
            <td class="end"><div class="row end"><button class="btn ghost sm" data-act="close-toast" data-msg="${t('bk.copied')}">${I('usb')}</button><button class="btn ghost sm" data-act="close-toast" data-msg="${t('pos.waSent')}">${I('message')}</button><button class="btn secondary sm" data-act="restore-this" data-v="${b.name}">${I('refresh')} ${t('bk.restoreShort')}</button></div></td></tr>`).join('')}</tbody></table></div></div>
      <div class="grid grid-2">
        <div class="card card-body col gap-3"><h3>${I('swap')} ${t('bk.move')}</h3><p class="sm muted">${t('bk.moveSub')}</p>
          <div class="col gap-2">${[t('bk.m1'), t('bk.m2'), t('bk.m3'), t('bk.m4')].map((s, i) => `<div class="row"><span class="step done"><span class="n">${PM.n(i + 1)}</span></span><span class="sm">${s}</span></div>`).join('')}</div></div>
        <div class="card card-body col gap-3"><h3>${I('settings')} ${t('bk.settings')}</h3>
          <div class="setting-row"><div class="setting-text"><b>${t('bk.auto')}</b><span>${t('bk.autoSub')}</span></div>${U.sw(true)}</div>
          <div class="setting-row"><div class="setting-text"><b>${t('bk.remind')}</b><span>${t('bk.remindSub')}</span></div>${U.sw(true)}</div>
          <div class="setting-row"><div class="setting-text"><b>${t('bk.password')}</b><span>${t('bk.passwordSub')}</span></div><button class="btn secondary sm">${t('common.change')}</button></div></div></div>`,
  };
  const restoreFlow = (name) => PM.modal({ title: t('bk.restoreTitle'), icon: 'refresh', iconKind: 'warning', body: `
    <div class="card flat card-pad row">${I('archive')}<div class="grow"><div class="mono bold">${name}</div><div class="xs faint">${t('bk.fileInfo')}</div></div><span class="badge success">${I('check')} ${t('bk.checksumOk')}</span></div>
    <dl class="dl"><dt>${t('act.pharmacy')}</dt><dd>${PM.isAr() ? 'صيدلية النور' : 'Al-Noor Pharmacy'}</dd><dt>${t('bk.schema')}</dt><dd>${t('bk.schemaVal')}</dd><dt>${t('bk.contains')}</dt><dd>${t('bk.containsVal')}</dd></dl>
    ${U.field(t('bk.enterPass'), '<input class="input" type="password" value="••••••••••" autofocus>', t('bk.passHint'))}
    <div class="alert warning">${I('alert')}<span>${t('bk.restoreWarn')}</span></div>`,
    foot: `<button class="btn secondary" data-act="close">${t('common.cancel')}</button><button class="btn primary" data-act="do-restore">${I('refresh')} ${t('bk.restore')}</button>` });
  Object.assign(PM.act, {
    'backup-now': () => { PM.toast(t('bk.made')); D.backups.unshift({ name: 'pharmacy-2026-12-19-1045.phbk', at: D.day(0) + ' 10:45', size: '4.9 MB', kind: 'manual', off: false }); PM.render(); },
    'restore-file': () => restoreFlow('pharmacy-2026-12-18-2205.phbk'),
    'restore-this': (el) => restoreFlow(el.dataset.v),
    'do-restore': () => { PM.closeAll(); PM.modal({ title: t('bk.restored'), icon: 'checkCircle', iconKind: 'success', size: 'narrow', body: `<p class="muted">${t('bk.restoredBody')}</p>`, foot: `<button class="btn primary" data-act="go" data-to="dashboard">${t('common.done')}</button>` }); },
  });

  /* ======================= Users & roles ======================= */
  const PERMS = ['sell', 'returns', 'receive', 'prices', 'void', 'profit', 'close', 'backup', 'settings'];
  PM.screens.users = {
    title: 'nav.users',
    render: () => `${U.head(t('nav.users'), t('usr.sub'), PM.prefs.roles ? `<button class="btn primary" data-act="new-user">${I('plus')} ${t('usr.new')}</button>` : '')}
      <div class="card card-body"><div class="setting-row" style="padding:0"><div class="setting-text"><b>${t('setup.roles')}</b><span>${t(PM.prefs.roles ? 'usr.rolesOn' : 'usr.rolesOff')}</span></div>${U.sw(PM.prefs.roles, 'roles-toggle')}</div></div>
      ${PM.prefs.roles ? `<div class="grid grid-3">${D.users.map((u) => `<div class="card card-body col gap-3" style="${u.active ? '' : 'opacity:.6'}"><div class="row gap-3"><div class="avatar lg">${PM.isAr() ? u.initials : u.initialsEn}</div>
          <div class="grow"><h3>${PM.nm(u)}</h3><div class="row"><span class="badge ${u.role === 'owner' ? 'accent' : ''}">${t('role.' + u.role)}</span>${u.active ? '' : `<span class="badge danger">${t('usr.inactive')}</span>`}</div></div></div>
          <div class="xs faint">${u.last === 'now' ? t('usr.now') : t('usr.lastSeen', { d: PM.date(u.last) })}</div>
          <div class="row"><button class="btn secondary sm" data-act="toast" data-msg="${t('usr.pinReset')}">${I('key')} ${t('usr.resetPin')}</button>${u.role !== 'owner' ? `<button class="btn ghost sm" data-act="toast" data-msg="${t('common.saved')}">${u.active ? t('usr.deactivate') : t('usr.activate')}</button>` : ''}</div></div>`).join('')}</div>
      <div class="card"><div class="card-head"><h3>${t('usr.perms')}</h3><span class="xs faint">${t('usr.permsSub')}</span></div>
        <table class="table"><thead><tr><th>${t('usr.perm')}</th><th style="text-align:center">${t('role.owner')}</th><th style="text-align:center">${t('role.clerk')}</th></tr></thead><tbody>
        ${PERMS.map((p, i) => `<tr><td>${t('perm.' + p)}</td><td style="text-align:center;color:var(--success)">${I('check')}</td><td style="text-align:center">${i < 3 ? `<span style="color:var(--success)">${I('check')}</span>` : `<label class="check" style="justify-content:center"><input type="checkbox" ${i === 3 ? 'checked' : ''}></label>`}</td></tr>`).join('')}</tbody></table></div>`
      : U.empty('user', t('usr.single'), t('usr.singleSub'), `<button class="btn primary" data-act="roles-on">${t('usr.turnOn')}</button>`)}`,
  };
  Object.assign(PM.act, {
    'roles-toggle': (el) => { PM.prefs.roles = el.checked; PM.savePrefs(); PM.render(); },
    'roles-on': () => { PM.prefs.roles = true; PM.savePrefs(); PM.render(); },
    'new-user': () => PM.modal({ title: t('usr.new'), icon: 'user', size: 'narrow', body: `${U.field(t('common.name'), '<input class="input" autofocus>')}${U.field(t('usr.role'), U.seg('noop', [['clerk', t('role.clerk')], ['owner', t('role.owner')]], 'clerk', 'block'))}
      ${U.field(t('usr.pin'), '<input class="input mono" inputmode="numeric" maxlength="4" placeholder="••••" style="letter-spacing:.5em;text-align:center">', t('usr.pinHint'))}`,
      foot: `<button class="btn secondary" data-act="close">${t('common.cancel')}</button><button class="btn primary" data-act="close-toast" data-msg="${t('common.saved')}">${t('common.save')}</button>` }),
  });

  /* ======================= Audit log ======================= */
  const AUD_IC = { price: 'tag', void: 'x', return: 'return', backup: 'archive', rate: 'dollar', library: 'book', user: 'user', role: 'shield', restore: 'refresh' };
  PM.screens.audit = {
    title: 'nav.audit',
    render: () => { const f = ST.ui.audF || 'all'; const list = D.audit.filter((a) => f === 'all' || a.type === f);
      return `${U.head(t('nav.audit'), t('aud.sub'), `<button class="btn secondary" data-act="toast" data-msg="${t('common.exported')}">${I('download')} ${t('common.export')}</button>`)}
      <div class="row wrap">${['all', 'price', 'void', 'return', 'restore', 'user', 'role', 'library', 'rate', 'backup'].map((k) => `<button class="chip ${f === k ? 'on' : ''}" data-act="aud-f" data-v="${k}">${k === 'all' ? t('common.all') : t('aud.t.' + k)}</button>`).join('')}</div>
      <div class="card card-body"><div class="timeline">${list.map((a) => `<div class="tl-item"><div class="tl-icon" style="${['void', 'restore'].includes(a.type) ? 'color:var(--danger);background:var(--danger-soft)' : ''}">${I(AUD_IC[a.type])}</div>
        <div><div class="bold">${PM.nm(a)}</div><div class="sm muted">${PM.nm(PM.user(a.user))} · <span class="badge">${t('aud.t.' + a.type)}</span></div>
          ${a.from != null ? `<div class="sm mt-2"><span class="diff-old">${a.type === 'rate' ? PM.n(a.from, 2) : PM.money(a.from, { plain: true })}</span> → <span class="diff-new">${a.type === 'rate' ? PM.n(a.to, 2) : PM.money(a.to, { plain: true })}</span></div>` : ''}
          ${a.note ? `<div class="sm mt-2 muted">“${PM.nm(a.note)}”</div>` : ''}</div>
        <span class="xs faint nowrap">${PM.dateTime(a.t)}</span></div>`).join('')}</div></div>
      <div class="xs faint">${I('lock')} ${t('aud.locked')}</div>`; },
  };
  PM.act['aud-f'] = (el) => { ST.ui.audF = el.dataset.v; PM.render(); };

  /* ======================= Settings ======================= */
  const SECTIONS = ['general', 'appearance', 'printing', 'counter', 'license', 'support'];
  PM.screens.settings = {
    title: 'nav.settings',
    render: () => { const sec = ST.ui.setSec || 'general', p = PM.prefs;
      const row = (title, sub, ctrl) => `<div class="setting-row"><div class="setting-text"><b>${title}</b><span>${sub}</span></div>${ctrl}</div>`;
      const body = {
        general: () => `${row(t('setup.nameAr'), PM.isAr() ? 'صيدلية النور' : '—', `<button class="btn secondary sm">${t('common.edit')}</button>`)}${row(t('setup.logo'), t('setup.logoHint'), `<div class="brand-mark">${I('pill')}</div>`)}
          ${row(t('common.phone'), '0770 123 0000', `<button class="btn secondary sm">${t('common.edit')}</button>`)}${row(t('set.tz'), t('set.tzSub'), '<span class="badge">UTC+3</span>')}${row(t('set.currency'), t('set.currencySub'), '<span class="badge">IQD · USD</span>')}`,
        appearance: () => `${row(t('theme.language'), t('set.langSub'), U.seg('pref', [['ar', 'العربية'], ['en', 'English']], p.lang).replace(/data-act="pref"/g, 'data-act="pref" data-k="lang"'))}
          ${row(t('theme.digits'), t('set.digitsSub'), U.seg('pref', [['arabic', '٠١٢٣'], ['western', '0123']], p.digits).replace(/data-act="pref"/g, 'data-act="pref" data-k="digits"'))}
          ${row(t('theme.mode'), t('set.modeSub'), U.seg('pref', [['light', t('theme.light')], ['dark', t('theme.dark')], ['system', t('theme.system')]], p.mode).replace(/data-act="pref"/g, 'data-act="pref" data-k="mode"'))}
          ${row(t('set.large'), t('set.largeSub'), U.sw(p.textScale > 1, 'toggle-large'))}
          ${row(t('theme.accent'), t('set.accentSub'), `<button class="btn secondary sm" data-act="theme-panel">${I('palette')} ${t('set.customize')}</button>`)}`,
        printing: () => `${row(t('set.printer'), 'XP-P323B · Bluetooth', `<span class="badge success">${I('check')} ${t('setup.connectedShort')}</span>`)}${row(t('setup.width'), t('set.widthSub'), U.seg('pref-printer', [[58, '58 mm'], [80, '80 mm']], p.printer))}
          ${row(t('set.autoPrint'), t('set.autoPrintSub'), U.sw(true))}${row(t('set.copies'), t('set.copiesSub'), '<input class="input num" type="number" value="1" style="width:80px">')}
          ${row(t('setup.testPrint'), t('set.testSub'), `<button class="btn secondary sm" data-act="test-print">${I('printer')} ${t('setup.testPrint')}</button>`)}`,
        counter: () => `${row(t('set.defaultUnit'), t('set.defaultUnitSub'), `<select class="select" style="width:auto"><option>${t('unit.box')}</option><option>${t('unit.strip')}</option></select>`)}
          ${row(t('set.officialWarn'), t('set.officialWarnSub'), U.sw(true))}${row(t('set.blockExpired'), t('set.blockExpiredSub'), U.sw(true))}${row(t('set.sound'), t('set.soundSub'), U.sw(true))}
          ${row(t('set.lockAfter'), t('set.lockAfterSub'), `<select class="select" style="width:auto"><option>${t('set.min', { n: 5 })}</option><option>${t('set.min', { n: 15 })}</option><option>${t('set.never')}</option></select>`)}`,
        license: () => `<div class="card flat card-pad col gap-2"><div class="row between"><b>${t('act.edition')}</b><span class="badge accent">${t('act.offline')}</span></div>
            <dl class="dl"><dt>${t('act.pharmacy')}</dt><dd>${PM.isAr() ? 'صيدلية النور' : 'Al-Noor Pharmacy'}</dd><dt>${t('sheet.device')}</dt><dd class="mono ltr">7KQ2-M9XA-4TPC-HW3D</dd><dt>${t('act.support')}</dt><dd>${PM.date('2027-12-31')}</dd><dt>${t('set.devices')}</dt><dd>${PM.n(1)} / ${PM.n(1)}</dd></dl></div>
          <div class="alert info">${I('info')}<span>${t('set.licenseNote')}</span></div>${row(t('set.upgrade'), t('set.upgradeSub'), `<button class="btn secondary sm" data-act="go" data-to="activate">${I('key')} ${t('set.enterCode')}</button>`)}`,
        support: () => `${row(t('set.supportFile'), t('set.supportFileSub'), `<button class="btn secondary sm" data-act="support-file">${I('download')} ${t('set.export')}</button>`)}
          ${row(t('set.dbCheck'), t('set.dbCheckSub'), `<button class="btn secondary sm" data-act="db-check">${I('database')} ${t('set.runCheck')}</button>`)}${row(t('set.version'), 'Pharmacy Manager 0.1.0 · schema 1 · library 2026-12', `<button class="btn ghost sm" data-act="toast" data-msg="${t('set.upToDate')}">${t('set.checkUpdate')}</button>`)}
          ${row(t('set.help'), t('set.helpSub'), `<span class="ltr bold">0770 000 0000</span>`)}`,
      }[sec]();
      return `${U.head(t('nav.settings'), t('set.sub'))}<div class="settings-grid"><nav class="settings-nav">${SECTIONS.map((s) => `<button class="nav-item ${s === sec ? 'on' : ''}" data-act="set-sec" data-v="${s}">${I({ general: 'home', appearance: 'palette', printing: 'printer', counter: 'cart', license: 'key', support: 'help' }[s])}<span class="nav-label">${t('set.s.' + s)}</span></button>`).join('')}</nav>
        <div class="card card-body"><h3 class="mb-2">${t('set.s.' + sec)}</h3>${body}</div></div>`; },
  };
  Object.assign(PM.act, {
    'set-sec': (el) => { ST.ui.setSec = el.dataset.v; PM.render(); },
    'test-print': () => PM.modal({ title: t('setup.testPrint'), size: 'narrow', body: `<div class="printer-stage">${PM.receiptHTML({ no: 'TEST-0001', time: '10:45', user: PM.prefs.userId, total: 3000, pay: 'cash', status: 'completed', lines: [['m1', 'box', 1, 3000]] })}</div>`,
      foot: `<button class="btn primary" data-act="close-toast" data-msg="${t('print.sent')}">${I('printer')} ${t('common.print')}</button>` }),
    'support-file': () => PM.modal({ title: t('set.supportFile'), icon: 'fileText', size: 'narrow', body: `<p class="muted">${t('set.supportBody')}</p><div class="col gap-2">${[[1, t('sup.f.logs')], [1, t('sup.f.version')], [1, t('sup.f.device')], [0, t('sup.f.customers')], [0, t('sup.f.patients')]].map(([ok, s]) => `<div class="row"><span style="color:var(--${ok ? 'success' : 'danger'})">${I(ok ? 'check' : 'x')}</span>${s}</div>`).join('')}</div>`,
      foot: `<button class="btn secondary" data-act="close">${t('common.cancel')}</button><button class="btn primary" data-act="close-toast" data-msg="${t('set.supportSaved')}">${I('download')} ${t('set.export')}</button>` }),
    'db-check': () => PM.toast(t('set.dbOk')),
  });
})();
