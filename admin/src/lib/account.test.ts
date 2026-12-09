import { describe, expect, it } from 'vitest';
import { originFrom, parseNewPassword, safeNext } from './account';

const fd = (o: Record<string, string>) => {
  const f = new FormData();
  for (const [k, v] of Object.entries(o)) f.set(k, v);
  return f;
};
const hdrs = (o: Record<string, string>) => ({
  get: (n: string) => o[n] ?? null,
});

describe('parseNewPassword', () => {
  it('accepts matching passwords of 10+ chars', () => {
    expect(parseNewPassword(fd({ password: 'abcdefghij', confirm: 'abcdefghij' })).success).toBe(true);
  });
  it('rejects short or mismatched passwords', () => {
    expect(parseNewPassword(fd({ password: 'short', confirm: 'short' })).success).toBe(false);
    expect(parseNewPassword(fd({ password: 'abcdefghij', confirm: 'abcdefghik' })).success).toBe(false);
  });
});

describe('safeNext', () => {
  it('keeps in-app paths only', () => {
    expect(safeNext('/account/password')).toBe('/account/password');
    expect(safeNext('https://evil.example')).toBe('/questions');
    expect(safeNext('//evil.example')).toBe('/questions');
    expect(safeNext('/\\evil.example')).toBe('/questions');
    expect(safeNext(null)).toBe('/questions');
  });
});

describe('originFrom', () => {
  it('uses forwarded host and proto', () => {
    expect(
      originFrom(
        hdrs({
          'x-forwarded-host': 'admin.example.app',
          'x-forwarded-proto': 'https',
        }),
      ),
    ).toBe('https://admin.example.app');
    expect(originFrom(hdrs({ host: 'localhost:3000' }))).toBe('http://localhost:3000');
  });
});
