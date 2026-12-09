import { requestSchema, GenerationError, type GenerateRequest } from './generation';
import { proposalSchema, type Proposal } from './generation-schema';
import { parseYouTubeId } from './media';

// ملف مسودات: الطلب نفسه الذي في صفحة التوليد، والأسئلة بصيغة مخرجات Claude نفسها،
// لتمر بالفحص الآلي ذاته قبل الحفظ.
export function parseDraftFile(json: unknown): { request: GenerateRequest; proposal: Proposal } {
  const obj = (json ?? {}) as { request?: unknown; questions?: unknown };
  const request = requestSchema.safeParse(obj.request);
  if (!request.success) throw new GenerationError(request.error.issues.map((i) => i.message).join('، '));
  const proposal = proposalSchema.safeParse({ questions: obj.questions });
  if (!proposal.success) throw new GenerationError('صيغة الأسئلة غير صحيحة');
  return { request: request.data, proposal: proposal.data };
}

export type AnswerVideo = { url: string; alt: string; start?: number };

// فيديو يوتيوب اختياري يظهر بعد الإجابة: "video": { "url": "...", "alt": "...", "start": 10 } في السؤال
// (start اختياري: الثانية التي يبدأ منها).
// المفتاح نص السؤال، ويُرفض الملف كله إن كان الرابط أو وصفه غير صالح.
export function answerVideosOf(json: unknown): Map<string, AnswerVideo> {
  const out = new Map<string, AnswerVideo>();
  const questions = (json as { questions?: unknown })?.questions;
  if (!Array.isArray(questions)) return out;
  for (const q of questions as { prompt?: unknown; video?: { url?: unknown; alt?: unknown; start?: unknown } }[]) {
    if (!q?.video) continue;
    const url = typeof q.video.url === 'string' ? q.video.url.trim() : '';
    const alt = typeof q.video.alt === 'string' ? q.video.alt.trim() : '';
    if (!parseYouTubeId(url) || !url.startsWith('https://')) throw new GenerationError(`رابط فيديو غير صالح: ${url}`);
    if (!alt) throw new GenerationError('وصف الفيديو مطلوب');
    const start = q.video.start;
    if (start !== undefined && (typeof start !== 'number' || !Number.isInteger(start) || start < 0)) {
      throw new GenerationError(`بداية الفيديو بالثواني غير صالحة: ${String(start)}`);
    }
    out.set(String(q.prompt ?? '').trim(), start === undefined ? { url, alt } : { url, alt, start });
  }
  return out;
}
