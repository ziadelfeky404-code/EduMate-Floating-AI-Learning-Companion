import {
  GROUNDED_TUTOR_SYSTEM_PROMPT,
} from '../prompts/groundedTutorPrompt.js';
import { tutorResponseJsonSchema } from './tutorContract.js';
import type { TutorModel, TutorModelInput } from './tutorContract.js';

// 408/429/500/502/503/504 are transport or provider-side conditions where a
// retry or another provider is likely to succeed. 400/401/403 are permanent.
export const transientProviderStatuses = new Set([
  408, 429, 500, 502, 503, 504,
]);

export type ProviderError = Error & { status?: number };

export function providerError(message: string, status?: number): ProviderError {
  return Object.assign(
    new Error(message),
    status === undefined ? {} : { status },
  );
}

function isTransient(error: unknown): boolean {
  const status = (error as ProviderError)?.status;
  return status === undefined || transientProviderStatuses.has(status);
}

/** Treat example-file placeholders as "not configured". */
export function isConfigured(value: string | undefined): value is string {
  return !!value && value.trim().length > 0 && !value.startsWith('REPLACE_WITH');
}

/** Gemini's schema uses uppercase types; OpenAI-compatible APIs use lowercase. */
function toOpenAiSchema(
  schema: Record<string, unknown>,
): Record<string, unknown> {
  const result: Record<string, unknown> = {};
  for (const [key, value] of Object.entries(schema)) {
    if (key === 'type' && typeof value === 'string') {
      result[key] = value.toLowerCase();
    } else if (key === 'properties' && typeof value === 'object' && value !== null) {
      result[key] = Object.fromEntries(
        Object.entries(value).map(([name, child]) => [
          name,
          toOpenAiSchema(child as Record<string, unknown>),
        ]),
      );
    } else {
      result[key] = value;
    }
  }
  return result;
}

export const groqResponseSchema: Record<string, unknown> = {
  ...toOpenAiSchema(tutorResponseJsonSchema),
  additionalProperties: false,
};

export interface OpenAiCompatibleOptions {
  baseUrl: string;
  apiKey: string;
  model: string;
  /** Groq supports guaranteed strict schemas; other routers only json_object. */
  strictSchema?: boolean;
  timeoutMs?: number;
  extraHeaders?: Record<string, string>;
}

/**
 * Talks to any OpenAI-compatible chat-completions endpoint. Groq and
 * OpenRouter both expose one, so the same client covers both free providers.
 */
export class OpenAiCompatibleTutorModel implements TutorModel {
  constructor(private readonly options: OpenAiCompatibleOptions) {}

  async generate(input: TutorModelInput): Promise<unknown> {
    const { baseUrl, apiKey, model, strictSchema = true } = this.options;
    const url = `${baseUrl.replace(/\/$/, '')}/chat/completions`;
    const abortController = new AbortController();
    const timeout = setTimeout(
      () => abortController.abort(),
      this.options.timeoutMs ?? 8000,
    );

    try {
      const response = await fetch(url, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${apiKey}`,
          ...this.options.extraHeaders,
        },
        body: JSON.stringify({
          model,
          temperature: 0.1,
          max_tokens: 700,
          messages: [
            { role: 'system', content: GROUNDED_TUTOR_SYSTEM_PROMPT },
            { role: 'user', content: JSON.stringify(input) },
          ],
          response_format: strictSchema
            ? {
                type: 'json_schema',
                json_schema: {
                  name: 'tutor_answer',
                  strict: true,
                  schema: groqResponseSchema,
                },
              }
            : { type: 'json_object' },
        }),
        signal: abortController.signal,
      });

      if (!response.ok) {
        throw providerError(
          `Tutor provider returned HTTP ${response.status}.`,
          response.status,
        );
      }

      const data: unknown = await response.json();
      if (
        typeof data !== 'object' ||
        data === null ||
        !('choices' in data) ||
        !Array.isArray(data.choices)
      ) {
        throw providerError('Tutor provider returned an invalid response.', 400);
      }
      const first = data.choices[0];
      if (
        typeof first !== 'object' ||
        first === null ||
        !('message' in first) ||
        typeof first.message !== 'object' ||
        first.message === null ||
        !('content' in first.message) ||
        typeof first.message.content !== 'string'
      ) {
        throw providerError('Tutor provider returned no answer.', 400);
      }
      return JSON.parse(first.message.content) as unknown;
    } finally {
      clearTimeout(timeout);
    }
  }
}

/** Tries providers in order; transient failures move on to the next one. */
export class FallbackTutorModel implements TutorModel {
  constructor(private readonly models: TutorModel[]) {}

  async generate(input: TutorModelInput): Promise<unknown> {
    let lastError: Error = new Error('No tutor provider is configured.');
    for (let index = 0; index < this.models.length; index++) {
      try {
        return await this.models[index].generate(input);
      } catch (error) {
        lastError = error instanceof Error ? error : new Error(String(error));
        if (!isTransient(lastError) || index === this.models.length - 1) {
          throw lastError;
        }
        // Honour retry-after briefly so a rate-limited provider can recover.
        await new Promise((resolve) => setTimeout(resolve, 250));
      }
    }
    throw lastError;
  }
}

/**
 * Provider order is configuration-driven. Groq is preferred because it is a
 * permanent no-credit-card free tier, very fast, and guarantees strict JSON;
 * Gemini and OpenRouter remain as fallbacks so an overload never blanks the
 * child's answer.
 */
export function createDefaultTutorModel(
  geminiModelFactory?: () => TutorModel,
): TutorModel {
  const models: TutorModel[] = [];

  const groqKey = process.env.GROQ_API_KEY;
  if (isConfigured(groqKey)) {
    models.push(
      new OpenAiCompatibleTutorModel({
        baseUrl:
          process.env.GROQ_BASE_URL || 'https://api.groq.com/openai/v1',
        apiKey: groqKey,
        model: process.env.GROQ_MODEL || 'qwen/qwen3.8-27b',
        strictSchema: true,
      }),
    );
  }

  const openRouterKey = process.env.OPENROUTER_API_KEY;
  if (isConfigured(openRouterKey)) {
    models.push(
      new OpenAiCompatibleTutorModel({
        baseUrl:
          process.env.OPENROUTER_BASE_URL || 'https://openrouter.ai/api/v1',
        apiKey: openRouterKey,
        model: process.env.OPENROUTER_MODEL || 'openrouter/free',
        strictSchema: false,
        extraHeaders: {
          'HTTP-Referer': process.env.APP_ORIGIN || 'http://localhost:3001',
          'X-Title': 'EduMate',
        },
      }),
    );
  }

  const geminiKey = process.env.GEMINI_API_KEY;
  if (isConfigured(geminiKey) && geminiModelFactory) {
    models.push(geminiModelFactory());
  }

  if (models.length === 0) {
    // Let PedagogyEngine handle the unavailable case with its grounded reading.
    return {
      async generate() {
        throw new Error('No tutor AI provider is configured.');
      },
    };
  }
  return models.length === 1 ? models[0] : new FallbackTutorModel(models);
}
