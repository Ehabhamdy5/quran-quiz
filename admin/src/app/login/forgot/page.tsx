import Link from 'next/link';
import { ForgotForm } from './ForgotForm';

export default async function ForgotPage({ searchParams }: { searchParams: Promise<{ expired?: string }> }) {
  const { expired } = await searchParams;
  return (
    <main className="mx-auto mt-24 max-w-sm space-y-4 rounded border bg-brand-paper p-6">
      <h1 className="text-xl font-bold">نسيت كلمة المرور</h1>
      {expired && (
        <p className="rounded border border-amber-300 bg-amber-50 p-3 text-sm text-amber-900">
          الرابط انتهت صلاحيته أو فُتح في متصفح آخر. اطلب رابطًا جديدًا وافتحه في هذا المتصفح نفسه.
        </p>
      )}
      <p className="text-sm text-gray-600">اكتب بريدك في الفريق، وسنرسل إليه رابطًا تعيّن منه كلمة مرور جديدة.</p>
      <ForgotForm />
      <Link href="/login" className="block text-center text-sm text-brand-deep hover:underline">
        العودة إلى الدخول
      </Link>
    </main>
  );
}
