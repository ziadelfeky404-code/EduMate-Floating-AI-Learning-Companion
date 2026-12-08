import assert from 'node:assert/strict';
import test from 'node:test';

import {
  GeminiTutorModel,
  PedagogyEngine,
  type TutorModel,
} from './pedagogyEngine.js';
import {
  createDefaultTutorModel,
  groqResponseSchema,
  OpenAiCompatibleTutorModel,
} from './tutorProviders.js';
import { tutorRequestSchema } from './tutorContract.js';

const lesson = 'تسخن الشمس الماء فيتبخر ويصعد بخار الماء إلى السماء.';

function supportedResponse(): Record<string, unknown> {
  return {
    speech_text: 'الماء يصعد إلى السماء كبخار.',
    caption_text: 'تسخن الشمس الماء، فيصعد بخار الماء إلى السماء.',
    mascot_animation: 'talking',
    target_element: 'بخار الماء',
    explanation: 'تسخن الشمس الماء، ثم يصعد بخاره.',
    requires_user_action: false,
    is_out_of_scope: false,
    evidence_quote: 'بخار الماء إلى السماء',
  };
}

function request() {
  return tutorRequestSchema.parse({ task: 'explain', lesson_text: lesson });
}

test('Groq schema is OpenAI-compatible with strict required fields', () => {
  assert.equal(groqResponseSchema.type, 'object');
  assert.equal(groqResponseSchema.additionalProperties, false);
  const schema = groqResponseSchema.properties as Record<
    string,
    Record<string, unknown>
  >;
  assert.equal(schema.speech_text.type, 'string');
  assert.equal(schema.requires_user_action.type, 'boolean');
  assert.deepEqual(schema.mascot_animation.enum, [
    'idle',
    'walking',
    'running',
    'thinking',
    'pointing_left',
    'pointing_right',
    'talking',
    'celebrating',
    'encouraging',
    'sleeping',
  ]);
});

test('OpenAI-compatible model posts strict json_schema and reads the answer', async () => {
  const originalFetch = globalThis.fetch;
  let body: Record<string, unknown> | undefined;
  globalThis.fetch = (async (_url: unknown, init?: RequestInit) => {
    body = JSON.parse(String(init?.body)) as Record<string, unknown>;
    return new Response(
      JSON.stringify({
        choices: [{ message: { content: JSON.stringify(supportedResponse()) } }],
      }),
      { status: 200 },
    );
  }) as typeof fetch;
  try {
    const model = new OpenAiCompatibleTutorModel({
      baseUrl: 'https://api.groq.com/openai/v1',
      apiKey: 'test-key',
      model: 'qwen/qwen3.8-27b',
    });
    const result = (await model.generate({
      task: 'explain',
      lesson_text: lesson,
      mistake_count: 0,
      learning_level: 2,
      assistance_level: 3,
    })) as Record<string, unknown>;
    assert.equal(result.speech_text, 'الماء يصعد إلى السماء كبخار.');
    const format = body?.response_format as Record<string, unknown>;
    assert.equal(format.type, 'json_schema');
    const jsonSchema = format.json_schema as Record<string, unknown>;
    assert.equal(jsonSchema.strict, true);
  } finally {
    globalThis.fetch = originalFetch;
  }
});

test('Groq 429 falls back to Gemini automatically', async () => {
  process.env.GROQ_API_KEY = 'groq-test-key';
  process.env.GEMINI_API_KEY = 'gemini-test-key';
  const originalFetch = globalThis.fetch;
  const urls: string[] = [];
  globalThis.fetch = (async (url: unknown) => {
    const href = String(url);
    urls.push(href);
    if (href.includes('groq')) {
      return new Response('rate limited', { status: 429 });
    }
    return new Response(
      JSON.stringify({
        candidates: [
          { content: { parts: [{ text: JSON.stringify(supportedResponse()) }] } },
        ],
      }),
      { status: 200 },
    );
  }) as typeof fetch;

  try {
    const engine = new PedagogyEngine(
      createDefaultTutorModel(() => new GeminiTutorModel()),
    );
    const response = await engine.respond(request());
    assert.equal(urls.length, 2, 'Groq then Gemini');
    assert.match(urls[0], /groq/);
    assert.match(urls[1], /generativelanguage/);
    assert.equal(response.speech_text, 'الماء يصعد إلى السماء كبخار.');
  } finally {
    globalThis.fetch = originalFetch;
    delete process.env.GROQ_API_KEY;
    delete process.env.GEMINI_API_KEY;
  }
});

test('a non-transient Groq error does not try the next provider', async () => {
  process.env.GROQ_API_KEY = 'groq-test-key';
  process.env.GEMINI_API_KEY = 'gemini-test-key';
  const originalFetch = globalThis.fetch;
  let geminiCalls = 0;
  globalThis.fetch = (async (url: unknown) => {
    if (String(url).includes('groq')) {
      return new Response('bad request', { status: 400 });
    }
    geminiCalls++;
    return new Response('{}', { status: 200 });
  }) as typeof fetch;
  try {
    const gemini: TutorModel = {
      async generate() {
        geminiCalls++;
        return supportedResponse();
      },
    };
    const engine = new PedagogyEngine(createDefaultTutorModel(() => gemini));
    const response = await engine.respond(request());
    assert.equal(geminiCalls, 0);
    assert.match(response.speech_text, /المساعد الذكي مشغول/);
  } finally {
    globalThis.fetch = originalFetch;
    delete process.env.GROQ_API_KEY;
    delete process.env.GEMINI_API_KEY;
  }
});
