const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const { createStore, HISTORY_TTL, HISTORY_LIMIT } = require('../assets/generator-storage.js');

const DRAFT = 'argosbx-pre:draft:v1';
const HISTORY = 'argosbx-pre:history:v1';
const snapshot = (label = '测试节点') => ({
  version: 1, activeCommand: '', commandType: 'curl',
  fields: { uuid: '', agn: 'node.example.com', agk: "literal $token ' & 中文", suburl: '' },
  protocols: { vmpt: { enabled: true, port: '' }, vlpt: { enabled: false, port: '443' } },
  extra: { dns64: '1', warpfile: '/root/warp.conf' }, label
});

function memoryStorage() {
  const data = new Map();
  return {
    data,
    getItem: key => data.has(key) ? data.get(key) : null,
    setItem: (key, value) => data.set(key, value),
    removeItem: key => data.delete(key)
  };
}

function fixture() {
  const storage = memoryStorage();
  let at = 1000000000000;
  let id = 0;
  return { storage, setTime: value => { at = value; }, time: () => at,
    store: createStore(storage, { now: () => at, makeId: () => 'item-' + (++id) }) };
}

{
  const f = fixture();
  assert.equal(f.store.loadDraft(), null);
  const original = snapshot();
  assert.equal(f.store.saveDraft(original), true);
  original.fields.agk = 'changed after save';
  const saved = f.store.loadDraft();
  assert.deepEqual(saved, { at: f.time(), snapshot: snapshot() });
  saved.snapshot.fields.agk = 'changed after read';
  assert.equal(f.store.loadDraft().snapshot.fields.agk, snapshot().fields.agk);
  f.setTime(f.time() + 50 * HISTORY_TTL);
  assert.deepEqual(f.store.loadDraft().snapshot, snapshot(), 'Drafts do not expire');
  assert.equal(f.store.clearDraft(), true);
  assert.equal(f.store.loadDraft(), null);
  console.log('PASS draft round trip, detached copies and no draft expiry');
}

{
  const f = fixture();
  const first = f.store.addHistory(snapshot('first'), 'First');
  f.setTime(f.time() + 1);
  const second = f.store.addHistory(snapshot('second'), 'Second');
  f.setTime(f.time() + 1);
  const duplicate = f.store.addHistory(snapshot('first'), 'First again');
  assert.equal(duplicate.id, first.id);
  assert.equal(duplicate.at, f.time());
  assert.deepEqual(f.store.loadHistory().map(e => e.id), [first.id, second.id]);
  assert.equal(f.store.loadHistory()[0].title, 'First again');
  const reordered = snapshot('first');
  reordered.fields = Object.fromEntries(Object.entries(reordered.fields).reverse());
  assert.equal(f.store.addHistory(reordered, 'Same fields').id, first.id);
  assert.equal(f.store.loadHistory().length, 2);
  for (let i = 0; i < HISTORY_LIMIT + 5; i++) {
    f.setTime(f.time() + 1);
    f.store.addHistory(snapshot('entry-' + i), 'Entry ' + i);
  }
  assert.equal(f.store.loadHistory().length, HISTORY_LIMIT);
  assert.equal(f.store.loadHistory()[0].snapshot.label, 'entry-24');
  assert.equal(f.store.loadHistory().at(-1).snapshot.label, 'entry-5');
  console.log('PASS deduplication, timestamp refresh, newest-first ordering and 20-entry limit');
}

{
  const f = fixture();
  f.store.addHistory(snapshot('old'), 'Old');
  f.setTime(f.time() + 1);
  const newer = f.store.addHistory(snapshot('new'), 'New');
  f.setTime(f.time() + HISTORY_TTL - 1);
  assert.deepEqual(f.store.loadHistory().map(e => e.id), [newer.id], 'Expiry applies at exactly seven days');
  assert.equal(JSON.parse(f.storage.getItem(HISTORY)).entries.length, 1, 'Expired records are removed from storage');
  f.setTime(f.time() + 1);
  assert.deepEqual(f.store.loadHistory(), []);
  console.log('PASS seven-day history expiry and cleanup using an injected clock');
}

{
  const f = fixture();
  const valid = f.store.addHistory(snapshot(), 'Valid');
  f.storage.setItem(HISTORY, JSON.stringify({ version: 1, entries: [
    null, { ...valid, id: '' }, { ...valid, at: 'yesterday' },
    { ...valid, id: 'future', at: f.time() + 1 },
    { ...valid, id: 'invalid-snapshot', snapshot: { version: 1 } },
    { ...valid, id: 'invalid-title', title: 7 }, valid,
    { ...valid, id: 'same-content', at: f.time() - 1 }
  ] }));
  assert.deepEqual(f.store.loadHistory(), [valid]);
  for (const key of [DRAFT, HISTORY]) {
    for (const data of ['{bad', 'null', '[]', JSON.stringify({ version: 2, snapshot: snapshot(), at: f.time(), entries: [valid] })]) {
      f.storage.setItem(key, data);
      assert.deepEqual(key === DRAFT ? f.store.loadDraft() : f.store.loadHistory(), key === DRAFT ? null : []);
    }
  }
  console.log('PASS malformed records, wrong versions, invalid timestamps and unsupported snapshot shapes');
}

