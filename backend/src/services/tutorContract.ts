import { z } from 'zod';

export const tutorRequestSchema = z
  .object({
    task: z.enum(['explain', 'ask', 'hint', 'evaluate']),
    lesson_text: z.string().max(12000),
    selected_text: z.string().max(4000).optional(),
    child_question: z.string().max(1000).optional(),
    exercise_prompt: z.string().max(1000).optional(),
    child_answer: z.string().max(2000).optional(),
    mistake_count: z.number().int().min(0).max(20).default(0),
    learning_level: z.number().int().min(0).max(4).default(2),
  })
  .strict()
  .superRefine((request, context) => {
    const required =
      request.task === 'ask'
        ? request.child_question
        : request.task === 'hint' || request.task === 'evaluate'
          ? request.exercise_prompt
          : undefined;
    if (request.task !== 'explain' && !required?.trim()) {
      context.addIssue({
        code: z.ZodIssueCode.custom,
        message: `${request.task} requires its question or exercise prompt`,
      });
    }
    if (request.task === 'evaluate' && !request.child_answer?.trim()) {
      context.addIssue({
        code: z.ZodIssueCode.custom,
        message: 'evaluate requires a child answer',
      });
    }
  });

export type TutorRequest = z.infer<typeof tutorRequestSchema>;

export interface TutorModelInput {
  task: TutorRequest['task'];
  lesson_text: string;
  selected_text?: string;
  child_question?: string;
  exercise_prompt?: string;
  child_answer?: string;
  mistake_count: number;
  learning_level: number;
  assistance_level: number;
}

export interface TutorModel {
  generate(input: TutorModelInput): Promise<unknown>;
}

export const mascotAnimations = [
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
] as const;

export const tutorResponseJsonSchema = {
  type: 'OBJECT',
  properties: {
    speech_text: { type: 'STRING' },
    caption_text: { type: 'STRING' },
    mascot_animation: { type: 'STRING', enum: mascotAnimations },
    target_element: { type: 'STRING' },
    explanation: { type: 'STRING' },
    requires_user_action: { type: 'BOOLEAN' },
    is_out_of_scope: { type: 'BOOLEAN' },
    evidence_quote: { type: 'STRING' },
  },
  required: [
    'speech_text',
    'caption_text',
    'mascot_animation',
    'target_element',
    'explanation',
    'requires_user_action',
    'is_out_of_scope',
    'evidence_quote',
  ],
};

export const tutorModelResponseSchema = z
  .object({
    speech_text: z.string().min(1).max(500),
    caption_text: z.string().min(1).max(1200),
    mascot_animation: z.enum(mascotAnimations),
    target_element: z.string().max(400),
    explanation: z.string().max(2000),
    requires_user_action: z.boolean(),
    is_out_of_scope: z.boolean(),
    evidence_quote: z.string().max(600),
  })
  .strict();

export type TutorResponse = Omit<
  z.infer<typeof tutorModelResponseSchema>,
  'evidence_quote' | 'target_element'
> & {
  assistance_level: number;
  // The public API uses null when no lesson text can be targeted; the model
  // schema requires a string so the prompt stays unambiguous.
  target_element: string | null;
};
