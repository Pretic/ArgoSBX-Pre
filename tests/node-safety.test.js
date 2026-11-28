const assert = require('assert');
const fs = require('fs');
const os = require('os');
const path = require('path');
const net = require('net');
const http = require('http');
const crypto = require('crypto');
const { spawn } = require('child_process');
const { once } = require('events');
const { WebSocket } = require('ws');
const { loadUuid, parseVlessHeader, createProxyServer } = require('../container/nodejs/index.js');

const uuid = '8c61879d-c1e9-4ea4-945c-7437579a0d9f';
const id = Buffer.from(uuid.replace(/-/g, ''), 'hex');
const home = fs.mkdtempSync(path.join(os.tmpdir(), 'argosbx-node-test-'));
const timeout = (promise, ms = 4000) => {
    let timer;
    return Promise.race([promise, new Promise((_, reject) => {
        timer = setTimeout(() => reject(new Error('Test timed out')), ms);
    })]).finally(() => clearTimeout(timer));
};
const delay = ms => new Promise(resolve => setTimeout(resolve, ms));

function header(type, address, port = 443, options = Buffer.alloc(0)) {
    let bytes;
    if (type === 1) bytes = Buffer.from(address.split('.').map(Number));
    else if (type === 2) {
        const host = Buffer.from(address);
        bytes = Buffer.concat([Buffer.from([host.length]), host]);
    } else bytes = Buffer.from(address, 'hex');
    return Buffer.concat([Buffer.from([0]), id, Buffer.from([options.length]), options,
        Buffer.from([1, port >> 8, port & 255, type]), bytes]);
}

async function credentialTests() {
    const directory = path.join(home, 'credential');
    const generated = loadUuid(directory);
    assert.match(generated, /^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}$/);
    assert.notStrictEqual(generated, '79411d85-b0dc-4cd2-b46c-01789a18c650');
    assert.strictEqual(loadUuid(directory), generated);
    assert.notStrictEqual(loadUuid(path.join(home, 'second-credential')), generated);
    assert.strictEqual(loadUuid(directory, uuid.toUpperCase()), uuid);
    const filename = path.join(directory, 'uuid');
    fs.chmodSync(filename, 0o644);
    assert.strictEqual(loadUuid(directory), uuid);
    assert.strictEqual(fs.statSync(filename).mode & 0o777, 0o600);
    assert.throws(() => loadUuid(directory, 'short-uuid'), /complete UUID/);
    fs.writeFileSync(filename, 'corrupt');
    assert.throws(() => loadUuid(directory), /complete UUID/);
    fs.unlinkSync(filename);
    fs.symlinkSync(path.join(home, 'elsewhere'), filename);
    assert.throws(() => loadUuid(directory), /regular file/);

    // Exercise the actual main entry twice with only start.sh replaced by a local fixture.
    const app = path.join(home, 'fixture-app');
    const appHome = path.join(home, 'fixture-home');
    fs.mkdirSync(app);
    fs.copyFileSync(path.join(__dirname, '../container/nodejs/index.js'), path.join(app, 'index.js'));
    fs.writeFileSync(path.join(app, 'start.sh'), '#!/bin/sh\nprintf "%s" "$uuid" > "$HOME/child-uuid"\n', { mode: 0o600 });
    const run = async () => {
        const env = { ...process.env, HOME: appHome, PORT: '0', DOMAIN: 'example.test' };
        delete env.uuid;
        const child = spawn(process.execPath, [path.join(app, 'index.js')], { env, stdio: ['ignore', 'pipe', 'pipe'] });
        let out = '';
        child.stdout.on('data', chunk => { out += chunk; });
        const ready = (async () => {
            while (!out.includes('Server is running') || !fs.existsSync(path.join(appHome, 'child-uuid'))) {
                if (child.exitCode !== null) throw new Error('Fixture startup failed');
                await delay(10);
            }
        })();
        try {
            await timeout(ready);
            const actual = fs.readFileSync(path.join(appHome, 'agsbx', 'uuid'), 'utf8').trim();
            assert.strictEqual(fs.readFileSync(path.join(appHome, 'child-uuid'), 'utf8'), actual);
            assert(out.includes('vless://' + actual + '@'));
            assert.strictEqual(fs.statSync(path.join(app, 'start.sh')).mode & 0o777, 0o600);
            return actual;
        } finally {
            child.kill('SIGTERM');
            await once(child, 'exit');
        }
    };
    const first = await run();
    fs.unlinkSync(path.join(appHome, 'child-uuid'));
    assert.strictEqual(await run(), first);
    console.log('PASS random/persisted UUID, private file, identical child credential, real restart');
}

