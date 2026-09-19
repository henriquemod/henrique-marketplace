#!/usr/bin/env node
import { spawnSync } from 'node:child_process';
const run = args => spawnSync('codex', args, { encoding: 'utf8', timeout: 10000 });
const version = run(['--version']);
const installed = !version.error && version.status === 0;
const features = installed ? run(['features', 'list']) : null;
const login = installed ? run(['login', 'status']) : null;
const imageFlag = features?.status === 0 ? /^image_generation\s+.*\btrue\s*$/m.test(features.stdout) : null;
console.log(JSON.stringify({
  nativeImageTool: 'Inspect the current agent tool list; shell detection cannot establish this.',
  codex: { installed, version: installed ? version.stdout.trim() : null,
    authenticated: login ? login.status === 0 : null, imageGenerationFlag: imageFlag,
    generation: 'unverified', model: 'unknown' },
  defaultMode: 'editable',
}, null, 2));
