'use server';

import { revalidatePath } from 'next/cache';
import { createClient } from '@/lib/supabase/server';

export async function setHidden(playerId: string, hidden: boolean) {
  const supabase = await createClient();
  const { error } = await supabase.rpc('set_player_hidden', { p_player: playerId, p_hidden: hidden });
  if (error) throw new Error(error.message);
  revalidatePath('/players');
}
