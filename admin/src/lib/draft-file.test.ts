import { describe, it, expect } from 'vitest';
import { answerVideosOf, parseDraftFile } from './draft-file';

const valid = {
  request: { surah: 112, fromAyah: 1, toAyah: 2, categoryId: 2, difficulty: 'beginner', count: 1 },
  questions: [
    {
      type: 'true_false',
      prompt: 'سؤال',
      options: [],
      correct_option: null,
      correct_bool: true,
      benefit: 'فائدة',
      source: 'saadi',
      surah: 112,
      ayah: 1,
      evidence: 'اقتباس',
    },
  ],
};

describe('parseDraftFile', () => {
  it('reads the request and the proposed questions', () => {
    const { request, proposal } = parseDraftFile(valid);
    expect(request.surah).toBe(112);
    expect(proposal.questions).toHaveLength(1);
  });

  it('explains what is wrong with a malformed file', () => {
    expect(() => parseDraftFile({ ...valid, request: { ...valid.request, toAyah: 9 } })).toThrow('اختر من آية إلى خمس آيات');
    expect(() => parseDraftFile({ request: valid.request, questions: [{ prompt: 'ناقص' }] })).toThrow('صيغة الأسئلة غير صحيحة');
  });
});

describe('answerVideosOf', () => {
  it('reads an optional answer video per question, keyed by prompt', () => {
    const v = answerVideosOf({
      questions: [
        { prompt: ' سؤال ', video: { url: 'https://www.youtube.com/watch?v=b7MEB7iOSfI', alt: 'الحلقة 1' } },
        { prompt: 'بلا فيديو' },
      ],
    });
    expect(v.size).toBe(1);
    expect(v.get('سؤال')).toEqual({ url: 'https://www.youtube.com/watch?v=b7MEB7iOSfI', alt: 'الحلقة 1' });
  });

  it('keeps an optional start second and rejects a bad one', () => {
    const ok = answerVideosOf({ questions: [{ prompt: 'س', video: { url: 'https://youtu.be/b7MEB7iOSfI', alt: 'و', start: 10 } }] });
    expect(ok.get('س')?.start).toBe(10);
    expect(() =>
      answerVideosOf({ questions: [{ prompt: 'س', video: { url: 'https://youtu.be/b7MEB7iOSfI', alt: 'و', start: -1 } }] }),
    ).toThrow();
  });

  it('rejects a bad link or a missing description', () => {
    expect(() => answerVideosOf({ questions: [{ prompt: 'س', video: { url: 'https://example.com/x', alt: 'و' } }] })).toThrow();
    expect(() => answerVideosOf({ questions: [{ prompt: 'س', video: { url: 'https://youtu.be/b7MEB7iOSfI', alt: ' ' } }] })).toThrow();
  });
});
