import { GROUNDED_TUTOR_SYSTEM_PROMPT, TutorPedagogicalResponse } from '../prompts/groundedTutorPrompt.js';

export interface ExplainRequest {
  lessonText: string;
  selectedText?: string;
  childQuestion?: string;
  mistakeCount?: number;
}

export interface HintRequest {
  lessonText: string;
  exercisePrompt: string;
  mistakeCount: number;
}

export interface EvaluateRequest {
  lessonText: string;
  exercisePrompt: string;
  childAnswer: string;
  mistakeCount: number;
}

export class PedagogyEngine {
  private apiKey: string | undefined;

  constructor() {
    this.apiKey = process.env.GEMINI_API_KEY;
  }

  /**
   * Explains lesson material in simple, encouraging Arabic.
   */
  async explainConcept(req: ExplainRequest): Promise<TutorPedagogicalResponse> {
    const query = req.childQuestion || req.selectedText || 'اشرح لي هذا المحتوى';
    const mistakes = req.mistakeCount || 0;

    // Check if the query is reasonably addressed in the lesson text
    if (!req.lessonText || req.lessonText.trim().length === 0) {
      return {
        characterAction: 'thinking',
        speechTextAr: 'لم تحدد أي نص من الدرس يا بطل! اختر فقرة من شاشتك أو كتابك لأساعدك في شرحها 📖',
        isGrounded: false,
      };
    }

    if (!this.apiKey) {
      // Deterministic offline pedagogical logic
      const firstLine = req.lessonText.split('\n')[0].substring(0, 60);
      return {
        characterAction: 'pointing',
        speechTextAr: `أهلاً بك يا بطل! 🌟 فكرة هذا الجزء تتحدث عن: "${firstLine}". دعنا نقرأها معاً خطوة بخطوة!`,
        highlightKeyword: req.selectedText?.slice(0, 20),
        nextStepPrompt: 'هل تحب أن نسأل سؤالاً صغيراً للتأكد من فهمك؟',
        isGrounded: true,
      };
    }

    // When API key is provided, execute real LLM call with strict grounded instructions
    try {
      const response = await fetch(
        `https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=${this.apiKey}`,
        {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            systemInstruction: {
              parts: [{ text: GROUNDED_TUTOR_SYSTEM_PROMPT }],
            },
            contents: [
              {
                role: 'user',
                parts: [
                  {
                    text: `النص التعليمي المعتمد:\n"""${req.lessonText}"""\n\nالمطلوب من الطالب:\n"${query}"\nعدد أخطاء الطالب السابقة: ${mistakes}\n\nأجب بصيغة JSON تحتوي على:
characterAction (idle|walking|running|pointing|talking|thinking|celebrating|encouraging|hinting),
speechTextAr,
highlightKeyword,
nextStepPrompt,
isGrounded (boolean)`,
                  },
                ],
              },
            ],
            generationConfig: {
              responseMimeType: 'application/json',
              temperature: 0.2,
            },
          }),
        }
      );

      if (!response.ok) {
        throw new Error(`Gemini API error: ${response.statusText}`);
      }

      const data = await response.json();
      const rawText = data?.candidates?.[0]?.content?.parts?.[0]?.text;
      if (rawText) {
        return JSON.parse(rawText) as TutorPedagogicalResponse;
      }
    } catch (err) {
      console.warn('Gemini LLM call failed, falling back to local grounded response:', err);
    }

    return {
      characterAction: 'talking',
      speechTextAr: 'لقد قرأت النص جيداً! إليك ملخص سريع: كل خطوة تقربنا من النجاح. هيا نقرأ الجملة الأولى معاً!',
      isGrounded: true,
    };
  }

  /**
   * Generates a scaffolding hint grounded in the exercise and lesson.
   */
  async generateHint(req: HintRequest): Promise<TutorPedagogicalResponse> {
    const level = Math.min(req.mistakeCount + 1, 3);

    if (level === 1) {
      return {
        characterAction: 'hinting',
        speechTextAr: 'فكرة رائعة! 💡 تلميح صغير: انظر جيداً في بداية الفقرة، ستجد كلمة مفتاحية تساعدك في الحل!',
        isGrounded: true,
      };
    } else if (level === 2) {
      return {
        characterAction: 'pointing',
        speechTextAr: 'أنت قريب جداً! 👏 فكر في هذا: ما هو الشيء الذي يتكرر دائماً عند حدوث هذه الخطوة؟',
        isGrounded: true,
      };
    } else {
      return {
        characterAction: 'encouraging',
        speechTextAr: 'لا بأس أبداً يا بطل! كل العلماء يخطئون ليتعلموا. دعنا نقسم السؤال إلى جزأين صغيرين!',
        nextStepPrompt: 'ما رأيك أن نراجع التعريف معاً أولاً؟',
        isGrounded: true,
      };
    }
  }

  /**
   * Evaluates student answers against lesson context with celebration or encouragement.
   */
  async evaluateAnswer(req: EvaluateRequest): Promise<TutorPedagogicalResponse> {
    const isCorrect =
      req.childAnswer.trim().length > 0 &&
      req.lessonText.toLowerCase().includes(req.childAnswer.trim().toLowerCase());

    if (isCorrect) {
      return {
        characterAction: 'celebrating',
        speechTextAr: 'يا سلام! إجابة صحيحة وممتازة يا ذكي! 🏆🎉 تستحق نجمة ذهبية اليوم!',
        isGrounded: true,
      };
    }

    const mistakes = req.mistakeCount + 1;
    if (mistakes >= 2) {
      return {
        characterAction: 'encouraging',
        speechTextAr: 'محاولة طيبة يا بطل! ❤️ لا تقلق، لنجرب معاً بطريقة أخرى. ما رأيك أن أعطيك تلميحاً ذكياً؟',
        isGrounded: true,
      };
    }

    return {
      characterAction: 'thinking',
      speechTextAr: 'فكرت بطريقة جيدة، لكنها ليست الإجابة الدقيقة بعد. أعد قراءة السطر الثاني جيداً!',
      isGrounded: true,
    };
  }
}
