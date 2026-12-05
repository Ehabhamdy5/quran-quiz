// يقبل رابط المشروع كما يُنسخ من لوحة Supabase، ولو جاء بمسافة أو «/» في آخره أو بمسار مثل /rest/v1.
export function normalizeSupabaseUrl(raw: string | undefined): string | undefined {
  const trimmed = raw?.trim();
  if (!trimmed) return undefined;
  try {
    return new URL(trimmed).origin;
  } catch {
    return trimmed;
  }
}
