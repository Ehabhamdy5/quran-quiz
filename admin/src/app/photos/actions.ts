'use server';

import { revalidatePath } from 'next/cache';
import { createClient } from '@/lib/supabase/server';

export type PhotoState = { error?: string } | null;

export async function reviewPhoto(playerId: string, approve: boolean): Promise<PhotoState> {
  const supabase = await createClient();
  const { error } = await supabase.rpc('review_player_photo', { p_player: playerId, p_approve: approve });
  if (error) return { error: error.message };
  revalidatePath('/photos');
  return null;
}
