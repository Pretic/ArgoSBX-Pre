(function () {
  'use strict';
  const CURL = 'bash <(curl -fLsS https://raw.githubusercontent.com/Pretic/ArgoSBX-Pre/main/argosbx.sh)';
  const WGET = 'bash <(wget -qO- https://raw.githubusercontent.com/Pretic/ArgoSBX-Pre/main/argosbx.sh)';
  const protoKeys = ['vlpt','xhpt','vwpt','vxpt','xupt','xcpt','vmpt','hypt','tupt','anpt','arpt','sspt','snpt','sopt','nvpt'];
  const names = {vlpt:'VLESS Reality',xhpt:'XHTTP Reality',vwpt:'VLESS WS',vxpt:'VLESS XHTTP',xupt:'XHTTP TLS UDP',xcpt:'XHTTP TLS',vmpt:'VMess WS',hypt:'Hysteria2',tupt:'TUIC',anpt:'AnyTLS',arpt:'Any-Reality',sspt:'SS 2022',snpt:'Snell',sopt:'Socks5',nvpt:'NaiveProxy'};
  const actionNames = {'':'安装',list:'查看节点',update:'更新脚本',res:'重启服务',sub:'设置订阅',upx:'更新 Xray',ups:'更新 Sing-box',upa:'更新 Cloudflared',stop:'停止服务',rep:'重新配置',del:'卸载'};
  const actionHints = {list:'查看已有节点及订阅链接。',update:'只更新管理脚本，保留节点配置。',res:'重启已配置的节点、隧道和订阅。',sub:'调整订阅入口，保留节点配置。',upx:'下载并更新 Xray 内核。',ups:'下载并更新 Sing-box 内核。',upa:'下载并更新 Cloudflared。',stop:'停止服务并保留配置，可用“重启服务”恢复。',rep:'重新生成所选协议。请选全要保留的协议，并填写固定隧道参数。',del:'生成卸载命令，执行后删除本脚本的服务与配置。'};
  const fieldIds = ['warp','ippz','listIppz','uuid','reym','cfip','alns','hyjpt','cdnym','name','oap','sub','subScheme','subid','subpt','suburl','argoSelect','tunnelType','agqc','agn','agk','dns64','warpfile'];
  const plainOptions = ['warp','ippz','uuid','reym','cfip','alns','hyjpt','cdnym','name','oap','dns64','warpfile'];
  const supported = new Set([...protoKeys,...plainOptions,'sub','subid','subpt','suburl','argo','agqc','agn','agk']);
  const $ = id => document.getElementById(id);
  const checks = Object.fromEntries(protoKeys.map(key => [key,document.querySelector('[data-proto="'+key+'"]')]));
  const ports = Object.fromEntries(protoKeys.map(key => [key,document.querySelector('[data-port="'+key+'"]')]));
  const output = $('output');
  let activeCommand = '';
  let lastManageCommand = 'list';
  let toastTimer;
  let confirmAction;
  let storage;
  try { storage = window.localStorage; } catch (_) { storage = null; }
  const store = window.ArgoStorage.createStore(storage);
  const selectedKeys = () => protoKeys.filter(key => checks[key].checked);
  const isConfiguration = () => activeCommand === '' || activeCommand === 'rep';
  const value = id => $(id).value.trim();
  const normalizePort = text => /^\d+$/.test(text) ? String(Number(text)) : text;

  function snapshot() {
    const fields = Object.fromEntries(fieldIds.map(id => [id,$(id).type === 'checkbox' ? ($(id).checked ? 'y' : '') : $(id).value]));
    fields.advancedOpen = $('advancedPanel').open ? '1' : '';
    fields.moreOpen = $('moreProtocols').open ? '1' : '';
    return {version:1,activeCommand,commandType:document.querySelector('input[name="commandType"]:checked').value,fields,protocols:Object.fromEntries(protoKeys.map(key => [key,{enabled:checks[key].checked,port:ports[key].value}])),extra:{},label:$('draftLabel').value};
  }

  function applySnapshot(saved) {
    const data = saved && saved.version === 1 ? saved : {};
    activeCommand = Object.hasOwn(actionNames,data.activeCommand) ? data.activeCommand : '';
    if (activeCommand) lastManageCommand = activeCommand;
    fieldIds.forEach(id => {
      const el = $(id);
      const fallback = id === 'subScheme' ? 'auto' : id === 'tunnelType' ? 'temporary' : '';
      const text = typeof data.fields?.[id] === 'string' ? data.fields[id] : fallback;
      if (el.type === 'checkbox') el.checked = text === 'y';
      else if (el.tagName === 'SELECT') el.value = [...el.options].some(option => option.value === text) ? text : fallback;
      else el.value = text;
    });
    protoKeys.forEach(key => {
      checks[key].checked = data.protocols?.[key]?.enabled === true;
      ports[key].value = typeof data.protocols?.[key]?.port === 'string' ? data.protocols[key].port : '';
    });
    $('draftLabel').value = typeof data.label === 'string' ? data.label : '';
    $('advancedPanel').open = data.fields?.advancedOpen === '1';
    $('moreProtocols').open = data.fields?.moreOpen === '1' || (!Object.hasOwn(data.fields || {},'moreOpen') && selectedKeys().some(key => !['vlpt','vwpt','vmpt','hypt'].includes(key)));
    document.querySelector('input[name="commandType"][value="'+(data.commandType === 'wget' ? 'wget' : 'curl')+'"]').checked = true;
    $('agk').type = 'password';
    $('showToken').textContent = '显示';
    $('showToken').setAttribute('aria-label','显示 Tunnel Token');
    updateDynamicInputs();
    render();
  }

  function saveDraft() {
    const ok = store.saveDraft(snapshot());
    $('draftStatus').textContent = ok ? '草稿已自动保存' : '当前浏览器无法保存草稿';
    $('draftStatus').classList.toggle('error',!ok);
    return ok;
  }

  function changed() { updateDynamicInputs(); render(); saveDraft(); }

  function updateDynamicInputs() {
    const configuring = isConfiguration();
    const keys = selectedKeys();
    $('managementPanel').hidden = activeCommand === '';
    $('protocolPanel').hidden = !configuring;
    $('networkPanel').hidden = !configuring;
    $('advancedPanel').hidden = !configuring;
    $('subscriptionPanel').hidden = !configuring && activeCommand !== 'sub';
    $('listOptions').hidden = activeCommand !== 'list';
    $('managementHint').textContent = actionHints[activeCommand] || '';
    $('installMode').classList.toggle('active',activeCommand === '');
    $('manageMode').classList.toggle('active',activeCommand !== '');
    $('installMode').setAttribute('aria-pressed',String(activeCommand === ''));
    $('manageMode').setAttribute('aria-pressed',String(activeCommand !== ''));
    document.querySelectorAll('[data-command]').forEach(button => {
      const selected = button.dataset.command === activeCommand;
      button.classList.toggle('active',selected);
      button.setAttribute('aria-pressed',String(selected));
    });
    protoKeys.forEach(key => checks[key].closest('.protocol-row').classList.toggle('selected',checks[key].checked));
    $('protocolCount').textContent = keys.length ? '已选 '+keys.length+' 个协议' : '尚未选择';
    const argo = value('argoSelect');
    const fixed = argo && value('tunnelType') === 'fixed';
    $('argoOptions').hidden = !argo;
    $('fixedOptions').hidden = !fixed;
    $('tunnelHint').hidden = !!fixed;
    $('tunnelHint').textContent = argo === 'vxpt' ? 'XHTTP 建议使用固定隧道。临时域名在重启后可能变化。' : '临时域名在重启后可能变化。';
    ['agqc','tunnelType'].forEach(id => $(id).disabled = !argo);
    ['agn','agk'].forEach(id => $(id).disabled = !fixed);
    const subEnabled = $('sub').checked || activeCommand === 'sub';
    $('sub').closest('label').hidden = activeCommand === 'sub';
    $('subOptions').hidden = !subEnabled;
    $('subOffHint').hidden = subEnabled;
    ['subid','subpt','subScheme'].forEach(id => $(id).disabled = !subEnabled);
    $('suburl').disabled = !subEnabled || value('subScheme') !== 'https';
    $('httpsOptions').hidden = $('suburl').disabled;
    $('reym').disabled = !keys.some(key => ['vlpt','xhpt','arpt'].includes(key));
    $('cfip').disabled = !keys.some(key => ['xcpt','vwpt','vxpt','vmpt'].includes(key));
    $('cdnym').disabled = !keys.some(key => ['vwpt','vxpt','vmpt'].includes(key));
    $('hyjpt').disabled = !checks.hypt.checked;
    $('firewallHint').hidden = value('oap') !== 'y';
    const preset = keys.length === 1 ? (keys[0] === 'vlpt' && !argo ? 'reality' : keys[0] === argo && argo === 'vwpt' ? 'vless-argo' : keys[0] === argo && argo === 'vmpt' ? 'vmess-argo' : '') : '';
    document.querySelectorAll('[data-preset]').forEach(button => { button.classList.toggle('active',button.dataset.preset === preset); button.setAttribute('aria-pressed',String(button.dataset.preset === preset)); });
  }

  function collectVars() {
    const m = {};
    if (isConfiguration()) {
      selectedKeys().forEach(key => m[key] = normalizePort(ports[key].value.trim()));
      plainOptions.forEach(id => { if (!$(id).disabled && value(id)) m[id] = value(id); });
      if (value('argoSelect')) {
        m.argo = value('argoSelect');
        m.agqc = value('agqc');
        if (value('tunnelType') === 'fixed') { m.agn = value('agn'); m.agk = value('agk'); }
      }
    } else if (activeCommand === 'list' && value('listIppz')) m.ippz = value('listIppz');
    if ((isConfiguration() && $('sub').checked) || activeCommand === 'sub') {
      if (isConfiguration()) m.sub = 'y';
      if (value('subpt')) m.subpt = normalizePort(value('subpt'));
      if (value('subid')) m.subid = value('subid');
      if (value('subScheme') === 'https') m.suburl = value('suburl');
      else if (value('subScheme') === 'http') m.suburl = '';
    }
    return m;
  }

  function validate(m) {
    const errors = [];
    document.querySelectorAll('[aria-invalid="true"]').forEach(el => el.removeAttribute('aria-invalid'));
    const fail = (el,text) => { if (el) el.setAttribute('aria-invalid','true'); errors.push(text); };
    const validPort = text => /^\d+$/.test(text) && Number(text) >= 1 && Number(text) <= 65535;
    if (isConfiguration()) {
      if (!selectedKeys().length) fail(null,'请先选择至少一个协议。');
      selectedKeys().forEach(key => { if (m[key] && !validPort(m[key])) fail(ports[key],names[key]+' 端口请填写 1–65535，或留空。'); });
      if (m.argo && value('tunnelType') === 'fixed') {
        if (!m.agn) fail($('agn'),'请填写固定隧道域名。');
        if (!m.agk) fail($('agk'),'请填写固定隧道 Token。');
        if (m.agn && /[\s/:?#]/.test(m.agn)) fail($('agn'),'隧道域名只填域名，不包含 https:// 或路径。');
      }
      if (checks.nvpt.checked && !m.alns) fail($('alns'),'NaiveProxy 需要在“更多设置”中启用域名 / IP 证书。');
      if (m.hyjpt && !m.hyjpt.split(/\s+/).every(part => {
        const ends = part.split(':');
        return ends.length <= 2 && ends.every(validPort) && (ends.length === 1 || Number(ends[0]) <= Number(ends[1]));
      })) fail($('hyjpt'),'跳跃端口请填写单端口或起始:结束，多个范围用空格分隔。');
    }
    if (m.subpt && !validPort(m.subpt)) fail($('subpt'),'订阅端口请填写 1–65535，或留空。');
    if (m.subid && (!/^[A-Za-z0-9._-]+$/.test(m.subid) || /^\.{1,2}$/.test(m.subid))) fail($('subid'),'订阅密码仅支持字母、数字、点、下划线和短横线。');
    if (Object.hasOwn(m,'suburl') && value('subScheme') === 'https') {
      try {
        const url = new URL(m.suburl);
        if (url.protocol !== 'https:' || !url.hostname || url.username || url.password || url.search || url.hash || !/^\/?$/.test(url.pathname) || /\s/.test(m.suburl)) throw new Error();
      } catch (_) { fail($('suburl'),'请填写 https://订阅域名，可带端口，不含路径。'); }
    }
    return errors;
  }

  // SHELL_HELPERS_START
  function shellQuote(value) {
    return "'" + String(value).replace(/'/g, "'\\''") + "'";
  }

  function toBashVars(m) {
    const keys = Object.keys(m);
    const order = [...protoKeys,'warp','uuid','reym','cfip','alns','hyjpt','cdnym','name','ippz','sub','subid','subpt','suburl','argo','agqc','agn','agk','oap','dns64','warpfile'];
    const ordered = [...order.filter(key => keys.includes(key)),...keys.filter(key => !order.includes(key))];
    return ordered.map(key => key+'='+shellQuote(m[key])).join(' ');
  }

  // Parse literal assignments only. Pasted shell code is never executed.
  function parseShellAssignments(text) {
    const params = Object.create(null);
    let i = 0;
    while (i < text.length) {
      while (i < text.length && (/\s/.test(text[i]) || (text[i] === '\\' && text[i+1] === '\n'))) {
        i += text[i] === '\\' ? 2 : 1;
      }
      const match = /^([a-zA-Z_][a-zA-Z0-9_]*)=/.exec(text.slice(i));
      if (!match) break;
      const key = match[1];
      i += match[0].length;
      let value = '';
      while (i < text.length && !/\s/.test(text[i])) {
        const c = text[i++];
        if (c === "'") {
          const end = text.indexOf("'",i);
          if (end < 0) throw new Error('单引号尚未闭合');
          value += text.slice(i,end); i = end+1;
        } else if (c === '"') {
          let closed = false;
          while (i < text.length) {
            const q = text[i++];
            if (q === '"') { closed = true; break; }
            if (q === '\\') {
              if (i === text.length) throw new Error('反斜杠后缺少字符');
              const next = text[i++];
              if (next === '\n') continue;
              value += /["\\$`]/.test(next) ? next : '\\'+next;
            } else {
              if (q === '$' || q === '`') throw new Error('请用单引号保留美元符号或反引号的字面值');
              value += q;
            }
          }
          if (!closed) throw new Error('双引号尚未闭合');
        } else if (c === '\\') {
          if (i === text.length) throw new Error('反斜杠后缺少字符');
          if (text[i] !== '\n') value += text[i];
          i++;
        } else {
          if (/[;$`&|<>()]/.test(c) || (c === '~' && value === '')) throw new Error('特殊字符请放在引号中');
          value += c;
        }
      }
      params[key] = value;
    }
    return {params,command:text.slice(i)};
  }
  // SHELL_HELPERS_END

  function render() {
    const m = collectVars();
    const errors = validate(m);
    const empty = isConfiguration() && selectedKeys().length === 0;
    const base = document.querySelector('input[name="commandType"]:checked').value === 'wget' ? WGET : CURL;
    const vars = toBashVars(m);
    output.value = errors.length ? '' : (vars ? vars+' ' : '')+base+(activeCommand ? ' '+activeCommand : '');
    output.placeholder = empty ? '先选择协议，命令会在这里生成。' : '补全配置后即可复制命令。';
    const validation = $('validation');
    validation.replaceChildren();
    validation.hidden = empty || !errors.length;
    if (errors.length && !empty) {
      const list = document.createElement('ul');
      errors.forEach(text => { const li = document.createElement('li'); li.textContent = text; list.append(li); });
      validation.append(list);
    }
    $('copy').disabled = !output.value;
    $('mobileCopy').disabled = !output.value;
    $('actionBadge').textContent = actionNames[activeCommand];
    const labels = isConfiguration() ? selectedKeys().map(key => names[key]) : [actionNames[activeCommand]];
    if (isConfiguration() && m.argo) labels.push(value('tunnelType') === 'fixed' ? '固定 Argo' : '临时 Argo');
    if (m.suburl) labels.push('HTTPS 订阅');
    if (m.warp) labels.push('WARP');
    const summary = $('selectionSummary');
    summary.replaceChildren();
    if (!labels.length) { const el = document.createElement('span'); el.className = 'empty-summary'; el.textContent = '选择常用组合，或自由搭配协议'; summary.append(el); }
    labels.forEach(label => { const el = document.createElement('span'); el.textContent = label; summary.append(el); });
    $('mobileSummary').textContent = errors.length && !empty ? '请补全配置' : labels.length ? labels.join(' · ') : '请选择协议';
  }

  function hasContent(data) {
    return !!data.activeCommand || !!data.label || Object.values(data.protocols).some(p => p.enabled || p.port) || fieldIds.some(id => !['subScheme','tunnelType'].includes(id) && data.fields[id]);
  }

  function historyTitle(data) {
    const protocols = protoKeys.filter(key => data.protocols[key]?.enabled).map(key => names[key]);
    return data.label.trim() || (data.activeCommand ? actionNames[data.activeCommand] : protocols.join(' + ')) || '未完成配置';
  }

  function addHistory(quiet = false, data = snapshot()) {
    if (!hasContent(data)) { if (!quiet) showToast('先选择协议或填写配置'); return false; }
    const result = store.addHistory(data,historyTitle(data));
    refreshHistoryCount();
    if (!quiet) showToast(result ? '已暂存，可在最近记录中恢复' : '浏览器无法保存记录，请先复制命令');
    return !!result;
  }

  function refreshHistoryCount() { $('historyCount').textContent = String(store.loadHistory().length); }

  function renderHistory() {
    const records = store.loadHistory();
    $('historyCount').textContent = String(records.length);
    $('clearHistory').disabled = !records.length;
    const container = $('historyList');
    container.replaceChildren();
    if (!records.length) { const p = document.createElement('p'); p.className = 'history-empty'; p.textContent = '还没有记录，复制命令或点击“暂存”即可保存。'; container.append(p); }
    records.forEach(record => {
      const item = document.createElement('article'); item.className = 'history-item';
      const info = document.createElement('div'); info.className = 'history-info';
      const title = document.createElement('h3'); title.textContent = record.title;
      const detail = document.createElement('p');
      const action = actionNames[record.snapshot.activeCommand] || '安装';
      const protocols = protoKeys.filter(key => record.snapshot.protocols?.[key]?.enabled).map(key => names[key]).join(' / ');
      detail.textContent = new Date(record.at).toLocaleString('zh-CN',{month:'2-digit',day:'2-digit',hour:'2-digit',minute:'2-digit'})+' · '+action+(protocols ? ' · '+protocols : '');
      info.append(title,detail);
      const buttons = document.createElement('div'); buttons.className = 'history-buttons';
      const restore = document.createElement('button'); restore.textContent = '恢复'; restore.setAttribute('aria-label','恢复 '+record.title);
      restore.addEventListener('click',() => {
        addHistory(true);
        applySnapshot(record.snapshot); saveDraft(); refreshHistoryCount();
        $('historyDialog').close(); showToast('已恢复 '+record.title);
      });
      const remove = document.createElement('button'); remove.textContent = '删除'; remove.className = 'text-button'; remove.setAttribute('aria-label','删除 '+record.title);
      remove.addEventListener('click',() => { if (!store.removeHistory(record.id)) showToast('记录未能删除，请重试'); renderHistory(); });
      buttons.append(restore,remove); item.append(info,buttons); container.append(item);
    });
  }

  function importCommand(text) {
    const parsed = parseShellAssignments(text.trim().replace(/\r\n/g,'\n'));
    const params = parsed.params;
    const unknown = Object.keys(params).filter(key => !supported.has(key));
    if (unknown.length) throw new Error('未识别的参数：'+unknown.join('、')+'。请移除后重试。');
    const tail = parsed.command.trim().replace(/\\\n\s*/g,' ');
    let command = '';
    if (tail) {
      const local = /^(?:agsbx|~\/bin\/agsbx|\/[^\s]+\/agsbx)(?:\s+([a-z]+))?$/.exec(tail);
      const remote = /^bash\s+<\((?:curl|wget)\s+[^\n;|&`<>]*https:\/\/(?:raw\.githubusercontent\.com\/(?:Pretic\/ArgoSBX-Pre|yonggekkk\/argosbx)\/(?:main|[a-f0-9]{40})\/argosbx\.sh|[^\s()]*github[^\s()]*\/argosbx\.sh)[^\n;|&`<>]*\)(?:\s+([a-z]+))?$/.exec(tail);
      if (!local && !remote) throw new Error('请粘贴 ArgoSBX 安装命令、agsbx 管理命令，或仅粘贴参数。');
      command = (local || remote)[1] || '';
      if (!Object.hasOwn(actionNames,command)) throw new Error('暂不支持这个管理命令：'+command);
    }
    if (!tail && !Object.keys(params).length) throw new Error('请先粘贴命令。');
    const fields = {subScheme:'auto',tunnelType:'temporary'};
    for (const key of [...plainOptions,'subid','subpt','suburl','agn','agk','agqc']) if (Object.hasOwn(params,key)) fields[key] = params[key];
    for (const key of ['alns','oap','agqc']) if (Object.hasOwn(fields,key)) fields[key] = fields[key] ? 'y' : '';
    fields.sub = params.sub || params.suburl ? 'y' : '';
    if (Object.hasOwn(params,'suburl')) fields.subScheme = params.suburl ? 'https' : 'http';
    if (params.argo && !['vmpt','vwpt','vxpt'].includes(params.argo)) throw new Error('Argo 协议应为 vmpt、vwpt 或 vxpt。');
    fields.argoSelect = params.argo || '';
    fields.tunnelType = params.agn || params.agk ? 'fixed' : 'temporary';
    if (Object.hasOwn(params,'warp')) {
      const aliases = {xs:'sx',x4s4:'s4x4',x6s4:'s4x6',x4s6:'s6x4',x6s6:'s6x6',x4s:'sx4',x6s:'sx6',xs4:'s4x',xs6:'s6x'};
      fields.warp = params.warp === '' ? 'sx' : (aliases[params.warp] || params.warp);
      if (![...$('warp').options].some(option => option.value === fields.warp)) throw new Error('未识别的 WARP 出站组合：'+params.warp);
    }
    if (params.ippz && !['4','6'].includes(params.ippz)) throw new Error('ippz 请使用 4 或 6。');
    fields.listIppz = fields.ippz || '';
    const protocols = Object.fromEntries(protoKeys.map(key => [key,{enabled:Object.hasOwn(params,key),port:params[key] || ''}]));
    if (params.argo) protocols[params.argo].enabled = true;
    fields.advancedOpen = ['name','uuid','reym','alns','cfip','cdnym','hyjpt','dns64','warpfile','oap'].some(key => Object.hasOwn(params,key)) ? '1' : '';
    return {version:1,activeCommand:command,commandType:/^bash\s+<\(wget\b/.test(tail) ? 'wget' : 'curl',fields,protocols,extra:{},label:''};
  }

  async function copyCommand() {
    if (!output.value) return;
    const text = output.value;
    const copiedSnapshot = snapshot();
    let copied = false;
    try { await navigator.clipboard.writeText(text); copied = true; } catch (_) {
      const focused = document.activeElement;
      const fallback = document.createElement('textarea');
      fallback.value = text; fallback.readOnly = true;
      fallback.style.cssText = 'position:fixed;left:0;top:0;width:1px;height:1px;opacity:0';
      document.body.append(fallback); fallback.focus({preventScroll:true}); fallback.select();
      try { copied = document.execCommand('copy'); } catch (_) { copied = false; }
      fallback.remove(); focused?.focus({preventScroll:true});
    }
    if (!copied) { showToast('自动复制失败，请选中命令手动复制'); return; }
    const saved = addHistory(true,copiedSnapshot);
    showToast(saved ? '已复制，并保存到最近记录' : '已复制；当前浏览器未能保存记录');
  }

  function showToast(message) {
    clearTimeout(toastTimer); $('toast').textContent = message; $('toast').hidden = false;
    toastTimer = setTimeout(() => { $('toast').hidden = true; },3000);
  }

  function confirm(title,description,action) {
    $('confirmTitle').textContent = title; $('confirmDescription').textContent = description; confirmAction = action; $('confirmDialog').showModal();
  }

  function setTheme(theme) {
    document.documentElement.dataset.theme = theme;
    $('themeToggle').setAttribute('aria-label',theme === 'dark' ? '切换浅色模式' : '切换深色模式');
    try { storage?.setItem('argosbx-pre:theme',theme); } catch (_) { /* The generator remains usable without storage. */ }
  }

  document.querySelectorAll('[data-proto]').forEach(el => el.addEventListener('change',() => {
    const key = el.dataset.proto;
    if (!el.checked && value('argoSelect') === key) $('argoSelect').value = '';
    if (el.checked && key === 'nvpt') { $('alns').value = 'y'; $('advancedPanel').open = true; }
    changed();
  }));
  document.querySelectorAll('[data-port]').forEach(el => el.addEventListener('input',() => {
    if (el.value.trim()) {
      checks[el.dataset.port].checked = true;
      if (el.dataset.port === 'nvpt') $('alns').value = 'y';
    }
    changed();
  }));
  fieldIds.forEach(id => {
    const el = $(id);
    const onChange = () => {
      if (id === 'argoSelect' && value(id)) {
        checks[value(id)].checked = true;
        if (value(id) === 'vxpt') $('moreProtocols').open = true;
      }
      if (id === 'ippz') $('listIppz').value = el.value;
      if (id === 'listIppz') $('ippz').value = el.value;
      changed();
    };
    el.addEventListener(el.tagName === 'SELECT' || el.type === 'checkbox' ? 'change' : 'input',onChange);
  });
  $('draftLabel').addEventListener('input',saveDraft);
  document.querySelectorAll('input[name="commandType"]').forEach(el => el.addEventListener('change',changed));
  document.querySelectorAll('[data-command]').forEach(button => button.addEventListener('click',() => { activeCommand = button.dataset.command; lastManageCommand = activeCommand; changed(); }));
  $('installMode').addEventListener('click',() => { activeCommand = ''; changed(); });
  $('manageMode').addEventListener('click',() => { activeCommand = lastManageCommand; changed(); });
  document.querySelectorAll('[data-preset]').forEach(button => button.addEventListener('click',() => {
    const key = {reality:'vlpt','vless-argo':'vwpt','vmess-argo':'vmpt'}[button.dataset.preset];
    protoKeys.forEach(k => checks[k].checked = k === key);
    $('argoSelect').value = key === 'vlpt' ? '' : key;
    activeCommand = ''; changed();
  }));
  $('generateUuidBtn').addEventListener('click',() => { $('uuid').value = crypto.randomUUID(); changed(); });
  $('showToken').addEventListener('click',() => { const show = $('agk').type === 'password'; $('agk').type = show ? 'text' : 'password'; $('showToken').textContent = show ? '隐藏' : '显示'; $('showToken').setAttribute('aria-label',(show ? '隐藏' : '显示')+' Tunnel Token'); });
  $('copy').addEventListener('click',copyCommand); $('mobileCopy').addEventListener('click',copyCommand);
  $('saveHistory').addEventListener('click',() => addHistory());
  $('openHistory').addEventListener('click',() => { renderHistory(); $('historyDialog').showModal(); });
  $('openImport').addEventListener('click',() => { $('importError').hidden = true; $('importDialog').showModal(); });
  $('confirmImport').addEventListener('click',() => {
    try {
      const next = importCommand($('importText').value);
      addHistory(true); applySnapshot(next); saveDraft(); refreshHistoryCount();
      $('importText').value = ''; $('importDialog').close(); showToast('已导入配置');
    } catch (error) { $('importError').textContent = error.message; $('importError').hidden = false; }
  });
  document.querySelectorAll('[data-close]').forEach(button => button.addEventListener('click',() => $(button.dataset.close).close()));
  $('reset').addEventListener('click',() => confirm('清空当前配置？','当前草稿会清空，最近记录会保留。',() => { applySnapshot(null); store.clearDraft(); saveDraft(); showToast('当前配置已清空'); }));
  $('clearHistory').addEventListener('click',() => confirm('清空最近记录？','已暂存的记录将删除，当前草稿会保留。',() => { const ok = store.clearHistory(); renderHistory(); showToast(ok ? '最近记录已清空' : '浏览器未能清空记录'); }));
  $('cancelConfirm').addEventListener('click',() => $('confirmDialog').close());
  $('acceptConfirm').addEventListener('click',() => { const action = confirmAction; confirmAction = null; $('confirmDialog').close(); action?.(); });
  $('themeToggle').addEventListener('click',() => setTheme(document.documentElement.dataset.theme === 'dark' ? 'light' : 'dark'));
  window.addEventListener('storage',event => { if (event.key === 'argosbx-pre:history:v1') { refreshHistoryCount(); if ($('historyDialog').open) renderHistory(); } });
  let theme = 'light';
  try { theme = storage?.getItem('argosbx-pre:theme') || storage?.getItem('theme') || 'light'; } catch (_) { /* Use the default theme. */ }
  setTheme(theme === 'dark' ? 'dark' : 'light');
  const draft = store.loadDraft();
  applySnapshot(draft?.snapshot);
  if (draft) $('draftStatus').textContent = '已恢复上次草稿';
  refreshHistoryCount();
})();
