import type { Metadata } from 'next';
import { Tajawal } from 'next/font/google';
import './globals.css';

const font = Tajawal({ subsets: ['arabic'], weight: ['400', '500', '700'], display: 'swap' });

export const metadata: Metadata = { title: 'لوحة إدارة «اختبر معلوماتك القرآنية»' };

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="ar" dir="rtl">
      <body className={`${font.className} min-h-screen bg-brand-cream text-brand-deep`}>{children}</body>
    </html>
  );
}
