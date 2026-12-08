import { z } from 'zod';

import { GROUNDED_TUTOR_SYSTEM_PROMPT } from '../prompts/groundedTutorPrompt.js';
import {
  tutorModelResponseSchema,
  tutorResponseJsonSchema,
  type TutorModel,
  type TutorModelInput,
  type TutorRequest,
  type TutorResponse,
} from './tutorContract.js';
import {
  createDefaultTutorModel,
  isConfigured,
  providerError,
  transientProviderStatuses,
  type ProviderError,
} from './tutorProviders.js';

export type { TutorModel, TutorModelInput } from './tutorContract.js';

export class TutorServiceUnavailableError extends Error {
  constructor() {
    super('The educational assistant is not configured.');
    this.name = 'TutorServiceUnavailableError';
  }
}

export class GeminiTutorModel implements TutorModel {
  async generate(input: TutorModelInput): Promise<unknown> {
    const apiKey = process.env.GEMINI_API_KEY;
    if (!isConfigured(apiKey)) throw new TutorServiceUnavailableError();

    // Different model endpoints have different overload periods. Trying a
    // second model on the retry noticeably raises the chance of a real AI
    // answer during provider incidents.
    const primaryModel = process.env.GEMINI_MODEL || 'gemini-flash-lite-latest';
    const secondaryModel =
      process.env.GEMINI_FALLBACK_MODEL || 'gemini-3.1-flash-lite';
    const models =
      secondaryModel === primaryModel
        ? [primaryModel]
        : [primaryModel, secondaryModel];
    let lastError: Error = new Error('Tutor provider could not be reached.');

    for (let attempt = 1; attempt <= models.length; attempt++) {
      const model = models[attempt - 1];
      const url = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent`;
      const abortController = new AbortController();
      // A healthy answer arrives in 1-3s. A longer wait is almost always a
      // stalled connection; give up quickly so the grounded fallback can
      // answer instead of keeping the child waiting half a minute.
      const timeout = setTimeout(() => abortController.abort(), 8000);
      try {
        const response = await fetch(url, {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': apiKey,
          },
          body: JSON.stringify({
            systemInstruction: {
              parts: [{ text: GROUNDED_TUTOR_SYSTEM_PROMPT }],
            },
            contents: [
              {
                role: 'user',
                parts: [{ text: JSON.stringify(input) }],
              },
            ],
            generationConfig: {
              responseMimeType: 'application/json',
              responseSchema: tutorResponseJsonSchema,
              temperature: 0.1,
            },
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
          !('candidates' in data) ||
          !Array.isArray(data.candidates)
        ) {
          throw providerError('Tutor provider returned an invalid response.', 400);
        }

        const candidate = data.candidates[0];
        if (
          typeof candidate !== 'object' ||
          candidate === null ||
          !('content' in candidate)
        ) {
          throw providerError('Tutor provider returned no answer.', 400);
        }
        const content = candidate.content;
        if (
          typeof content !== 'object' ||
          content === null ||
          !('parts' in content) ||
          !Array.isArray(content.parts)
        ) {
          throw providerError('Tutor provider returned no answer.', 400);
        }
        const firstPart = content.parts[0];
        if (
          typeof firstPart !== 'object' ||
          firstPart === null ||
          !('text' in firstPart) ||
          typeof firstPart.text !== 'string'
        ) {
          throw providerError('Tutor provider returned no answer.', 400);
        }
        return JSON.parse(firstPart.text) as unknown;
      } catch (error) {
        lastError = error instanceof Error ? error : new Error(String(error));
        const status = (lastError as ProviderError).status;
        const retryable =
          status === undefined || transientProviderStatuses.has(status);
        if (!retryable || attempt === models.length) throw lastError;
      } finally {
        clearTimeout(timeout);
      }
      // Short, increasing backoff before the next attempt.
      await new Promise((resolve) => setTimeout(resolve, attempt * 300));
    }
    throw lastError;
  }
}

const refusal = 'هذه المعلومة غير متاحة في نص الدرس المرسل. اسأل معلّمك عنها.';

function normalizeForMatch(value: string): string {
  return value
    .normalize('NFKC')
    .replace(/[\u064B-\u065F\u0670]/g, '')
    .replace(/[إأآٱ]/g, 'ا')
    .replace(/ى/g, 'ي')
    .replace(/\s+/g, ' ')
    .trim()
    .toLowerCase();
}

function getAssistanceLevel(input: TutorRequest): number {
  if (input.task === 'explain' || input.task === 'ask') return 3;
  if (input.task === 'hint') return Math.min(input.mistake_count + 1, 4);
  return Math.min(input.mistake_count + 1, 3);
}

function outOfScopeResponse(level: number): TutorResponse {
  return {
    speech_text: refusal,
    caption_text: refusal,
    mascot_animation: 'encouraging',
    assistance_level: level,
    target_element: null,
    explanation: refusal,
    requires_user_action: true,
    is_out_of_scope: true,
  };
}

/**
 * Used only when the AI provider is unavailable. It never invents facts: every
 * word of the answer comes from the submitted lesson text, so the child still
 * gets a useful, grounded reading while Gemini recovers.
 */
function groundedOfflineResponse(
  input: TutorRequest,
  selectedText: string | undefined,
  level: number,
): TutorResponse {
  const lesson = input.lesson_text.trim();
  const firstSentence = lesson.split(/(?<=[.!?؟])\s+/)[0] ?? lesson;
  const quote = (selectedText || firstSentence || lesson).trim();
  const shortQuote =
    quote.length > 180 ? `${quote.slice(0, 177).trimEnd()}…` : quote;

  const lead: Record<TutorRequest['task'], string> = {
    explain: 'المساعد الذكي مشغول لحظياً. خليني أقرأ معاك من نص الدرس:',
    ask: 'ما قدرتش أجيب من المساعد الذكي دلوقتي. أهم جزء في الدرس:',
    hint: 'تلميح من نص الدرس:',
    evaluate: 'المساعد الذكي مشغول دلوقتي. راجع إجابتك مع النص:',
  };
  const speech = `${lead[input.task]} «${shortQuote}»`;

  return {
    speech_text: speech,
    caption_text: speech,
    mascot_animation: 'encouraging',
    assistance_level: level,
    target_element: selectedText ?? null,
    explanation: `النص بيقول: «${shortQuote}». جرّب تاني بعد قليل عشان تاخد إجابة من المساعد الذكي.`,
    requires_user_action: true,
    is_out_of_scope: false,
  };
}

export class PedagogyEngine {
  constructor(
    private readonly model: TutorModel = createDefaultTutorModel(
      () => new GeminiTutorModel(),
    ),
  ) {}

  async respond(input: TutorRequest): Promise<TutorResponse> {
    const level = getAssistanceLevel(input);
    const lesson = input.lesson_text.trim();
    if (!lesson) return outOfScopeResponse(level);

    const normalizedLesson = normalizeForMatch(lesson);
    const selectedText =
      input.selected_text &&
      normalizedLesson.includes(normalizeForMatch(input.selected_text))
        ? input.selected_text
        : undefined;

    let result: z.infer<typeof tutorModelResponseSchema>;
    try {
      const generated = await this.model.generate({
        ...input,
        lesson_text: lesson,
        selected_text: selectedText,
        assistance_level: level,
      });
      const parsed = tutorModelResponseSchema.safeParse(generated);
      if (!parsed.success) {
        const fields = parsed.error.issues
          .map((issue) => issue.path.join('.') || 'response')
          .join(', ');
        throw new Error(`Tutor provider returned invalid fields: ${fields}.`);
      }
      result = parsed.data;
    } catch (error) {
      // The child should never see a blank bubble just because a third-party
      // model is overloaded. Fall back to a reading strictly grounded in the
      // lesson the app already sent us.
      console.warn(
        `Tutor provider unavailable, using grounded offline answer: ${
          error instanceof Error ? error.message : String(error)
        }`,
      );
      return groundedOfflineResponse(input, selectedText, level);
    }

    if (
      result.is_out_of_scope ||
      !result.evidence_quote.trim() ||
      !normalizedLesson.includes(normalizeForMatch(result.evidence_quote))
    ) {
      return outOfScopeResponse(level);
    }

    const target = result.target_element?.trim();
    const targetIsInLesson =
      target !== undefined &&
      target.length > 0 &&
      normalizedLesson.includes(normalizeForMatch(target));

    return {
      speech_text: result.speech_text,
      caption_text: result.caption_text,
      mascot_animation: result.mascot_animation,
      assistance_level:
        input.task === 'evaluate' && result.mascot_animation === 'celebrating'
          ? 0
          : level,
      target_element: targetIsInLesson ? target : selectedText ?? null,
      explanation: result.explanation,
      requires_user_action: result.requires_user_action,
      is_out_of_scope: false,
    };
  }
}
