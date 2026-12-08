import assert from 'node:assert/strict';
import test from 'node:test';
import { PedagogyEngine, type TutorModel } from './pedagogyEngine.js';
import { tutorRequestSchema } from './tutorContract.js';

const lesson = 'تسخن الشمس الماء فيتبخر ويصعد بخار الماء إلى السماء.';

function modelReturning(response: Record<string, unknown>): TutorModel {
  return {
    async generate() {
      return response;
    },
  };
}

function failingModel(): TutorModel {
  return {
    async generate() {
      throw new Error('provider overloaded');
    },
  };
}

function supportedResponse(
  overrides: Record<string, unknown> = {},
): Record<string, unknown> {
  return {
    speech_text: 'الماء يصعد إلى السماء كبخار.',
    caption_text: 'تسخن الشمس الماء، فيصعد بخار الماء إلى السماء.',
    mascot_animation: 'talking',
    target_element: 'بخار الماء',
    explanation: 'تسخن الشمس الماء، ثم يصعد بخاره.',
    requires_user_action: false,
    is_out_of_scope: false,
    evidence_quote: 'بخار الماء إلى السماء',
    ...overrides,
  };
}

test('returns only the documented response fields and derives hint levels', async () => {
  const engine = new PedagogyEngine(modelReturning(supportedResponse()));
  const request = tutorRequestSchema.parse({
    task: 'hint',
    lesson_text: lesson,
    exercise_prompt: 'ماذا يحدث للماء؟',
    mistake_count: 2,
  });

  const response = await engine.respond(request);
  assert.equal(response.assistance_level, 3);
  assert.deepEqual(Object.keys(response).sort(), [
    'assistance_level',
    'caption_text',
    'explanation',
    'is_out_of_scope',
    'mascot_animation',
    'requires_user_action',
    'speech_text',
    'target_element',
  ]);
});

test('falls back to a grounded reading when the provider is unavailable', async () => {
  const engine = new PedagogyEngine(failingModel());
  const request = tutorRequestSchema.parse({
    task: 'explain',
    lesson_text: lesson,
    selected_text: 'بخار الماء إلى السماء',
  });

  const response = await engine.respond(request);
  assert.equal(response.is_out_of_scope, false);
  assert.equal(response.target_element, 'بخار الماء إلى السماء');
  assert.match(response.speech_text, /المساعد الذكي مشغول/);
  assert.ok(
    response.speech_text.includes('بخار الماء إلى السماء'),
    'the fallback must quote the submitted lesson, not invent facts',
  );
});

test('offline fallback still follows the hint level', async () => {
  const engine = new PedagogyEngine(failingModel());
  const request = tutorRequestSchema.parse({
    task: 'hint',
    lesson_text: lesson,
    exercise_prompt: 'ماذا يحدث للماء؟',
    mistake_count: 3,
  });

  const response = await engine.respond(request);
  assert.equal(response.assistance_level, 4);
  assert.match(response.speech_text, /تلميح من نص الدرس/);
});

test('refuses unsupported output when the evidence quote is not in the lesson', async () => {
  const engine = new PedagogyEngine(
    modelReturning(supportedResponse({ evidence_quote: 'تدور الأرض حول الشمس' })),
  );
  const request = tutorRequestSchema.parse({
    task: 'ask',
    lesson_text: lesson,
    child_question: 'ما لون القمر؟',
  });

  const response = await engine.respond(request);
  assert.equal(response.is_out_of_scope, true);
  assert.match(response.speech_text, /غير متاحة في نص الدرس/);
});

test('escalates assistance on repeated errors and escalates hints to level four', async () => {
  const engine = new PedagogyEngine(modelReturning(supportedResponse()));
  const wrongAnswer = tutorRequestSchema.parse({
    task: 'evaluate',
    lesson_text: lesson,
    exercise_prompt: 'ماذا يحدث للماء؟',
    child_answer: 'لا أعرف',
    mistake_count: 2,
  });
  const repeatedMistake = await engine.respond(wrongAnswer);
  assert.equal(repeatedMistake.assistance_level, 3);

  const repeatedHint = await engine.respond(
    tutorRequestSchema.parse({
      task: 'hint',
      lesson_text: lesson,
      exercise_prompt: 'ماذا يحدث للماء؟',
      mistake_count: 8,
    }),
  );
  assert.equal(repeatedHint.assistance_level, 4);
});

test('retries transient Gemini overload before succeeding', async () => {
  process.env.GEMINI_API_KEY = 'test-key';
  process.env.GEMINI_MODEL = 'test-model';
  const originalFetch = globalThis.fetch;
  const valid = supportedResponse();
  let calls = 0;
  globalThis.fetch = (async () => {
    calls++;
    if (calls < 2) {
      return new Response('overloaded', { status: 503 });
    }
    return new Response(
      JSON.stringify({
        candidates: [
          { content: { parts: [{ text: JSON.stringify(valid) }] } },
        ],
      }),
      { status: 200 },
    );
  }) as typeof fetch;
  try {
    const engine = new PedagogyEngine();
    const request = tutorRequestSchema.parse({
      task: 'explain',
      lesson_text: lesson,
    });
    const response = await engine.respond(request);
    assert.equal(calls, 2);
    assert.equal(response.speech_text, valid.speech_text);
  } finally {
    globalThis.fetch = originalFetch;
    delete process.env.GEMINI_API_KEY;
    delete process.env.GEMINI_MODEL;
  }
});

test('does not retry a non-transient provider error and falls back', async () => {
  process.env.GEMINI_API_KEY = 'test-key';
  process.env.GEMINI_MODEL = 'test-model';
  const originalFetch = globalThis.fetch;
  let calls = 0;
  globalThis.fetch = (async () => {
    calls++;
    return new Response('bad request', { status: 400 });
  }) as typeof fetch;
  try {
    const engine = new PedagogyEngine();
    const request = tutorRequestSchema.parse({
      task: 'explain',
      lesson_text: lesson,
    });
    const response = await engine.respond(request);
    assert.equal(calls, 1, 'a 400 must not be retried');
    assert.match(response.speech_text, /المساعد الذكي مشغول/);
  } finally {
    globalThis.fetch = originalFetch;
    delete process.env.GEMINI_API_KEY;
    delete process.env.GEMINI_MODEL;
  }
});

test('validates task-specific fields and rejects unexpected input properties', () => {
  assert.equal(
    tutorRequestSchema.safeParse({
      task: 'ask',
      lesson_text: lesson,
    }).success,
    false,
  );
  assert.equal(
    tutorRequestSchema.safeParse({
      task: 'evaluate',
      lesson_text: lesson,
      exercise_prompt: 'ماذا يحدث للماء؟',
      child_answer: 'بخار',
      api_key: 'should not be accepted',
    }).success,
    false,
  );
});
