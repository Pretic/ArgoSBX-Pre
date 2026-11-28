// DOM-only regression tests. jsdom is a test dependency, never a page dependency.
// Example: npm install --prefix /tmp/argosbx-ui-test jsdom@26.1.0
// NODE_PATH=/tmp/argosbx-ui-test/node_modules node tests/generator-ui.test.js
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { JSDOM, VirtualConsole } = require('jsdom');

const root = path.join(__dirname, '..');
const html = fs.readFileSync(path.join(root, 'index.html'), 'utf8');
const storageScript = fs.readFileSync(path.join(root, 'assets/generator-storage.js'), 'utf8');
const appScript = fs.readFileSync(path.join(root, 'assets/generator.js'), 'utf8');
const RAW = 'https://raw.githubusercontent.com/Pretic/ArgoSBX-Pre/main/argosbx.sh';
const CURL = 'bash <(curl -fLsS ' + RAW + ')';
const WGET = 'bash <(wget -qO- ' + RAW + ')';
const DRAFT = 'argosbx-pre:draft:v1';
const HISTORY = 'argosbx-pre:history:v1';
const quote = value => "'" + value.replace(/'/g, "'\\''") + "'";

function memoryStorage() {
  const data = new Map();
  return {
    data,
    getItem: key => data.has(key) ? data.get(key) : null,
    setItem: (key, value) => data.set(key, String(value)),
    removeItem: key => data.delete(key)
  };
}

function page(options = {}) {
  const storage = options.storage || memoryStorage();
  const errors = [];
  const console = new VirtualConsole();
  console.on('jsdomError', error => errors.push(error));
  const dom = new JSDOM(html, {
    url: 'https://pretic.github.io/ArgoSBX-Pre/', runScripts: 'outside-only', virtualConsole: console
  });
  const { window } = dom;
  const { document } = window;
  Object.defineProperty(window, 'localStorage', { configurable: true, get() {
    if (options.storageGetterThrows) throw new Error('Storage access blocked');
    return storage;
  } });
  let clock = options.at || 1800000000000;
  window.Date.now = () => clock;
  const timers = new Map();
  let nextTimer = 0;
  window.setTimeout = (callback, delay, ...args) => {
    const id = ++nextTimer;
    timers.set(id, () => callback(...args));
    return id;
  };
  window.clearTimeout = id => timers.delete(id);
  window.HTMLDialogElement.prototype.showModal = function () { this.open = true; };
  window.HTMLDialogElement.prototype.close = function () {
    this.open = false;
    this.dispatchEvent(new window.Event('close'));
  };
  const copied = [];
  const clipboard = { fail: !!options.copyFails, fallback: !!options.copyFallback, fallbacks: 0,
    defer: !!options.copyDeferred, pending: [], fallbackValues: [] };
  Object.defineProperty(window.navigator, 'clipboard', { configurable: true, value: {
    async writeText(text) {
      copied.push(text);
      if (clipboard.defer) await new Promise(resolve => clipboard.pending.push(resolve));
      if (clipboard.fail) throw new Error('Clipboard permission denied');
    }
  } });
  document.execCommand = command => {
    assert.equal(command, 'copy');
    clipboard.fallbacks++;
    clipboard.fallbackValues.push(document.activeElement.value);
    return clipboard.fallback;
  };
  window.eval(storageScript);
  window.eval(appScript);
  const by = selector => {
    const element = document.querySelector(selector);
    assert(element, 'Missing DOM element: ' + selector);
    return element;
  };
  const field = (id, text) => {
    const element = by('#' + id);
    element.value = text;
    element.dispatchEvent(new window.Event(element.tagName === 'SELECT' ? 'change' : 'input', { bubbles: true }));
    return element;
  };
  const check = (selector, checked = true) => {
    const element = by(selector);
    element.checked = checked;
    element.dispatchEvent(new window.Event('change', { bubbles: true }));
    return element;
  };
  const port = (key, text) => {
    const element = by('[data-port="' + key + '"]');
    element.value = text;
    element.dispatchEvent(new window.Event('input', { bubbles: true }));
  };
  const click = selector => by(selector).click();
  const output = () => by('#output').value;
  const importText = text => {
    click('#openImport');
    field('importText', text);
    click('#confirmImport');
  };
  const importOK = text => {
    importText(text);
    assert.equal(by('#importError').hidden, true, by('#importError').textContent);
    assert.equal(by('#importDialog').open, false);
  };
  const history = () => window.ArgoStorage.createStore(storage).loadHistory();
  const historyButton = (action, title) => {
    const button = [...document.querySelectorAll('#historyList button')].find(el => el.getAttribute('aria-label') === action + ' ' + title);
    assert(button, 'Missing history control: ' + action + ' ' + title);
    button.click();
  };
  return {
    window, document, storage, errors, copied, clipboard, by, field, check, port, click,
    output, importText, importOK, history, historyButton,
    advance: ms => { clock += ms; },
    tick: async () => { await new Promise(resolve => setImmediate(resolve)); },
    close: () => {
      dom.window.close();
      assert.deepEqual(errors, [], errors.map(error => error.stack).join('\n'));
    }
  };
}

async function run() {
  {
    const p = page();
    try {
      assert.equal(p.document.title, 'ArgoSBX-Pre · 命令生成器');
      assert(!/甬哥Github项目|甬哥Blogger博客|甬哥YouTube频道|甬哥最新动态/.test(p.document.querySelector('header').textContent));
      assert.equal(p.by('#output').readOnly, true);
      assert.equal(p.output(), '');
      assert.equal(p.by('#copy').disabled, true);
      assert.equal(p.by('#mobileCopy').disabled, true);
      p.click('#copy');
      assert.equal(p.copied.length, 0);
      p.port('vlpt', '00443');
      assert.equal(p.by('[data-proto="vlpt"]').checked, true);
      assert(p.output().startsWith("vlpt='443' "));
      assert.equal(p.by('#copy').disabled, false);
      for (const invalid of ['0', '65536', '-1', '1.5', '443x']) {
        p.port('vlpt', invalid);
        assert.equal(p.output(), '', invalid);
        assert.equal(p.by('#copy').disabled, true);
        assert.equal(p.by('[data-port="vlpt"]').getAttribute('aria-invalid'), 'true');
      }
      p.port('vlpt', '443');
      p.port('hypt', '443');
      assert(p.output().includes("vlpt='443'"));
      assert(p.output().includes("hypt='443'"), 'UDP and TCP may share a numeric port');
      assert.equal(p.by('#copy').disabled, false);
      p.port('vlpt', '');
      assert(p.output().includes("vlpt=''"), 'An enabled protocol can request a random port');
      console.log('PASS initial page, no empty command, numeric ports, leading zeros and TCP/UDP port reuse');
    } finally { p.close(); }
  }

  {
    const p = page();
    try {
      p.click('[data-preset="vless-argo"]');
      p.field('name', '香港测试');
      p.field('tunnelType', 'fixed');
      p.field('agn', 'node.example.com');
      p.field('agk', "literal token ' $value");
      p.check('#sub');
      p.field('subScheme', 'https');
      p.field('suburl', 'https://sub.example.com');
      const installation = p.output();
      assert(installation.includes("argo='vwpt'"));
      p.click('#manageMode');
      for (const command of ['update', 'res', 'sub', 'rep', 'list', 'upx', 'ups', 'upa', 'stop', 'del']) {
        p.click('[data-command="' + command + '"]');
        assert(p.output().endsWith(' ' + command), command);
        p.click('input[name="commandType"][value="wget"]');
        assert(p.output().includes(WGET + ' ' + command));
        const beforeTheme = p.output();
        p.click('#themeToggle');
        assert.equal(p.output(), beforeTheme, 'A theme change must not change the command');
        p.click('input[name="commandType"][value="curl"]');
        assert(p.output().includes(CURL + ' ' + command));
        assert.equal(p.by('#name').value, '香港测试');
        assert.equal(p.by('#agn').value, 'node.example.com');
        assert.equal(p.by('#agk').value, "literal token ' $value");
        assert.equal(p.by('[data-proto="vwpt"]').checked, true);
        if (command === 'sub') {
          assert(p.output().includes("suburl='https://sub.example.com'"));
          assert(!p.output().includes('agk='), 'Subscription management must not export unrelated secrets');
          assert(!p.output().includes('vwpt='));
        }
      }
      p.click('#installMode');
      assert.equal(p.output(), installation);
      p.click('#manageMode');
      assert(p.output().endsWith(' del'), 'Returning to management retains the selected operation');
      console.log('PASS management actions survive transport/theme changes and preserve all configuration fields');
    } finally { p.close(); }
  }

  {
    const p = page();
    try {
      p.field('argoSelect', 'vmpt');
      p.field('tunnelType', 'fixed');
      assert.equal(p.by('#copy').disabled, true, 'An incomplete fixed tunnel is visible but not copyable');
      p.field('agn', 'node.example.com');
      p.field('agk', 'kept-secret');
      p.field('agqc', 'y');
      const fixed = p.output();
      p.field('argoSelect', '');
      assert(!p.output().includes('agk='));
      assert.equal(p.by('#agk').value, 'kept-secret');
      p.field('argoSelect', 'vmpt');
      assert.equal(p.output(), fixed);
      p.field('tunnelType', 'temporary');
      assert(!p.output().includes('agn='));
      assert.equal(p.by('#agn').value, 'node.example.com');
      p.field('tunnelType', 'fixed');
      assert.equal(p.output(), fixed);
      p.check('#sub');
      p.field('subScheme', 'https');
      p.field('suburl', 'https://sub.example.com:8443/');
      p.field('subpt', '018080');
      p.field('subid', 'keep-token');
      assert(p.output().includes("subpt='18080'"));
      const subscribed = p.output();
      p.check('#sub', false);
      assert(!p.output().includes('suburl='));
      assert.equal(p.by('#suburl').value, 'https://sub.example.com:8443/');
      assert.equal(p.by('#subid').value, 'keep-token');
      p.check('#sub');
      assert.equal(p.output(), subscribed);
      p.field('subScheme', 'http');
      assert(p.output().includes("suburl=''"));
      p.field('subScheme', 'https');
      assert.equal(p.output(), subscribed);
      p.field('suburl', 'https://sub.example.com/path?query=1');
      assert.equal(p.by('#copy').disabled, true);
      console.log('PASS fixed-tunnel and subscription toggles retain values, exclude disabled fields and validate HTTPS');
    } finally { p.close(); }
  }

  {
    const storage = memoryStorage();
    const p = page({ storage });
    let expected;
    try {
      p.click('[data-preset="vmess-argo"]');
      p.field('tunnelType', 'fixed');
      p.field('agn', 'restore.example.com');
      p.field('agk', 'restore-token');
      p.port('vmpt', '18081');
      p.field('name', '自动恢复测试');
      p.field('dns64', '1');
      p.field('warpfile', '/root/a path/warp.conf');
      p.field('draftLabel', '自动保存的配置');
      p.by('#advancedPanel').open = true;
      p.click('#manageMode');
      p.click('[data-command="rep"]');
      p.click('input[name="commandType"][value="wget"]');
      expected = p.output();
      assert.equal(p.by('#draftStatus').textContent, '草稿已自动保存');
      assert(storage.getItem(DRAFT));
    } finally { p.close(); }
    const restored = page({ storage, at: 1800000000000 + 30 * 24 * 60 * 60 * 1000 });
    try {
      assert.equal(restored.output(), expected);
      assert.equal(restored.by('#agk').value, 'restore-token');
      assert.equal(restored.by('#agk').type, 'password');
      assert.equal(restored.by('#draftLabel').value, '自动保存的配置');
      assert.equal(restored.by('#advancedPanel').open, true);
      assert.equal(restored.by('#draftStatus').textContent, '已恢复上次草稿');
      assert.equal(restored.by('#actionBadge').textContent, '重新配置');
      console.log('PASS fresh DOM restores the full persistent draft, including operation, tool, hidden fields and token privacy');
    } finally { restored.close(); }
  }

  {
    const p = page();
    try {
      p.click('[data-preset="reality"]');
      p.port('vlpt', '30001');
      p.field('draftLabel', '方案 A');
      p.click('#saveHistory');
      p.advance(1);
      p.port('vlpt', '30002');
      p.field('draftLabel', '方案 B');
      p.click('#saveHistory');
      assert.equal(p.by('#historyCount').textContent, '2');
      p.click('#openHistory');
      assert.equal(p.by('#historyDialog').open, true);
      assert.equal(p.document.querySelectorAll('.history-item').length, 2);
      p.historyButton('恢复', '方案 A');
      assert.equal(p.by('#historyDialog').open, false);
      assert.equal(p.by('#draftLabel').value, '方案 A');
      assert(p.output().includes("vlpt='30001'"));
      assert.equal(p.history().length, 2, 'Restoring also preserves the current configuration without creating duplicates');
      p.click('#openHistory');
      p.historyButton('删除', '方案 B');
      assert.equal(p.history().length, 1);
      assert.equal(p.by('#historyCount').textContent, '1');
      p.click('#clearHistory');
      assert.equal(p.by('#confirmDialog').open, true);
      p.click('#cancelConfirm');
      assert.equal(p.history().length, 1);
      p.click('#clearHistory');
      p.click('#acceptConfirm');
      assert.equal(p.by('#historyCount').textContent, '0');
      assert.equal(p.by('#draftLabel').value, '方案 A');
      assert.equal(p.history().length, 0);
      p.click('[data-close="historyDialog"]');
      p.click('#saveHistory');
      p.click('#reset');
      p.click('#cancelConfirm');
      assert(p.output());
      p.click('#reset');
      p.click('#acceptConfirm');
      assert.equal(p.output(), '');
      assert.equal(p.history().length, 1, 'Clearing a draft must keep saved history');
      p.advance(7 * 24 * 60 * 60 * 1000);
      p.click('#openHistory');
      assert.equal(p.by('#historyCount').textContent, '0');
      assert.equal(p.document.querySelectorAll('.history-item').length, 0);
      console.log('PASS temporary history save/restore/delete, scoped confirmations and seven-day expiry in the UI');
    } finally { p.close(); }
  }

  {
    const p = page();
    try {
      p.importOK("vlpt='' warp='' " + WGET + ' rep');
      assert.equal(p.by('#actionBadge').textContent, '重新配置');
      assert.equal(p.by('#warp').value, 'sx');
      assert(p.output().includes("warp='sx'"));
      assert(p.output().endsWith(WGET + ' rep'));
      const aliases = { xs: 'sx', x4s4: 's4x4', x6s4: 's4x6', x4s6: 's6x4', x6s6: 's6x6', x4s: 'sx4', x6s: 'sx6', xs4: 's4x', xs6: 's6x' };
      for (const [alias, canonical] of Object.entries(aliases)) {
        p.importOK("vmpt='' warp='" + alias + "' " + CURL);
        assert.equal(p.by('#warp').value, canonical, alias);
        assert(p.output().includes("warp='" + canonical + "'"));
      }
      p.importOK("ippz='6' agsbx list");
      assert.equal(p.by('#listIppz').value, '6');
      assert.equal(p.output(), "ippz='6' " + CURL + ' list');
      p.importOK("suburl='' subpt='018080' agsbx sub");
      assert.equal(p.by('#subScheme').value, 'http');
      assert.equal(p.output(), "subpt='18080' suburl='' " + CURL + ' sub');
      p.importOK("vmpt='' sub='y' suburl='' " + CURL);
      assert.equal(p.by('#sub').checked, true);
      assert(p.output().includes("suburl=''"));
      p.importOK("vmpt='' warp='s' dns64='1' warpfile='/root/a path/warp.conf' " + CURL);
      assert.equal(p.by('#dns64').value, '1');
      assert.equal(p.by('#warpfile').value, '/root/a path/warp.conf');
      assert(p.output().includes("dns64='1'"));
      assert(p.output().includes("warpfile='/root/a path/warp.conf'"));
      assert.equal(p.by('#advancedPanel').open, true);
      p.importOK("vmpt='' argo='vmpt' agqc='1' sub='1' alns='1' " + CURL.replace('Pretic/ArgoSBX-Pre', 'yonggekkk/argosbx'));
      assert.equal(p.by('#agqc').value, 'y');
      assert.equal(p.by('#sub').checked, true);
      assert.equal(p.by('#alns').value, 'y');
      assert(p.output().includes(RAW));
      assert(!p.output().includes('yonggekkk/argosbx'));
      console.log('PASS literal command import, management suffixes, WARP aliases, explicit HTTP and DNS/WARP file preservation');
    } finally { p.close(); }
  }

  {
    const p = page();
    try {
      const payload = '<img src=x onerror="window.__uiPayloadRan=true">';
      p.importOK("vmpt='' name=" + quote(payload) + ' ' + CURL);
      assert.equal(p.by('#name').value, payload);
      assert(p.output().includes(payload));
      assert.equal(p.window.__uiPayloadRan, undefined);
      p.field('draftLabel', payload);
      p.click('#saveHistory');
      p.click('#openHistory');
      assert([...p.document.querySelectorAll('#historyList h3')].some(el => el.textContent === payload));
      assert.equal(p.document.querySelectorAll('#historyList img').length, 0);
      assert.equal(p.window.__uiPayloadRan, undefined);
      p.click('[data-close="historyDialog"]');
      const before = p.output();
      for (const bad of [
        'name="$(touch /tmp/never-run)" ' + CURL,
        '__proto__=' + quote(payload) + ' ' + CURL,
        'vmpt="" ' + CURL + '; echo unsafe', payload
      ]) {
        p.importText(bad);
        assert.equal(p.by('#importDialog').open, true);
        assert.equal(p.by('#importError').hidden, false);
        assert.equal(p.output(), before, 'A rejected import must leave the current configuration intact');
        assert.equal(p.document.querySelectorAll('#importError img').length, 0);
        assert.equal(p.window.__uiPayloadRan, undefined);
        p.click('[data-close="importDialog"]');
      }
      console.log('PASS imported HTML remains literal, saved titles are text, and rejected commands cannot alter the form');
    } finally { p.close(); }
  }

  {
    const p = page({ copyFails: true });
    try {
      p.click('[data-preset="reality"]');
      const generated = p.output();
      p.click('#copy');
      await p.tick();
      assert.deepEqual(p.copied, [generated]);
      assert.equal(p.clipboard.fallbacks, 1);
      assert.equal(p.by('#toast').textContent, '自动复制失败，请选中命令手动复制');
      assert.equal(p.history().length, 0, 'A failed copy must not claim or save a successful copy');
      p.clipboard.fallback = true;
      p.click('#copy');
      await p.tick();
      assert.match(p.by('#toast').textContent, /^已复制/);
      assert.equal(p.history().length, 1);
      p.clipboard.fail = false;
      p.click('#mobileCopy');
      await p.tick();
      assert.equal(p.copied.at(-1), generated);
      assert.equal(p.history().length, 1, 'Repeated copying keeps a single matching history entry');
      console.log('PASS clipboard success/fallback/failure reporting and matching desktop/mobile copy behavior');
    } finally { p.close(); }
  }

  {
    for (const fallback of [false, true]) {
      const p = page({ copyDeferred: true, copyFails: fallback, copyFallback: fallback });
      try {
        p.click('[data-preset="reality"]');
        p.port('vlpt', '30001');
        p.field('draftLabel', '复制时的配置');
        const clickedCommand = p.output();
        p.click('#copy');
        assert.equal(p.clipboard.pending.length, 1);
        p.port('vlpt', '30002');
        p.field('draftLabel', '等待期间的新配置');
        const currentCommand = p.output();
        p.clipboard.pending.shift()();
        await p.tick();
        assert.equal(p.copied[0], clickedCommand);
        if (fallback) assert.equal(p.clipboard.fallbackValues[0], clickedCommand,
          'Clipboard fallback must copy the command captured at click time');
        assert.equal(p.history().length, 1);
        assert.equal(p.history()[0].snapshot.label, '复制时的配置');
        assert.equal(p.history()[0].snapshot.protocols.vlpt.port, '30001');
        assert.equal(p.output(), currentCommand, 'Finishing a copy must not replace newer edits');
        assert.equal(p.by('#draftLabel').value, '等待期间的新配置');
      } finally { p.close(); }
    }
    console.log('PASS pending clipboard writes and fallback preserve the clicked command/history without replacing newer edits');
  }

  {
    const blocked = {
      getItem() { throw new Error('blocked'); }, setItem() { throw new Error('quota'); },
      removeItem() { throw new Error('blocked'); }
    };
    const corrupt = memoryStorage();
    corrupt.setItem(DRAFT, '{not JSON');
    corrupt.setItem(HISTORY, '{not JSON');
    for (const options of [{ storage: blocked }, { storageGetterThrows: true }, { storage: corrupt }]) {
      const p = page(options);
      try {
        p.click('[data-preset="reality"]');
        assert(p.output().includes("vlpt=''"));
        assert.equal(p.by('#copy').disabled, false);
        p.click('#copy');
        await p.tick();
        assert.match(p.by('#toast').textContent, /^已复制/);
        p.click('#openHistory');
        assert.equal(p.by('#historyDialog').open, true);
      } finally { p.close(); }
    }
    console.log('PASS disabled/corrupt storage does not interrupt configuration or copying');
  }
}

run().catch(error => { console.error(error); process.exitCode = 1; });