function parserTests() {
    const cases = [
        [header(1, '127.0.0.1'), '127.0.0.1'],
        [header(2, 'example.com'), 'example.com'],
        [header(2, '例子.测试'), 'xn--fsqu00a.xn--0zwm56d'],
        [header(3, '20010db8000000000000000000000001'), '2001:db8:0:0:0:0:0:1'],
        [header(2, 'example.com', 443, Buffer.alloc(255)), 'example.com']
    ];
    for (const [bytes, host] of cases) {
        assert.deepStrictEqual(parseVlessHeader(bytes, id), { host, port: 443, offset: bytes.length });
        for (let i = 0; i < bytes.length; i++) assert.strictEqual(parseVlessHeader(bytes.subarray(0, i), id), null);
        assert.strictEqual(parseVlessHeader(Buffer.concat([bytes, Buffer.from('payload')]), id).offset, bytes.length);
    }
    const invalid = [];
    for (const [offset, value] of [[0, 1], [1, id[0] ^ 1], [18, 2], [21, 9]]) {
        const bytes = header(1, '127.0.0.1'); bytes[offset] = value; invalid.push(bytes);
    }
    invalid.push(header(1, '127.0.0.1', 0), header(2, ''), header(2, 'a\0b'), header(2, 'host/path'), header(2, 'a..b'));
    const badUtf8 = header(2, 'ok'); badUtf8[23] = 0xff; invalid.push(badUtf8);
    for (const bytes of invalid) assert(parseVlessHeader(bytes, id).error);
    for (let i = 0; i < 2000; i++) {
        const bytes = crypto.randomBytes(i % 540);
        if (bytes.length >= 18) { bytes[0] = 0; id.copy(bytes, 1); }
        assert.doesNotThrow(() => parseVlessHeader(bytes, id));
    }
    console.log('PASS IPv4/domain/IDN/IPv6 headers, all truncation points, malformed requests, bounded parser fuzz');
}

const request = (port, route) => new Promise((resolve, reject) => {
    http.get({ host: '127.0.0.1', port, path: route }, res => {
        let body = ''; res.on('data', chunk => { body += chunk; });
        res.on('end', () => resolve({ status: res.statusCode, headers: res.headers, body }));
    }).on('error', reject);
});

