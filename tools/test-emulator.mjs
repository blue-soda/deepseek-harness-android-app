// Read-only smoke test for an already running community build on a rooted test AVD.
// No model requests, token reads, persistent port forwards or workspace edits.
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { setTimeout as sleep } from 'node:timers/promises';

const serial = process.env.ANDROID_SERIAL || 'emulator-5554';
const pkg = 'com.deepseek.harness.community';
const files = `/data/user/0/${pkg}/files`;
const apk = process.argv[2];
const pin = JSON.parse(readFileSync(new URL('../android-app/kernel/package.json', import.meta.url)))
  .dependencies['@deepseek-ai/dsh'];
const adb = (...args) => execFileSync('adb', ['-s', serial, ...args], {
  encoding: 'utf8', timeout: 15000,
}).trim();
const shell = (...args) => adb('shell', ...args);

assert.equal(shell('getprop', 'ro.kernel.qemu'), '1', 'Expected an Android emulator');
if (apk) {
  const installed = shell('pm', 'path', pkg).split('\n')[0].replace(/^package:/, '');
  assert.match(installed, /^\/data\/app\/[\w.~\/=-]+\/base\.apk$/);
  const expected = createHash('sha256').update(readFileSync(apk)).digest('hex');
  assert.equal(shell('sha256sum', installed).split(' ')[0], expected);
  console.log('Installed APK SHA-256 OK', expected);
}

const forwards = [];
function forward(target) {
  const port = adb('forward', 'tcp:0', target);
  forwards.push(port);
  return 'http://127.0.0.1:' + port;
}

async function waitFor(name, probe) {
  const deadline = Date.now() + 120000;
  do {
    const response = await fetch(probe.url, { signal: AbortSignal.timeout(5000), redirect: 'manual' })
      .catch(() => null);
    if (response && await probe.ready(response)) return;
    await sleep(1500);
  } while (Date.now() < deadline);
  throw Error('Timed out waiting for ' + name);
}

try {
  const home = forward('tcp:3086');
  await waitFor('DSH pairing page', {
    url: home,
    ready: async res => res.status === 401 && (await res.text()).includes('id="token-form"'),
  });
  const kernel = JSON.parse(shell('cat', files + '/payload/dshroot/lib/node_modules/@deepseek-ai/dsh/package.json'));
  assert.equal(kernel.version, pin);
  const integrity = shell('cat', files + '/payload-integrity.txt');
  assert.match(integrity, /^OK /);
  console.log('DSH', pin, 'HTTP 401 OK,', integrity);

  // Use bare command names inside Bash. Absolute paths miss ndk_translation
  // failures when it tries to resolve argv[0] against the working directory.
  const versions = shell(`
    cd ${files}/payload || exit 1
    export LD_LIBRARY_PATH=$PWD/runtime/lib
    export PATH=$PWD/bin/emu:$PWD/bin:$PWD/runtime/bin:/system/bin
    ./bin/bash --noprofile --norc -ec '
      node --version
      rg --version
      git --version
      curl --version
      python3 --version
      bash --version
    '`);
  for (const prefix of ['v', 'ripgrep ', 'git version ', 'curl ', 'Python ', 'GNU bash, version ']) {
    const line = versions.split('\n').find(line => line.startsWith(prefix));
    assert.ok(line && /^\d+\./.test(line.slice(prefix.length)), 'Missing version for ' + prefix);
    console.log(line.split(' (')[0]);
  }

  const pid = shell('pidof', pkg);
  assert.match(pid, /^\d+$/);
  const devtools = forward('localabstract:webview_devtools_remote_' + pid);
  await waitFor('WebView', {
    url: devtools + '/json/list',
    ready: async res => res.ok && (await res.json()).some(page =>
      page.title === 'DeepSeek Harness' && page.url.startsWith('http://127.0.0.1:3086/')),
  });
  console.log('WebView loaded DeepSeek Harness');
} finally {
  for (const port of forwards) adb('forward', '--remove', 'tcp:' + port);
}
