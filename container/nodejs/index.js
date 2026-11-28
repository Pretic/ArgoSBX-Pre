const os = require('os');
const http = require('http');
const fs = require('fs');
const path = require('path');
const net = require('net');
const crypto = require('crypto');
const { domainToASCII } = require('url');
const { TextDecoder } = require('util');
const { spawn } = require('child_process');
const { WebSocket, WebSocketServer, createWebSocketStream } = require('ws');

const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

function loadUuid(directory, supplied = '') {
    fs.mkdirSync(directory, { recursive: true, mode: 0o700 });
    const filename = path.join(directory, 'uuid');
    let saved = '';
    try {
        if (!fs.lstatSync(filename).isFile()) throw new Error('UUID path must be a regular file');
        saved = fs.readFileSync(filename, 'utf8').trim();
    } catch (err) {
        if (err.code !== 'ENOENT') throw err;
    }
    let uuid = supplied.trim() || saved;
    if (!uuid) {
        const bytes = crypto.randomBytes(16);
        bytes[6] = (bytes[6] & 0x0f) | 0x40;
        bytes[8] = (bytes[8] & 0x3f) | 0x80;
        const hex = bytes.toString('hex');
        uuid = [hex.slice(0, 8), hex.slice(8, 12), hex.slice(12, 16), hex.slice(16, 20), hex.slice(20)].join('-');
    }
    if (!UUID_PATTERN.test(uuid)) throw new Error('uuid must be a complete UUID');
    uuid = uuid.toLowerCase();
    if (saved !== uuid) {
        const temporary = filename + '.' + process.pid + '.' + crypto.randomBytes(6).toString('hex') + '.tmp';
        try {
            fs.writeFileSync(temporary, uuid + '\n', { flag: 'wx', mode: 0o600 });
            fs.renameSync(temporary, filename);
        } finally {
            try { fs.unlinkSync(temporary); } catch (err) { if (err.code !== 'ENOENT') throw err; }
        }
    }
    fs.chmodSync(filename, 0o600);
    return uuid;
}