async function proxyTests() {
    fs.mkdirSync(path.join(home, 'agsbx'));
    fs.writeFileSync(path.join(home, 'agsbx', 'jh.txt'), 'backend-node');
    const { server, wss, vlessInfo } = createProxyServer({ uuid, home, domain: 'example.test', name: '中文 # & name' });
    server.listen(0, '127.0.0.1'); await once(server, 'listening');
    const port = server.address().port;
    const peers = new Set();
    const echo = net.createServer(socket => {
        peers.add(socket); socket.on('close', () => peers.delete(socket));
        socket.on('error', () => {}); socket.pipe(socket);
    });
    echo.listen(0, '127.0.0.1'); await once(echo, 'listening');
    const echoPort = echo.address().port;
    const originalConnect = net.connect;
    net.connect = function(options, ...rest) {
        if (options && options.host === 'pending.test') {
            options = { ...options, lookup: (_host, opts, cb) => setTimeout(() => {
                if (opts.all) cb(null, [{ address: '127.0.0.1', family: 4 }]);
                else cb(null, '127.0.0.1', 4);
            }, 80) };
        }
        return originalConnect.call(this, options, ...rest);
    };
    const connect = async () => {
        const ws = new WebSocket('ws://127.0.0.1:' + port);
        ws.on('error', () => {}); await once(ws, 'open'); return ws;
    };
    const roundTrip = async (bytes, kind) => {
        const ws = await connect();
        let received = Buffer.alloc(0);
        const done = new Promise((resolve, reject) => {
            ws.on('message', chunk => {
                received = Buffer.concat([received, chunk]);
                if (received.length >= 5) resolve();
            });
            ws.on('error', reject);
            ws.on('close', () => { if (received.length < 5) reject(new Error('Premature close')); });
        });
        if (kind === 'messages') {
            ws.send(bytes.subarray(0, 7)); ws.send(bytes.subarray(7, 20));
            ws.send(Buffer.concat([bytes.subarray(20), Buffer.from('A')]));
        } else if (kind === 'fragments') {
            ws.send(bytes.subarray(0, 7), { fin: false });
            ws.send(Buffer.concat([bytes.subarray(7), Buffer.from('A')]), { fin: true });
        } else ws.send(Buffer.concat([bytes, Buffer.from('A')]));
        ws.send(Buffer.from('B')); ws.send(Buffer.from('C'));
        try {
            await timeout(done);
            assert.deepStrictEqual(received, Buffer.from([0, 0, 65, 66, 67]));
        } finally { ws.terminate(); }
    };
    try {
        const sub = await request(port, '/' + uuid);
        assert.strictEqual(sub.status, 200); assert.strictEqual(sub.headers['cache-control'], 'no-store');
        assert.strictEqual(sub.body, vlessInfo + '\nbackend-node');
        assert.strictEqual((await request(port, '/wrong-uuid')).status, 404);
        assert(!(await request(port, '/')).body.includes(uuid));
        await roundTrip(header(1, '127.0.0.1', echoPort));
        await roundTrip(header(2, 'pending.test', echoPort), 'messages');
        await roundTrip(header(2, 'pending.test', echoPort), 'fragments');
        const payload = Buffer.alloc(512 * 1024, 97);
        const ending = net.createServer(socket => { socket.on('error', () => {}); socket.end(payload); });
        ending.listen(0, '127.0.0.1'); await once(ending, 'listening');
        const final = await connect();
        const chunks = [];
        final.on('message', data => chunks.push(data));
        const closed = once(final, 'close');
        final.send(header(1, '127.0.0.1', ending.address().port));
        try {
            await timeout(closed);
            assert.deepStrictEqual(Buffer.concat(chunks), Buffer.concat([Buffer.from([0, 0]), payload]));
        } finally { final.terminate(); await new Promise(resolve => ending.close(resolve)); }
        for (const message of ['not binary', Buffer.from([1]), header(1, '127.0.0.1', 0)]) {
            const ws = await connect(); const closed = once(ws, 'close'); ws.send(message);
            const [code] = await timeout(closed); assert([1003, 1008].includes(code));
        }
        const short = await connect(); short.send(Buffer.from([0]));
        assert.strictEqual((await request(port, '/')).status, 200); short.terminate();
        const oversized = await connect();
        const oversizedClosed = once(oversized, 'close');
        oversized.send(Buffer.alloc(1024 * 1024 + 1));
        assert.strictEqual((await timeout(oversizedClosed))[0], 1009);
        const socket = originalConnect({ host: '127.0.0.1', port });
        let response = ''; socket.on('data', data => { response += data; });
        socket.write('GET / HTTP/1.1\r\nHost: localhost\r\nConnection: Upgrade\r\nUpgrade: websocket\r\nSec-WebSocket-Version: 13\r\nSec-WebSocket-Key: invalid\r\n\r\n');
        await timeout(once(socket, 'close')); assert(response.startsWith('HTTP/1.1 400'));
        assert.strictEqual((await request(port, '/')).status, 200);
        console.log('PASS real local WS/TCP relay, delayed DNS payload order, frame/message fragmentation, invalid client isolation, HTTP upgrade rejection');
    } finally {
        net.connect = originalConnect;
        for (const ws of wss.clients) ws.terminate();
        for (const peer of peers) peer.destroy();
        wss.close(); await new Promise(resolve => server.close(resolve));
        await new Promise(resolve => echo.close(resolve));
    }
}

(async () => {
    try { await credentialTests(); parserTests(); await proxyTests(); }
    finally { fs.rmSync(home, { recursive: true, force: true }); }
})().catch(err => { console.error(err); process.exitCode = 1; });
