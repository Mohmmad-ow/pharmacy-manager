/* Activation (F01), setup wizard (F02), PIN login (F12), demo mode (F18). */
(() => {
  const I = PM.icon, t = PM.t, U = PM.ui;
  const S = PM.state.ui;

  const topControls = () => `<div class="splash-top">
    <button class="btn ghost sm" data-act="toggle-lang">${I('globe')} ${PM.isAr() ? 'English' : 'العربية'}</button>
    <button class="btn ghost icon sm" data-act="toggle-mode">${I(document.documentElement.dataset.mode === 'dark' ? 'sun' : 'moon')}</button>
    <button class="btn ghost icon sm" data-act="theme-panel">${I('palette')}</button></div>`;
  const art = (title, sub) => `<div class="splash-art">
    <div class="row gap-3"><div class="brand-mark" style="background:rgba(255,255,255,.18)">${I('pill', 'lg')}</div><div class="bold lg">${t('app.name')}</div></div>
    <div class="col gap-4"><h1>${title}</h1><p>${sub}</p></div>
    <div class="splash-feats">
      <div class="splash-feat">${I('wifiOff')} ${t('splash.f1')}</div>
      <div class="splash-feat">${I('layers')} ${t('splash.f2')}</div>
      <div class="splash-feat">${I('dollar')} ${t('splash.f3')}</div>
      <div class="splash-feat">${I('archive')} ${t('splash.f4')}</div>
    </div></div>`;

  /* ---------- Activation ---------- */
  PM.screens.activate = {
    title: 'act.title', bare: true,
    render: () => {
      const err = S.actError;
      return `<div class="splash">${art(t('act.artTitle'), t('act.artSub'))}
      <div class="splash-main">${topControls()}
        <div class="splash-body">
          <div class="col gap-2"><span class="badge accent" style="align-self:flex-start">${I('lock')} ${t('act.locked')}</span>
            <h2 style="font-size:var(--fs-3xl)">${t('act.title')}</h2><p class="muted lg">${t('act.sub')}</p></div>
          <div class="col gap-3">
            <div class="row between"><span class="label">${t('act.step1')}</span><span class="xs faint">${t('act.deviceHint')}</span></div>
            <div class="code-box">
              <div class="qr">${PM.fakeQR('7KQ2M9XA4TPCHW3D')}</div>
              <div class="col gap-3 grow">
                <div class="device-code"><span>7KQ2</span><span>M9XA</span><span>4TPC</span><span>HW3D</span></div>
                <div class="row wrap" style="justify-content:center">
                  <button class="btn secondary sm" data-act="toast" data-msg="${t('act.copied')}">${I('copy')} ${t('common.copy')}</button>
                  <button class="btn secondary sm" data-act="toast" data-msg="${t('act.sentWa')}">${I('message')} ${t('common.whatsapp')}</button>
                </div></div></div></div>
          <div class="col gap-3">
            <span class="label">${t('act.step2')}</span>
            <div class="input-wrap">${I('key')}<input class="input lg mono ${err ? 'invalid' : ''}" id="act-code" placeholder="XXXX-XXXX-XXXX-XXXX-XXXX-XXXX" style="direction:ltr;text-transform:uppercase;letter-spacing:.06em" autocomplete="off">
              <span class="suffix"><button class="btn ghost icon sm" data-act="scan-code" title="${t('act.scan')}">${I('qr')}</button></span></div>
            ${err ? `<div class="alert danger">${I('alert')}<div><div class="bold">${t('act.errTitle')}</div>${t('act.errBody')}</div></div>` : `<div class="hint xs faint">${t('act.codeHint')}</div>`}
            <button class="btn primary lg block" data-act="activate">${I('unlock')} ${t('act.button')}</button>
          </div>
          <div class="row between wrap">
            <button class="btn ghost" data-act="start-demo">${I('play')} ${t('act.demo')}</button>
            <span class="sm muted">${I('phone')} ${t('act.help')} <span class="ltr bold">0770 000 0000</span></span>
          </div>
        </div>
        <div class="xs faint" style="text-align:center">${t('act.foot')}</div>
      </div></div>`;
    },
  };
  Object.assign(PM.act, {
    activate: () => {
      const v = (document.getElementById('act-code').value || '').replace(/[^A-Z0-9]/gi, '');
      if (v.length < 16 || /^0+$/.test(v)) { S.actError = true; PM.render(); return; }
      S.actError = false;
      PM.modal({ title: t('act.okTitle'), icon: 'checkCircle', iconKind: 'success', size: 'narrow',
        body: `<p class="muted">${t('act.okBody')}</p><dl class="dl"><dt>${t('act.pharmacy')}</dt><dd>${PM.isAr() ? 'صيدلية النور' : 'Al-Noor Pharmacy'}</dd>
          <dt>${t('act.edition')}</dt><dd>${t('act.offline')}</dd><dt>${t('act.support')}</dt><dd>${PM.date('2027-12-31')}</dd></dl>`,
        foot: `<button class="btn primary" data-act="after-activate">${t('act.continue')} ${I('arrowRight', 'flip')}</button>` });
    },
    'after-activate': () => { PM.prefs.activated = true; PM.prefs.demo = false; PM.savePrefs(); S.setupStep = -1; PM.closeAll(); PM.go('setup'); },
    'scan-code': () => PM.modal({ title: t('act.scan'), size: 'narrow', body: `<div class="scan-frame">${I('qr', 'xl')}</div><p class="sm muted" style="text-align:center">${t('act.scanHint')}</p>`,
      foot: `<button class="btn secondary" data-act="close">${t('common.cancel')}</button><button class="btn primary" data-act="fake-scan">${t('act.simulate')}</button>` }),
    'fake-scan': () => { PM.close(); const i = document.getElementById('act-code'); i.value = 'P4M8-2KQ7-HX9T-3VAD-C6YB-W1ZR'; PM.toast(t('act.scanned')); },
    'start-demo': () => {
      PM.confirm({ title: t('demo.title'), text: t('demo.body'), ok: t('demo.start'), icon: 'play',
        onOk: () => { PM.prefs.demo = true; PM.savePrefs(); PM.go('dashboard'); PM.render(); PM.toast(t('demo.started')); } });
    },
  });

  /* ---------- Setup wizard ---------- */
  const STEPS = ['setup.s.pharmacy', 'setup.s.owner', 'setup.s.backup', 'setup.s.printer', 'setup.s.prefs'];
  const stepper = (cur) => `<div class="steps">${STEPS.map((k, i) => `${i ? `<div class="step-line ${i <= cur ? 'done' : ''}"></div>` : ''}
    <div class="step ${i === cur ? 'on' : i < cur ? 'done' : ''}"><span class="n">${i < cur ? I('check') : PM.n(i + 1)}</span><span class="hide-sm">${t(k)}</span></div>`).join('')}</div>`;
  const pinDots = (n, len = 4, shake = false) => `<div class="pin-dots ${shake ? 'shake' : ''}">${Array.from({ length: len }, (_, i) => `<span class="${i < n ? 'on' : ''}"></span>`).join('')}</div>`;
  const keypad = (act) => `<div class="keypad">${[1, 2, 3, 4, 5, 6, 7, 8, 9].map((d) => `<button data-act="${act}" data-v="${d}">${PM.n(d)}</button>`).join('')}
    <button class="fn" data-act="${act}" data-v="clear">${t('pin.clear')}</button><button data-act="${act}" data-v="0">${PM.n(0)}</button><button class="fn" data-act="${act}" data-v="back">${I('arrowLeft', 'flip')}</button></div>`;

  const setupStep = (s) => {
    if (s === -1) return `<div class="col gap-4">
      <h2 style="font-size:var(--fs-3xl)">${t('setup.welcome')}</h2><p class="muted lg">${t('setup.welcomeSub')}</p>
      <button class="tile-btn" data-act="setup-next"><div class="tile-icon">${I('sparkle')}</div><div><div class="bold">${t('setup.new')}</div><div class="sm muted">${t('setup.newSub')}</div></div></button>
      <button class="tile-btn" data-act="restore-start"><div class="tile-icon">${I('upload')}</div><div><div class="bold">${t('setup.restore')}</div><div class="sm muted">${t('setup.restoreSub')}</div></div></button></div>`;
    if (s === 0) return `<div class="col gap-4"><h2>${t('setup.s.pharmacy')}</h2><p class="muted">${t('setup.pharmacySub')}</p>
      <div class="row gap-4"><div class="avatar lg sq" style="width:80px;height:80px;background:var(--accent);color:#fff">${I('pill', 'xl')}</div>
        <div class="col"><button class="btn secondary sm">${I('upload')} ${t('setup.logo')}</button><span class="xs faint">${t('setup.logoHint')}</span></div></div>
      <div class="grid grid-2">${U.field(t('setup.nameAr'), `<input class="input" value="صيدلية النور" dir="rtl">`)}${U.field(t('setup.nameEn'), `<input class="input" value="Al-Noor Pharmacy" dir="ltr">`)}
        ${U.field(t('common.phone'), `<input class="input" value="0770 123 0000" dir="ltr">`)}${U.field(t('setup.address'), `<input class="input" value="${PM.isAr() ? 'بغداد، الكرادة، شارع ٦٢' : 'Baghdad, Karrada, 62nd St.'}">`)}</div>
      ${U.field(t('setup.footer'), `<input class="input" value="${PM.isAr() ? 'شفاكم الله · الأدوية المباعة لا ترد بعد ٣ أيام' : 'Get well soon · No returns after 3 days'}">`, t('setup.footerHint'))}</div>`;
    if (s === 1) {
      const n = (S.pin || '').length;
      return `<div class="col gap-4" style="text-align:center"><h2>${t(S.pinConfirm ? 'setup.pinConfirm' : 'setup.pinTitle')}</h2><p class="muted">${t('setup.pinSub')}</p>
        ${pinDots(n, 4, S.pinShake)}${S.pinShake ? `<div class="sm" style="color:var(--danger)">${t('setup.pinMismatch')}</div>` : '<div class="sm">&nbsp;</div>'}${keypad('setup-pin')}
        <div class="card flat card-pad" style="text-align:start"><div class="setting-row" style="padding:0"><div class="setting-text"><b>${t('setup.roles')}</b><span>${t('setup.rolesSub')}</span></div>${U.sw(PM.prefs.roles, 'toggle-roles')}</div></div></div>`;
    }
    if (s === 2) return `<div class="col gap-4"><h2>${t('setup.s.backup')}</h2><p class="muted">${t('setup.backupSub')}</p>
      <div class="grid grid-2">${U.field(t('setup.bpass'), `<input class="input" type="password" value="nooR-2026-pharm">`)}${U.field(t('setup.bpass2'), `<input class="input" type="password" value="nooR-2026-pharm">`)}</div>
      <div class="row gap-2"><div class="progress grow"><span style="width:78%;background:var(--success)"></span></div><span class="xs" style="color:var(--success)">${t('setup.strong')}</span></div>
      <div class="alert info">${I('shield')}<div><b>${t('setup.masterTitle')}</b><br>${t('setup.masterBody')}</div></div>
      <div class="card flat"><div class="card-head"><h3>${I('fileText')} ${t('setup.sheet')}</h3><button class="btn secondary sm" data-act="recovery-sheet">${I('printer')} ${t('setup.printSheet')}</button></div>
        <div class="card-body sm muted">${t('setup.sheetSub')}</div></div>
      <label class="check"><input type="checkbox" checked> ${t('setup.sheetAck')}</label></div>`;
    if (s === 3) return `<div class="col gap-4"><h2>${t('setup.s.printer')}</h2><p class="muted">${t('setup.printerSub')}</p>
      <div class="card flat"><div class="list">
        ${[['bluetooth', 'XP-P323B', t('setup.paired'), true], ['bluetooth', 'MTP-II', t('setup.found'), false], ['usb', 'POS-80 USB', t('setup.found'), false]].map(([ic, n, s2, on]) =>
          `<div class="list-item clickable ${on ? 'on' : ''}" data-act="toast" data-msg="${t('setup.connected', { p: n })}"><div class="kpi-icon" style="width:36px;height:36px;border-radius:8px;display:grid;place-items:center;background:var(--surface-2)">${I(ic)}</div>
          <div class="grow"><div class="bold ltr">${n}</div><div class="xs faint">${s2}</div></div>${on ? `<span class="badge success">${I('check')} ${t('setup.connectedShort')}</span>` : `<button class="btn soft sm">${t('setup.connect')}</button>`}</div>`).join('')}
      </div><div class="card-foot row between"><span class="sm muted">${I('refresh')} ${t('setup.searching')}</span><button class="btn ghost sm" data-act="toast" data-msg="${t('setup.later')}">${t('setup.skipPrinter')}</button></div></div>
      ${U.field(t('setup.width'), U.seg('pref-printer', [[58, '58 mm'], [80, '80 mm']], PM.prefs.printer, 'block'))}
      <button class="btn secondary" data-act="test-print">${I('printer')} ${t('setup.testPrint')}</button></div>`;
    return `<div class="col gap-4"><h2>${t('setup.s.prefs')}</h2><p class="muted">${t('setup.prefsSub')}</p>
      ${U.field(t('theme.language'), U.seg('pref', [['ar', 'العربية'], ['en', 'English']].map(([v, l]) => [v, l]), PM.prefs.lang, 'block').replace(/data-act="pref"/g, 'data-act="pref" data-k="lang"'))}
      ${U.field(t('theme.digits'), U.seg('pref', [['arabic', '٠١٢٣'], ['western', '0123']], PM.prefs.digits, 'block').replace(/data-act="pref"/g, 'data-act="pref" data-k="digits"'))}
      ${U.field(t('theme.accent'), `<div class="swatches" style="display:flex;gap:8px;flex-wrap:wrap">${PM.ACCENTS.slice(0, 10).map((c) => `<button class="swatch ${PM.prefs.accent === c ? 'on' : ''}" style="width:36px;background:${c}" data-act="pref" data-k="accent" data-v="${c}"></button>`).join('')}</div>`)}
      <div class="card flat card-pad"><div class="setting-row" style="padding:0"><div class="setting-text"><b>${t('set.large')}</b><span>${t('set.largeSub')}</span></div>${U.sw(PM.prefs.textScale > 1, 'toggle-large')}</div></div></div>`;
  };

  PM.screens.setup = {
    title: 'setup.title', bare: true,
    render: () => {
      const s = S.setupStep ?? -1;
      return `<div class="splash">${art(t('setup.artTitle'), t('setup.artSub'))}
      <div class="splash-main">${topControls()}
        <div class="splash-body" style="max-width:640px">
          ${s >= 0 ? stepper(s) : ''}
          ${setupStep(s)}
          ${s >= 0 ? `<div class="row between"><button class="btn ghost" data-act="setup-back">${I('arrowLeft', 'flip')} ${t('common.back')}</button>
            <div class="row"><span class="sm faint">${t('setup.stepOf', { a: s + 1, b: STEPS.length })}</span>
            <button class="btn primary lg" data-act="setup-next" ${s === 1 && !S.pinDone ? 'disabled' : ''}>${s === STEPS.length - 1 ? t('setup.finish') : t('common.next')} ${I('arrowRight', 'flip')}</button></div></div>` : ''}
        </div></div></div>`;
    },
  };
  Object.assign(PM.act, {
    'setup-next': () => {
      const s = S.setupStep ?? -1;
      if (s === STEPS.length - 1) {
        PM.prefs.setupDone = true; PM.savePrefs();
        PM.modal({ title: t('setup.doneTitle'), icon: 'checkCircle', iconKind: 'success', size: 'narrow', body: `<p class="muted">${t('setup.doneBody')}</p>`,
          foot: `<button class="btn secondary" data-act="go" data-to="stock">${t('setup.addStock')}</button><button class="btn primary" data-act="go" data-to="pos">${t('setup.openCounter')}</button>` });
        return;
      }
      S.setupStep = s + 1; PM.render();
    },
    'setup-back': () => { S.setupStep = Math.max(-1, (S.setupStep ?? 0) - 1); PM.render(); },
    'setup-pin': (el) => {
      const v = el.dataset.v; S.pinShake = false;
      if (v === 'clear') S.pin = ''; else if (v === 'back') S.pin = (S.pin || '').slice(0, -1); else if ((S.pin || '').length < 4) S.pin = (S.pin || '') + v;
      if ((S.pin || '').length === 4) {
        if (!S.pinConfirm) { S.first = S.pin; S.pin = ''; S.pinConfirm = true; }
        else if (S.pin === S.first) { S.pinDone = true; PM.toast(t('setup.pinSet')); }
        else { S.pin = ''; S.pinShake = true; }
      }
      PM.render();
    },
    'toggle-roles': (el) => { PM.prefs.roles = el.checked; PM.savePrefs(); },
    'toggle-large': (el) => { PM.prefs.textScale = el.checked ? 1.2 : 1; PM.savePrefs(); PM.render(); },
    'pref-printer': (el) => { PM.prefs.printer = Number(el.dataset.v); PM.savePrefs(); PM.render(); },
    'restore-start': () => PM.act['restore-file'](),
    'recovery-sheet': () => PM.modal({ title: t('setup.sheet'), size: 'wide', body: `<div class="printer-stage"><div class="paper" style="width:520px;padding:28px">
        <div class="row between" style="border-bottom:2px solid #111;padding-bottom:10px"><b style="font-size:20px">${t('sheet.title')}</b><span>${PM.date(PM.data.day(0))}</span></div>
        <p style="margin:12px 0">${t('sheet.intro')}</p>
        <table style="width:100%;border-collapse:collapse;font-size:14px">${[[t('act.pharmacy'), PM.isAr() ? 'صيدلية النور' : 'Al-Noor Pharmacy'], [t('sheet.pharmacyId'), '01JF8X2K4M9QW3T7'], [t('sheet.device'), '7KQ2-M9XA-4TPC-HW3D'], [t('sheet.recovery'), 'H7QK-2M4P-9XWD-TC3V-8NBA']]
          .map(([a, b]) => `<tr><td style="padding:8px;border:1px solid #111;width:40%">${a}</td><td style="padding:8px;border:1px solid #111;font-family:monospace;direction:ltr">${b}</td></tr>`).join('')}</table>
        <p style="margin-top:12px;font-size:13px">${t('sheet.keep')}</p></div></div>`,
      foot: `<button class="btn secondary" data-act="close">${t('common.close')}</button><button class="btn primary" data-act="toast" data-msg="${t('print.sent')}">${I('printer')} ${t('common.print')}</button>` }),
  });

  /* ---------- Login (PIN) ---------- */
  PM.screens.login = {
    title: 'login.title', bare: true,
    render: () => {
      const users = PM.data.users.filter((u) => u.active);
      const sel = S.loginUser || PM.prefs.userId;
      const n = (S.lpin || '').length;
      return `<div class="splash">${art(PM.isAr() ? 'صيدلية النور' : 'Al-Noor Pharmacy', t('login.artSub'))}
      <div class="splash-main">${topControls()}
        <div class="splash-body" style="max-width:420px;text-align:center">
          <div class="col gap-2"><h2 style="font-size:var(--fs-2xl)">${t('login.who')}</h2><p class="muted">${t('login.sub')}</p></div>
          ${PM.prefs.roles ? `<div class="user-pick">${users.map((u) => `<button class="${u.id === sel ? 'on' : ''}" data-act="login-user" data-v="${u.id}">
            <div class="avatar lg">${PM.isAr() ? u.initials : u.initialsEn}</div><b>${PM.nm(u)}</b><span class="xs faint">${t('role.' + u.role)}</span></button>`).join('')}</div>` : ''}
          ${pinDots(n, 4, S.lshake)}
          <div class="sm" style="min-height:1.5em;color:var(--danger)">${S.lshake ? t('login.wrong') : `<span class="faint">${t('login.hint')}</span>`}</div>
          ${keypad('login-pin')}
          <button class="btn ghost sm" data-act="forgot-pin">${t('login.forgot')}</button>
        </div></div></div>`;
    },
  };
  Object.assign(PM.act, {
    'login-user': (el) => { S.loginUser = el.dataset.v; S.lpin = ''; S.lshake = false; PM.render(); },
    'login-pin': (el) => {
      const v = el.dataset.v; S.lshake = false;
      if (v === 'clear') S.lpin = ''; else if (v === 'back') S.lpin = (S.lpin || '').slice(0, -1); else S.lpin = ((S.lpin || '') + v).slice(0, 4);
      if (S.lpin.length === 4) {
        if (S.lpin === '1234') { PM.prefs.userId = S.loginUser || PM.prefs.userId; PM.savePrefs(); S.lpin = ''; PM.go('dashboard'); PM.toast(t('login.welcome', { u: PM.nm(PM.me()) })); return; }
        S.lpin = ''; S.lshake = true;
      }
      PM.render();
    },
    'forgot-pin': () => PM.modal({ title: t('login.forgot'), icon: 'key', size: 'narrow', body: `<p class="muted">${t('login.forgotBody')}</p>
      <div class="device-code"><span>H7QK</span><span>2M4P</span></div>`, foot: `<button class="btn primary" data-act="close">${t('common.ok')}</button>` }),
  });
})();