{
  const storage = memoryStorage();
  const store = createStore(storage, { now: () => 42, makeId: () => '__proto__' });
  const value = snapshot();
  value.fields = JSON.parse('{"__proto__":"literal","constructor":"also literal","agk":"secret"}');
  value.extra = Object.create(null);
  value.extra.warpfile = '/path with spaces/warp.conf';
  assert.equal(store.saveDraft(value), true);
  assert.equal(Object.hasOwn(store.loadDraft().snapshot.fields, '__proto__'), true);
  assert.equal(store.loadDraft().snapshot.fields.__proto__, 'literal');
  assert.equal({}.polluted, undefined);
  const a = store.addHistory(snapshot('a'), 'A');
  const b = store.addHistory(snapshot('b'), 'B');
  assert.notEqual(a.id, b.id, 'An injected colliding ID cannot overwrite another entry');
  storage.setItem('unrelated-key', 'keep');
  assert.equal(store.removeHistory(a.id), true);
  assert.equal(store.removeHistory(a.id), false);
  assert.equal(store.loadHistory().length, 1);
  assert.equal(store.clearHistory(), true);
  assert.equal(store.clearDraft(), true);
  assert.equal(storage.getItem('unrelated-key'), 'keep');
  console.log('PASS prototype-safe data, colliding IDs and scoped deletion');
}

{
  const f = fixture();
  f.store.saveDraft(snapshot('keep'));
  const cyclic = snapshot();
  cyclic.circular = cyclic;
  for (const value of [undefined, null, [], {}, cyclic,
    { ...snapshot(), illegal: 1n }, { ...snapshot(), illegal: undefined },
    { ...snapshot(), illegal: () => {} }, { ...snapshot(), illegal: NaN },
    { ...snapshot(), toJSON() { throw new Error('must not be called'); } },
    { ...snapshot(), illegal: { toJSON: () => 'silently changed' } },
    { ...snapshot(), fields: { uuid: new Date() } }]) {
    assert.equal(f.store.saveDraft(value), false);
    assert.equal(f.store.addHistory(value, 'Invalid'), null);
  }
  assert.equal(f.store.loadDraft().snapshot.label, 'keep');
  const long = snapshot('文'.repeat(10000));
  assert.equal(f.store.saveDraft(long), true);
  assert.equal(f.store.loadDraft().snapshot.label, long.label);
  console.log('PASS non-JSON snapshots rejected without losing prior draft; valid text is not truncated');
}

{
  const disabled = {
    getItem() { throw new Error('blocked'); }, setItem() { throw new Error('quota'); },
    removeItem() { throw new Error('blocked'); }
  };
  for (const storage of [undefined, null, disabled]) {
    const store = createStore(storage);
    assert.equal(store.loadDraft(), null);
    assert.deepEqual(store.loadHistory(), []);
    assert.equal(store.saveDraft(snapshot()), false);
    assert.equal(store.addHistory(snapshot(), 'New'), null);
    assert.equal(store.removeHistory('anything'), false);
    assert.equal(store.clearDraft(), false);
    assert.equal(store.clearHistory(), false);
  }
  const data = memoryStorage();
  const unreadable = { ...data, getItem() { throw new Error('blocked'); } };
  assert.equal(createStore(unreadable).addHistory(snapshot(), 'New'), null);
  assert.equal(data.getItem(HISTORY), null, 'A failed read must not overwrite unknown saved history');
  const invalidClock = createStore(memoryStorage(), { now: () => NaN });
  assert.equal(invalidClock.saveDraft(snapshot()), false);
  assert.equal(invalidClock.addHistory(snapshot(), 'New'), null);
  console.log('PASS disabled storage, quota errors and invalid clocks never interrupt page logic');
}

{
  const context = vm.createContext({});
  vm.runInContext(fs.readFileSync(path.join(__dirname, '../assets/generator-storage.js'), 'utf8'), context);
  assert.equal(typeof context.ArgoStorage.createStore, 'function');
  assert.equal(context.ArgoStorage.HISTORY_TTL, HISTORY_TTL);
  assert.equal(context.ArgoStorage.HISTORY_LIMIT, HISTORY_LIMIT);
  const browserStore = context.ArgoStorage.createStore(memoryStorage());
  assert.equal(browserStore.saveDraft(snapshot()), true, 'Plain data may cross browser or test contexts');
  assert.equal(browserStore.loadDraft().snapshot.label, snapshot().label);
  console.log('PASS browser global and CommonJS exports');
}
