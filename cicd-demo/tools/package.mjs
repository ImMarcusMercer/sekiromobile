import { createHash } from 'node:crypto';
import { copyFile, mkdir, readFile, writeFile } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('../', import.meta.url));
const commit = process.env.GITHUB_SHA || process.env.APP_VERSION;
if (!/^[a-f0-9]{40}$/.test(commit || '')) {
  throw new Error('Set APP_VERSION or GITHUB_SHA to the complete Git commit SHA');
}
// Deliberate allowlist: never package the game, npm modules, secrets or local evidence.
const files = ['Dockerfile', '.dockerignore', 'compose.yaml', 'package.json', 'package-lock.json',
  'src/app.mjs', 'src/content.mjs', 'src/server.mjs', 'tools/deploy.sh', 'tools/deploy.py'];
const destination = join(root, 'dist', 'local-demo');
const hashes = {};
for (const file of files) {
  const content = await readFile(join(root, file));
  hashes[file] = createHash('sha256').update(content).digest('hex');
  await mkdir(dirname(join(destination, file)), { recursive: true });
  await copyFile(join(root, file), join(destination, file));
}
await writeFile(join(destination, 'artifact.json'), JSON.stringify({ service: 'mortal-blade-local-demo', commit, files: hashes }, null, 2));
console.log(`Packaged local demo for ${commit} in ${destination}`);
