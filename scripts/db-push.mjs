// Applies supabase/migrations to the database over a direct Postgres connection.
// Reads SUPABASE_DB_URL from the environment or from supabase/.env (gitignored).
import { existsSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { resolve } from 'node:path';

const envFile = resolve('supabase/.env');
if (existsSync(envFile)) process.loadEnvFile(envFile);

const url = process.env.SUPABASE_DB_URL;
if (!url || url.includes('[YOUR-PASSWORD]') || url.includes('YOUR-PASSWORD')) {
  console.error(
    'SUPABASE_DB_URL is missing or still a placeholder. Set it in supabase/.env (see supabase/.env.example).',
  );
  process.exit(1);
}

const extra = process.argv.slice(2).filter((a) => a !== '--'); // e.g. --dry-run
const res = spawnSync('pnpm', ['exec', 'supabase', 'db', 'push', `--remote=${url}`, ...extra], {
  stdio: 'inherit',
  shell: process.platform === 'win32',
});
process.exit(res.status ?? 1);
