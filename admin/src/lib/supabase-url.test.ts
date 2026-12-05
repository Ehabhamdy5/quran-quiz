import { describe, expect, it } from 'vitest';
import { normalizeSupabaseUrl } from './supabase-url';

describe('normalizeSupabaseUrl', () => {
  it('keeps a clean project URL', () => {
    expect(normalizeSupabaseUrl('https://abc.supabase.co')).toBe('https://abc.supabase.co');
  });
  it('drops a trailing slash, a path and surrounding spaces', () => {
    expect(normalizeSupabaseUrl(' https://abc.supabase.co/ \n')).toBe('https://abc.supabase.co');
    expect(normalizeSupabaseUrl('https://abc.supabase.co/rest/v1/')).toBe('https://abc.supabase.co');
  });
  it('returns undefined when empty', () => {
    expect(normalizeSupabaseUrl(undefined)).toBeUndefined();
    expect(normalizeSupabaseUrl('  ')).toBeUndefined();
  });
});