// null means the next WebSocket message may complete the VLESS header.
function parseVlessHeader(data, expectedId) {
    if (!Buffer.isBuffer(data)) return { error: 'Binary VLESS data required' };
    if (data.length < 1) return null;
    if (data[0] !== 0) return { error: 'Unsupported VLESS version' };
    if (data.length < 17) return null;
    if (!crypto.timingSafeEqual(data.subarray(1, 17), expectedId)) return { error: 'Invalid UUID' };
    if (data.length < 18) return null;
    let offset = 18 + data[17];
    if (data.length < offset + 4) return null;
    if (data[offset++] !== 1) return { error: 'Only TCP is supported' };
    const port = data.readUInt16BE(offset);
    offset += 2;
    if (port === 0) return { error: 'Invalid destination port' };
    const type = data[offset++];
    let host;
    if (type === 1) {
        if (data.length < offset + 4) return null;
        host = Array.from(data.subarray(offset, offset + 4)).join('.');
        offset += 4;
    } else if (type === 2) {
        if (data.length < offset + 1) return null;
        const length = data[offset++];
        if (length === 0) return { error: 'Empty destination host' };
        if (data.length < offset + length) return null;
        try {
            const decoded = new TextDecoder('utf-8', { fatal: true }).decode(data.subarray(offset, offset + length));
            if (/[\s\x00-\x1f\x7f/\\:#?@%\[\]]/u.test(decoded)) return { error: 'Invalid destination host' };
            host = domainToASCII(decoded);
        } catch (_) {
            return { error: 'Invalid destination host' };
        }
        if (!/^[a-z0-9_.-]+$/i.test(host) || host.replace(/\.$/, '').split('.').some(label => !label || label.length > 63)) {
            return { error: 'Invalid destination host' };
        }
        offset += length;
    } else if (type === 3) {
        if (data.length < offset + 16) return null;
        const groups = [];
        for (let i = 0; i < 16; i += 2) groups.push(data.readUInt16BE(offset + i).toString(16));
        host = groups.join(':');
        offset += 16;
    } else {
        return { error: 'Unsupported destination address type' };
    }
    return { host, port, offset };
}

function handleVlessConnection(ws, expectedId) {
    let pending = Buffer.alloc(0);
    let remote;
    let duplex;
    const timer = setTimeout(() => ws.terminate(), 10000);
    timer.unref();
    const cleanup = () => {
        clearTimeout(timer);
        if (remote) remote.destroy();
        if (duplex && !duplex.destroyed) duplex.destroy();
    };
    ws.on('error', cleanup);
    ws.on('close', cleanup);
    const receiveHeader = (data, isBinary) => {
        if (ws.readyState !== WebSocket.OPEN) return;
        if (!isBinary) {
            ws.close(1003, 'Binary VLESS data required');
            return;
        }
        pending = pending.length ? Buffer.concat([pending, data]) : data;
        const header = parseVlessHeader(pending, expectedId);
        if (!header) return;
        ws.removeListener('message', receiveHeader);
        clearTimeout(timer);
        if (header.error) {
            ws.close(1008, header.error);
            return;
        }
        // Buffer later messages immediately, including those received during DNS/TCP setup.
        duplex = createWebSocketStream(ws);
        duplex.on('error', cleanup);
        try {
            remote = net.connect({ host: header.host, port: header.port });
        } catch (_) {
            ws.terminate();
            cleanup();
            return;
        }
        remote.on('error', () => { ws.terminate(); cleanup(); });
        remote.once('close', () => { if (!remote.readableEnded && !duplex.destroyed) duplex.destroy(); });
        remote.setTimeout(10000, () => { ws.terminate(); cleanup(); });
        remote.once('connect', () => {
            remote.setTimeout(0);
            ws.send(Buffer.from([0, 0]), err => { if (err) cleanup(); });
            if (pending.length > header.offset) remote.write(pending.subarray(header.offset));
            pending = null;
            duplex.pipe(remote).pipe(duplex);
        });
    };
    ws.on('message', receiveHeader);
}

function createProxyServer({ uuid, home, domain = 'YOUR.DOMAIN', name = os.hostname() }) {
    if (!UUID_PATTERN.test(uuid)) throw new Error('uuid must be a complete UUID');
    const subtxt = path.join(home, 'agsbx', 'jh.txt');
    const query = new URLSearchParams({ encryption: 'none', security: 'tls', sni: domain, fp: 'chrome', type: 'ws', host: domain, path: '/' });
    const vlessInfo = 'vless://' + uuid + '@' + domain + ':443?' + query + '#' + encodeURIComponent('Vl-ws-tls-' + name);
    const server = http.createServer((req, res) => {
        res.setHeader('Content-Type', 'text/plain; charset=utf-8');
        if (req.url === '/') {
            res.end('🟢恭喜！Argosbx小钢炮脚本-nodejs版部署成功！\n\n查看节点信息路径：/你的uuid');
        } else if (req.url === '/' + uuid) {
            res.setHeader('Cache-Control', 'no-store');
            fs.readFile(subtxt, 'utf8', (err, data) => res.end(err ? vlessInfo : vlessInfo + '\n' + data));
        } else {
            res.writeHead(404);
            res.end('404 Not Found');
        }
    });
    const rejectUpgrade = (_err, socket) => {
        socket.on('error', () => {});
        if (socket.writable) socket.end('HTTP/1.1 400 Bad Request\r\nConnection: close\r\nContent-Length: 0\r\n\r\n');
        else socket.destroy();
    };
    server.on('clientError', rejectUpgrade);
    // Bound one message's allocation without limiting the lifetime TCP stream.
    const wss = new WebSocketServer({ server, maxPayload: 1024 * 1024 });
    wss.on('error', err => console.error('WebSocket server failed: ' + err.message));
    wss.on('wsClientError', rejectUpgrade);
    const expectedId = Buffer.from(uuid.replace(/-/g, ''), 'hex');
    wss.on('connection', ws => handleVlessConnection(ws, expectedId));
    return { server, wss, vlessInfo };
}

function main() {
    const home = process.env.HOME || os.homedir();
    const uuid = loadUuid(path.join(home, 'agsbx'), process.env.uuid || '');
    const { server, vlessInfo } = createProxyServer({ uuid, home, domain: process.env.DOMAIN, name: process.env.NAME });
    console.log('vless-ws-tls节点分享: ' + vlessInfo);
    const child = spawn('bash', [path.join(__dirname, 'start.sh')], {
        env: { ...process.env, HOME: home, uuid }, stdio: 'inherit'
    });
    child.on('error', err => console.error('start.sh failed: ' + err.message));
    child.on('exit', code => { if (code) console.error('start.sh exited with code ' + code); });
    server.on('error', err => { console.error('Server failed: ' + err.message); process.exitCode = 1; });
    server.listen(process.env.PORT || 3000, () => console.log('Server is running on port ' + server.address().port));
}

if (require.main === module) {
    try { main(); } catch (err) { console.error('Startup failed: ' + err.message); process.exitCode = 1; }
}

module.exports = { loadUuid, parseVlessHeader, createProxyServer };
