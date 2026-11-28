const assert = require('assert');
const fs = require('fs');
const os = require('os');
const path = require('path');
const vm = require('vm');
const { spawnSync } = require('child_process');

const root = path.join(__dirname, '..');
const temporary = fs.mkdtempSync(path.join(os.tmpdir(), 'argosbx-commands-'));
try {
    const html = fs.readFileSync(path.join(root, 'index.html'), 'utf8');
    const script = fs.readFileSync(path.join(root, 'assets/generator.js'), 'utf8');
    new vm.Script(script);
    const helpers = script.slice(script.indexOf('  function shellQuote'), script.indexOf('  function render'));
    const context = {};
    vm.runInNewContext('const protoKeys = ["vlpt", "vmpt"];\n' + helpers + '\nthis.api = { shellQuote, toBashVars, parseShellAssignments };', context);
    const { shellQuote, toBashVars, parseShellAssignments } = context.api;
    const marker = path.join(temporary, 'must-not-exist');
    const vars = {
        vlpt: '', vmpt: '8080', name: '中文 space \' " \\ $HOME `touch ' + marker + '` $(touch ' + marker + ') ; & | < >',
        uuid: 'f0c7ac49-872b-4df9-9074-587265818000', sub: 'y', subid: "token'&/$value", subpt: '12000',
        suburl: 'https://sub.example.com', argo: 'vmpt', agqc: '', agn: 'node.example.com', agk: 'token/a+b=c&"\'\\$'
    };
    const generated = toBashVars(vars);
    assert.deepStrictEqual({ ...parseShellAssignments(generated).params }, vars);
    const probe = 'process.stdout.write(JSON.stringify(Object.fromEntries(' + JSON.stringify(Object.keys(vars)) + '.map(k=>[k,process.env[k]]))))';
    const run = spawnSync('bash', ['-c', generated + ' ' + shellQuote(process.execPath) + ' -e ' + shellQuote(probe)], { encoding: 'utf8' });
    assert.strictEqual(run.status, 0, run.stderr);
    assert.deepStrictEqual(JSON.parse(run.stdout), vars);
    assert(!fs.existsSync(marker), 'Command substitution must remain literal');
    for (const tail of ['bash <(curl -Ls https://raw.githubusercontent.com/Pretic/ArgoSBX-Pre/main/argosbx.sh)', 'bash <(wget -qO- https://raw.githubusercontent.com/Pretic/ArgoSBX-Pre/main/argosbx.sh) rep']) {
        const parsed = parseShellAssignments(generated + ' ' + tail);
        assert.deepStrictEqual({ ...parsed.params }, vars);
        assert.strictEqual(parsed.command, tail);
    }
    assert.strictEqual(parseShellAssignments('name="simple name" uuid=abc bash whatever').params.name, 'simple name');
    assert.strictEqual(parseShellAssignments(String.raw`name="a\"b\$HOME\\c" bash whatever`).params.name, 'a"b$HOME\\c');
    assert.strictEqual(parseShellAssignments('name=' + shellQuote('a\nb\tc')).params.name, 'a\nb\tc');
    for (const input of ['name="$(touch anything)"', 'name=`id`', 'name=a;id', "name='unfinished", 'name="unfinished', 'name=abc\\']) {
        assert.throws(() => parseShellAssignments(input));
    }
    assert.strictEqual(parseShellAssignments("__proto__='literal'").params.__proto__, 'literal');
    assert(html.includes('id="suburl"'));
    assert(html.includes('src="assets/generator-storage.js"'));
    assert(html.includes('id="output" readonly'));
    assert(!script.includes('raw.githubusercontent.com/yonggekkk/argosbx/'));
    console.log('PASS shell-quoted generator, literal parser roundtrip, special characters, no command execution, HTTPS field and fork URLs');

    for (const file of ['sap.sh', 'saph.sh']) {
        const source = fs.readFileSync(path.join(root, file), 'utf8');
        const helper = source.slice(source.indexOf('write_sap_setting(){'), source.indexOf('sapsbxinstall(){'));
        assert(helper.includes("printf -v quoted '%q'"));
        const settings = path.join(temporary, file + '.settings');
        fs.writeFileSync(settings, '# extra line before settings\nCF_PASSWORDS=""\nUUIDS=""\ncrontime=5\n');
        const secret = 'pass/$HOME & "quote" \'slash\\ `touch ' + marker + '` $(touch ' + marker + ')';
        const code = helper + '\nwrite_sap_setting "$1" CF_PASSWORDS "$2" || exit 1\n' +
            'source <(sed -n "/^CF_PASSWORDS=/p" "$1")\n' +
            'printf "%s" "$CF_PASSWORDS"\n' +
            'before=$(sha256sum "$1")\n' +
            'if write_sap_setting "$1" UNKNOWN value; then exit 1; fi\n' +
            'if write_sap_setting "$1" crontime "5;touch $3"; then exit 1; fi\n' +
            '[ "$before" = "$(sha256sum "$1")" ] || exit 1\n';
        const result = spawnSync('bash', ['-c', code, 'test', settings, secret, marker], { encoding: 'utf8' });
        assert.strictEqual(result.status, 0, result.stderr);
        assert.strictEqual(result.stdout, secret);
        assert.strictEqual(fs.statSync(settings).mode & 0o777, 0o700);
        assert(!fs.existsSync(marker));
        assert(!source.includes("quoted=$(printf '%s ' $input)"));
        assert(!source.includes('read -p '));
        assert(!source.includes('raw.githubusercontent.com/yonggekkk/argosbx/'));
    }
    console.log('PASS both SAP helpers preserve credential literals, replace by name, keep owner-only permissions and reject malformed cron values');
} finally {
    fs.rmSync(temporary, { recursive: true, force: true });
}
