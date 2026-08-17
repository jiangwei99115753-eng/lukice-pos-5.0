import { spawn } from 'node:child_process';
import path from 'node:path';

const target = path.resolve(import.meta.dirname, '../../pack_upload', path.basename(import.meta.filename));
const child = spawn(process.execPath, [target, ...process.argv.slice(2)], { stdio: 'inherit' });
child.on('exit', (code) => process.exit(code ?? 1));
