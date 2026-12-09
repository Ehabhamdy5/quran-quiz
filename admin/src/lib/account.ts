import { z } from 'zod';

export const newPasswordSchema = z
  .object({
    password: z.string().min(10, 'كلمة المرور 10 أحرف على الأقل'),
    confirm: z.string(),
  })
  .refine((v) => v.password === v.confirm, {
    message: 'كلمتا المرور غير متطابقتين',
    path: ['confirm'],
  });

export function parseNewPassword(fd: FormData) {
  return newPasswordSchema.safeParse({
    password: String(fd.get('password') ?? ''),
    confirm: String(fd.get('confirm') ?? ''),
  });
}

// لا نتبع إلا مسارًا داخل اللوحة بعد رابط البريد، حتى لا يُستغل الرابط في التحويل إلى موقع آخر.
export function safeNext(next: string | null | undefined, fallback = '/questions'): string {
  if (!next || !next.startsWith('/') || next.startsWith('//') || next.includes('\\')) return fallback;
  return next;
}

// عنوان اللوحة كما وصل إليه الزائر (Vercel يمرر المضيف والبروتوكول)، ليفتح رابط البريد عليه لا على localhost.
export function originFrom(headers: { get(name: string): string | null }): string {
  const host = headers.get('x-forwarded-host') ?? headers.get('host') ?? 'localhost:3000';
  const proto = headers.get('x-forwarded-proto') ?? (host.startsWith('localhost') ? 'http' : 'https');
  return `${proto.split(',')[0].trim()}://${host.split(',')[0].trim()}`;
}
