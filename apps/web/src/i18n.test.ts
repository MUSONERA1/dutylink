import { describe, expect, it } from 'vitest';
import en from './locales/en.json';
import fr from './locales/fr.json';
import rw from './locales/rw.json';

/** Every key of the page chrome (menu, login, api, setup) in every language; no stale keys. */
function keys(o: Record<string, unknown>, prefix = ''): string[] {
  return Object.entries(o).flatMap(([k, v]) =>
    typeof v === 'object' && v !== null
      ? keys(v as Record<string, unknown>, `${prefix}${k}.`)
      : [`${prefix}${k}`],
  );
}

describe('translations', () => {
  const base = new Set(keys(en));
  const needed = ['menu', 'login', 'api', 'notConfigured'];
  for (const [name, file] of [
    ['fr', fr],
    ['rw', rw],
  ] as const) {
    it(`${name} has no stale keys and covers the whole page chrome`, () => {
      const have = new Set(keys(file));
      for (const k of have) expect(base.has(k), `stale ${k}`).toBe(true);
      for (const k of base) {
        if (needed.some((n) => k.startsWith(`${n}.`)))
          expect(have.has(k), `missing ${k}`).toBe(true);
      }
    });
  }
});
