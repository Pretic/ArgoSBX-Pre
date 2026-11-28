(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory();
  else root.ArgoStorage = factory();
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  var HISTORY_TTL = 7 * 24 * 60 * 60 * 1000;
  var HISTORY_LIMIT = 20;
  var DRAFT_KEY = 'argosbx-pre:draft:v1';
  var HISTORY_KEY = 'argosbx-pre:history:v1';

  function record(value) {
    if (!value || typeof value !== 'object' || Array.isArray(value)) return false;
    var prototype = Object.getPrototypeOf(value);
    return prototype === null || Object.getPrototypeOf(prototype) === null;
  }

  function stringMap(value) {
    return record(value) && Object.keys(value).every(function (key) {
      return typeof value[key] === 'string';
    });
  }

  function validSnapshot(value) {
    return record(value) && value.version === 1 &&
      typeof value.activeCommand === 'string' &&
      (value.commandType === 'curl' || value.commandType === 'wget') &&
      typeof value.label === 'string' && stringMap(value.fields) &&
      stringMap(value.extra) && record(value.protocols) &&
      Object.keys(value.protocols).every(function (key) {
        var protocol = value.protocols[key];
        return record(protocol) && typeof protocol.enabled === 'boolean' &&
          typeof protocol.port === 'string';
      });
  }

  function jsonData(value, ancestors) {
    if (value === null || typeof value === 'string' || typeof value === 'boolean') return true;
    if (typeof value === 'number') return Number.isFinite(value);
    if ((!record(value) && !Array.isArray(value)) || ancestors.has(value) ||
        Object.getOwnPropertySymbols(value).length || typeof value.toJSON === 'function') return false;
    ancestors.add(value);
    var valid = Object.keys(value).every(function (key) {
      var property = Object.getOwnPropertyDescriptor(value, key);
      return Object.prototype.hasOwnProperty.call(property, 'value') && jsonData(property.value, ancestors);
    });
    if (Array.isArray(value)) {
      for (var i = 0; valid && i < value.length; i++) valid = Object.prototype.hasOwnProperty.call(value, i);
    }
    ancestors.delete(value);
    return valid;
  }

  // JSON round-tripping keeps returned values detached without assigning keys
  // such as __proto__ to another object's prototype.
  function copySnapshot(value) {
    try {
      if (!jsonData(value, new Set()) || !validSnapshot(value)) return null;
      var copy = JSON.parse(JSON.stringify(value));
      return validSnapshot(copy) ? copy : null;
    } catch (_) { return null; }
  }

  function fingerprint(value) {
    if (!value || typeof value !== 'object') return JSON.stringify(value);
    if (Array.isArray(value)) return '[' + value.map(fingerprint).join(',') + ']';
    return '{' + Object.keys(value).sort().map(function (key) {
      return JSON.stringify(key) + ':' + fingerprint(value[key]);
    }).join(',') + '}';
  }

  function defaultId() {
    if (typeof crypto !== 'undefined' && typeof crypto.randomUUID === 'function') {
      return crypto.randomUUID();
    }
    return Date.now().toString(36) + '-' + Math.random().toString(36).slice(2);
  }

  function createStore(storage, options) {
    options = options || {};
    var now = typeof options.now === 'function' ? options.now : Date.now;
    var makeId = typeof options.makeId === 'function' ? options.makeId : defaultId;

    function time() {
      try {
        var at = now();
        return Number.isFinite(at) && at >= 0 ? at : null;
      } catch (_) { return null; }
    }

    function read(key) {
      var raw;
      try { raw = storage.getItem(key); } catch (_) { return { ok: false, value: null }; }
      if (raw === null) return { ok: true, value: null };
      try { return { ok: true, value: JSON.parse(raw) }; }
      catch (_) { return { ok: true, value: null }; }
    }

    function write(key, value) {
      try { storage.setItem(key, JSON.stringify(value)); return true; }
      catch (_) { return false; }
    }

    function remove(key) {
      try { storage.removeItem(key); return true; }
      catch (_) { return false; }
    }

    function history() {
      var stored = read(HISTORY_KEY);
      var at = time();
      if (!stored.ok || at === null) return { ok: false, entries: [] };
      var envelope = stored.value;
      if (!record(envelope) || envelope.version !== 1 || !Array.isArray(envelope.entries)) {
        return { ok: true, entries: [] };
      }
      var entries = [];
      envelope.entries.forEach(function (entry) {
        if (!record(entry) || typeof entry.id !== 'string' || !entry.id ||
            typeof entry.title !== 'string' || !Number.isFinite(entry.at) ||
            entry.at < 0 || entry.at > at || at - entry.at >= HISTORY_TTL) return;
        var snapshot = copySnapshot(entry.snapshot);
        if (snapshot) entries.push({ id: entry.id, at: entry.at, title: entry.title, snapshot: snapshot });
      });
      entries.sort(function (a, b) { return b.at - a.at; });
      var ids = new Set();
      var snapshots = new Set();
      entries = entries.filter(function (entry) {
        var signature = fingerprint(entry.snapshot);
        if (ids.has(entry.id) || snapshots.has(signature)) return false;
        ids.add(entry.id);
        snapshots.add(signature);
        return true;
      }).slice(0, HISTORY_LIMIT);
      if (JSON.stringify(entries) !== JSON.stringify(envelope.entries)) {
        write(HISTORY_KEY, { version: 1, entries: entries });
      }
      return { ok: true, entries: entries };
    }

    return {
      loadDraft: function () {
        var stored = read(DRAFT_KEY).value;
        if (!record(stored) || stored.version !== 1 || !Number.isFinite(stored.at) || stored.at < 0) return null;
        var snapshot = copySnapshot(stored.snapshot);
        return snapshot ? { snapshot: snapshot, at: stored.at } : null;
      },
      saveDraft: function (value) {
        var snapshot = copySnapshot(value);
        var at = time();
        return snapshot !== null && at !== null && write(DRAFT_KEY, { version: 1, at: at, snapshot: snapshot });
      },
      clearDraft: function () { return remove(DRAFT_KEY); },
      loadHistory: function () { return history().entries; },
      addHistory: function (value, title) {
        var snapshot = copySnapshot(value);
        var at = time();
        if (!snapshot || at === null || typeof title !== 'string') return null;
        var saved = history();
        if (!saved.ok) return null;
        var signature = fingerprint(snapshot);
        var duplicate = saved.entries.find(function (entry) { return fingerprint(entry.snapshot) === signature; });
        var id;
        try { id = duplicate ? duplicate.id : makeId(); } catch (_) { return null; }
        if (typeof id !== 'string' || !id) return null;
        if (!duplicate) {
          var baseId = id;
          var suffix = 0;
          while (saved.entries.some(function (entry) { return entry.id === id; })) id = baseId + '-' + (++suffix);
        }
        var entry = { id: id, at: at, title: title, snapshot: snapshot };
        var entries = [entry].concat(saved.entries.filter(function (old) {
          return fingerprint(old.snapshot) !== signature;
        })).slice(0, HISTORY_LIMIT);
        return write(HISTORY_KEY, { version: 1, entries: entries }) ? entry : null;
      },
      removeHistory: function (id) {
        if (typeof id !== 'string' || !id) return false;
        var saved = history();
        if (!saved.ok) return false;
        var entries = saved.entries.filter(function (entry) { return entry.id !== id; });
        if (entries.length === saved.entries.length) return false;
        return write(HISTORY_KEY, { version: 1, entries: entries });
      },
      clearHistory: function () { return remove(HISTORY_KEY); }
    };
  }

  return { createStore: createStore, HISTORY_TTL: HISTORY_TTL, HISTORY_LIMIT: HISTORY_LIMIT };
});
