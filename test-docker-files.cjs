'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const baseDir = __dirname;
const read = (rel) => fs.readFileSync(path.join(baseDir, rel), 'utf8');

const requiredFiles = [
  'Dockerfile',
  'entrypoint.sh',
  'start-docker.sh',
  '.github/workflows/build-docker.yml',
  'HUONG-DAN-DOCKER.md'
];

for (const rel of requiredFiles) {
  const full = path.join(baseDir, rel);
  assert.ok(fs.existsSync(full), `Missing required file: ${rel}`);
}

for (const sh of ['entrypoint.sh', 'start-docker.sh']) {
  const content = read(sh);
  assert.ok(content.startsWith('#!/bin/bash\n'), `${sh} must start with Unix #!/bin/bash shebang`);
  assert.ok(!content.includes('\r'), `${sh} must use Unix LF line endings only (no CR)`);
}

const dockerfile = read('Dockerfile');
for (const token of [
  'FROM ubuntu:24.04',
  'Europe/Berlin',
  'libgtk-3-0t64',
  'libnss3',
  'tigervnc-standalone-server',
  'novnc',
  'websockify',
  'USER container',
  'ENTRYPOINT ["/usr/bin/tini", "-g", "--", "/entrypoint.sh"]'
]) {
  assert.ok(dockerfile.includes(token), `Dockerfile missing expected content: ${token}`);
}
assert.ok(!/github_pat_|ghp_|VNC_PASSWORD=/i.test(dockerfile), 'Dockerfile must not embed secrets or passwords');

const startScript = read('start-docker.sh');
for (const token of [
  '--no-sandbox',
  '--enable-webgl',
  '--use-angle=swiftshader',
  '--enable-unsafe-swiftshader',
  '--ssl-only',
  '-BlacklistThreshold',
  'update.lock',
  'app.heartbeat',
  'vnc-password.txt',
  'rm -f "$VNC_PASS_TXT"'
]) {
  assert.ok(startScript.includes(token), `start-docker.sh missing expected content: ${token}`);
}
assert.ok(!/VNC_PASSWORD:-["'][^"']+["']/.test(startScript), 'start-docker.sh must not set a default VNC password');

const workflow = read('.github/workflows/build-docker.yml');
for (const token of [
  'ghcr.io',
  'packages: write',
  'linux/amd64',
  '${GITHUB_REPOSITORY,,}'
]) {
  assert.ok(workflow.includes(token), `build-docker.yml missing expected content: ${token}`);
}

const guide = read('HUONG-DAN-DOCKER.md');
for (const token of [
  'Benutzerdefiniertes Bild...',
  '/usr/local/bin/start-docker.sh',
  'vnc-password.txt',
  '26039',
  'Sandbox'
]) {
  assert.ok(guide.includes(token), `HUONG-DAN-DOCKER.md missing expected content: ${token}`);
}

console.log('PASS: All Altare Docker files exist, use LF endings, include required flags/security checks, and contain no embedded secrets.');
