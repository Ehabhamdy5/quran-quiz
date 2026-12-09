import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { PasswordForm } from './PasswordForm';

export default async function PasswordPage() {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) redirect('/login');
  return (
    <main className="mx-auto mt-24 max-w-sm space-y-4 rounded border bg-brand-paper p-6">
      <h1 className="text-xl font-bold">تغيير كلمة المرور</h1>
      <p className="text-sm text-gray-600" dir="ltr">
        {user.email}
      </p>
      <PasswordForm />
    </main>
  );
}
