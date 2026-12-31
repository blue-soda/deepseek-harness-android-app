// Validate every edit before updating the staged tree. The pinned DSH installation
// includes jsdiff, so applying unified patches needs no extra host dependencies.
import { createRequire } from 'node:module';
import fs from 'node:fs';
import { createHash } from 'node:crypto';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = fileURLToPath(new URL('.', import.meta.url));
const overlay = join(here, 'overlay/lib');
const base = JSON.parse(fs.readFileSync(join(here, 'upstream.json')));
const source = process.argv[2];
if (!source) throw Error('Expected dshroot/lib as the first argument');
const root = resolve(source);
const modules = join(root, 'node_modules');
const pkgFile = join(modules, '@deepseek-ai/dsh/package.json');
const pkg = JSON.parse(fs.readFileSync(pkgFile));
if (pkg.version !== base.version) throw Error('DSH version mismatch: ' + pkg.version);

const digest = data => createHash('sha256').update(data).digest('hex');
const { applyPatch } = createRequire(import.meta.url)(join(modules, 'diff'));
const changes = join(here, 'changes');
function listFiles(dir) {
  return fs.readdirSync(dir, { recursive: true })
    .filter(file => fs.statSync(join(dir, file)).isFile())
    .map(file => file.replaceAll('\\', '/'));
}

const edits = new Map();
const patchFiles = new Set(listFiles(changes));
for (const [name, hashes] of Object.entries(base.files)) {
  const file = join(root, name);
  const patch = name.slice('node_modules/'.length) + '.patch';
  if (!patchFiles.delete(patch)) throw Error('Missing patch: ' + patch);
  const input = fs.readFileSync(file, 'utf8');
  if (digest(input) === hashes.android) continue;
  if (digest(input) !== hashes.upstream) throw Error('Upstream file changed: ' + name);
  const output = applyPatch(input, fs.readFileSync(join(changes, patch), 'utf8'));
  if (output === false || digest(output) !== hashes.android) {
    throw Error('Patch output mismatch: ' + patch);
  }
  edits.set(file, output);
}
if (patchFiles.size) throw Error('Unregistered patches: ' + [...patchFiles].join(', '));

const files = listFiles(overlay);
const additions = fs.readFileSync(join(here, 'overlay-additions.txt'), 'utf8')
  .split(/\r?\n/).map(line => line.trim()).filter(line => line && !line.startsWith('#'));
for (const name of files) {
  if (!additions.some(path => path.endsWith('/') ? name.startsWith(path) : name === path)) {
    throw Error('Unexpected overlay file: ' + name);
  }
}
for (const path of additions) {
  if (!files.some(name => path.endsWith('/') ? name.startsWith(path) : name === path)) {
    throw Error('Missing overlay: ' + path);
  }
}


const plugins = join(here, '../plugins');
const bundled = fs.readdirSync(plugins).filter(name => name.startsWith('dsh-tool-'));
for (const dir of bundled) {
  const {name, version} = JSON.parse(fs.readFileSync(join(plugins, dir, 'package.json')));
  if (name !== '@deepseek-ai/' + dir || !version) throw Error('Invalid plugin: ' + dir);
  pkg.dependencies[name] = version;
}
const pty = fs.readFileSync(join(overlay, 'node_modules/node-pty/prebuilds/android-arm64/pty.node'));
if (pty.readUInt32BE(0) !== 0x7f454c46 || pty.readUInt16LE(18) !== 183) throw Error('Expected ARM64 pty.node');

for (const [file, output] of edits) fs.writeFileSync(file, output);

// Replace npm's desktop prebuilds with the Android package only.
fs.rmSync(join(modules, 'node-pty'), { recursive: true, force: true });
fs.cpSync(overlay, root, { recursive: true });
for (const dir of bundled) {
  const dest = join(modules, '@deepseek-ai', dir);
  fs.mkdirSync(dest, { recursive: true });
  fs.cpSync(join(plugins, dir, 'lib'), join(dest, 'lib'), { recursive: true });
  fs.copyFileSync(join(plugins, dir, 'package.json'), join(dest, 'package.json'));
}
fs.writeFileSync(pkgFile, JSON.stringify(pkg, null, 2) + '\n');
console.log(`  DSH ${pkg.version} · patches ${edits.size} · overlay ${files.length} · Android plugins ${bundled.length}`);
