// Run against the patched tree after a build, with no model credentials or network.
import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { pathToFileURL, fileURLToPath } from 'node:url';
import { test } from 'node:test';

const repo = fileURLToPath(new URL('../', import.meta.url));
const root = path.resolve(process.argv[2] ?? path.join(repo, 'android-app/staging/dshroot/lib'));
const scope = path.join(root, 'node_modules/@deepseek-ai');
const json = async file => JSON.parse(await fs.readFile(file, 'utf8'));
const load = name => import(pathToFileURL(path.join(scope, name, 'lib/index.js')));

test('boot, CLI and plugin declarations use the packaged versions', async () => {
  const cli = await json(path.join(scope, 'dsh/package.json'));
  const pin = await json(path.join(repo, 'android-app/kernel/package.json'));
  assert.equal(cli.version, pin.dependencies['@deepseek-ai/dsh']);
  assert.equal((await json(path.join(scope, 'dsh-app-boot/package.json'))).version, cli.version);
  for (const dir of await fs.readdir(path.join(repo, 'plugins'))) {
    if (!dir.startsWith('dsh-tool-')) continue;
    const plugin = await json(path.join(scope, dir, 'package.json'));
    assert.equal(cli.dependencies[plugin.name], plugin.version);
    assert.equal(typeof (await load(dir)).apply, 'function');
  }
});

test('Android bash reports the same executable it runs', async () => {
  const { LocalBashExecutor } = await load('dsh-bash-local');
  const previous = process.env.DSH_BASH_PATH;
  try {
    process.env.DSH_BASH_PATH = '/payload/bin/bash';
    const executor = Object.create(LocalBashExecutor.prototype);
    executor.executeArgv = (_, argv) => argv;
    assert.equal(executor.program.executable, process.env.DSH_BASH_PATH);
    assert.deepEqual(await executor.execute({command:'pwd'}), ['/payload/bin/bash', '-c', 'pwd']);
  } finally {
    if (previous == null) delete process.env.DSH_BASH_PATH;
    else process.env.DSH_BASH_PATH = previous;
  }
});

test('Android exclusive create handles denied links and concurrent writes', async t => {
  const { fileOperation } = await load('dsh-util-file-operations');
  const cwd = await fs.mkdtemp(path.join(os.tmpdir(), 'dsh-fs-'));
  t.after(() => fs.rm(cwd, { recursive: true, force: true }));
  const target = path.join(cwd, 'file');
  const request = {
    op: 'write', path: target, display: 'file', expected: {kind:'createIfAbsent'},
    content: 'first', basisMaxBytes: 1024
  };
  const denied = () => { throw Object.assign(new Error('link denied'), {code:'EPERM'}); };
  const write = linkFile => fileOperation(request, {fs, path, cwd, platform:'android', hooks:{linkFile}});
  await write(denied);
  assert.equal(await fs.readFile(target, 'utf8'), 'first');
  await fs.unlink(target);
  await assert.rejects(write(async () => {
    await fs.writeFile(target, 'winner');
    denied();
  }), { code: 'FS_NOT_OBSERVED' });
  assert.equal(await fs.readFile(target, 'utf8'), 'winner');
  await fs.unlink(target);
  await assert.rejects(write(() => { throw Object.assign(new Error('I/O'), {code:'EIO'}); }), {code:'FS_IO_ERROR'});
  assert.deepEqual(await fs.readdir(cwd), []);
});

test('the login probe matches the packaged pairing page', async () => {
  const read = name => fs.readFile(path.join(scope, name), 'utf8');
  const page = await read('dsh-client-remote-connection/lib/index.js');
  for (const marker of ['id="auth-card"', 'id="token-form"', 'dsh-device-pairing']) {
    assert.ok(page.includes(marker), 'Recheck MainActivity.isDshEngine: ' + marker);
  }
});

test('the bundled remote plugin waits for webServer on Android', async () => {
  const source = await fs.readFile(path.join(repo, 'vendor/ds-harness-remote/dist/index.js'), 'utf8');
  assert.ok(source.includes('ctx.inject(["settings", "connection", "webServer", "typertGateway"], activateWhenCarrierReady);'),
    'Reapply the Android webServer injection patch before updating vendor/ds-harness-remote');
});
