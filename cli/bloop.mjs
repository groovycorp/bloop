#!/usr/bin/env node
// bloop · cli/bloop.mjs
//
// The npm installer. It sets bloop up for one project, the one it runs in, and
// never touches ~/.claude. The plugin itself still loads from the GitHub
// marketplace: this package only writes the project's files.
//
// Node built-ins only, so npx has nothing to install.

import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

const HERE = dirname(fileURLToPath(import.meta.url));
const PKG = JSON.parse(readFileSync(join(HERE, '..', 'package.json'), 'utf8'));

const HELP = `bloop ${PKG.version} · sets up bloop for this project only

Usage
  npx ${PKG.name} <command> [options]

Commands
  help             this text

Options
  -h, --help       this text
  -v, --version    the version
`;

function main(argv) {
  const [cmd] = argv;
  if (!cmd || cmd === 'help' || cmd === '-h' || cmd === '--help') {
    process.stdout.write(HELP);
    return 0;
  }
  if (cmd === '-v' || cmd === '--version') {
    process.stdout.write(`${PKG.version}\n`);
    return 0;
  }
  process.stderr.write(`bloop: unknown command "${cmd}"\n\n${HELP}`);
  return 64;
}

process.exitCode = main(process.argv.slice(2));
