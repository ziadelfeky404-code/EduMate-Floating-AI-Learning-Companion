import test from 'node:test';
import assert from 'node:assert/strict';
import { PedagogyEngine } from './pedagogyEngine.js';

test('PedagogyEngine returns polite grounded refusal when lesson text is empty', async () => {
  const engine = new PedagogyEngine();
  const res = await engine.explainConcept({
    lessonText: '',
    childQuestion: 'من بنى الأهرامات؟',
  });

  assert.equal(res.isGrounded, false);
  assert.equal(res.characterAction, 'thinking');
  assert.match(res.speechTextAr, /لم تحدد أي نص/);
});

test('PedagogyEngine explains grounded concept with pointing action', async () => {
  const engine = new PedagogyEngine();
  const res = await engine.explainConcept({
    lessonText: 'تدور الأرض حول الشمس في مدار بيضاوي، وتستغرق دورة كاملة سنة كاملة.',
    childQuestion: 'ماذا تفعل الأرض؟',
  });

  assert.equal(res.isGrounded, true);
  assert.equal(res.characterAction, 'pointing');
  assert.match(res.speechTextAr, /تدور الأرض حول الشمس/);
});

test('PedagogyEngine delivers progressive hints based on mistake count', async () => {
  const engine = new PedagogyEngine();

  // Mistake 0 -> Hint level 1
  const hint1 = await engine.generateHint({
    lessonText: 'تتنفس الأسماك بواسطة الخياشيم.',
    exercisePrompt: 'كيف تتنفس الأسماك؟',
    mistakeCount: 0,
  });
  assert.equal(hint1.characterAction, 'hinting');

  // Mistake 2 -> Hint level 3 (encouragement)
  const hint3 = await engine.generateHint({
    lessonText: 'تتنفس الأسماك بواسطة الخياشيم.',
    exercisePrompt: 'كيف تتنفس الأسماك؟',
    mistakeCount: 2,
  });
  assert.equal(hint3.characterAction, 'encouraging');
});

test('PedagogyEngine celebrates correct answer and encourages on mistakes', async () => {
  const engine = new PedagogyEngine();

  // Correct Answer
  const correct = await engine.evaluateAnswer({
    lessonText: 'عاصمة مصر هي القاهرة.',
    exercisePrompt: 'ما هي عاصمة مصر؟',
    childAnswer: 'القاهرة',
    mistakeCount: 0,
  });
  assert.equal(correct.characterAction, 'celebrating');

  // Wrong Answer
  const wrong = await engine.evaluateAnswer({
    lessonText: 'عاصمة مصر هي القاهرة.',
    exercisePrompt: 'ما هي عاصمة مصر؟',
    childAnswer: 'الإسكندرية',
    mistakeCount: 1,
  });
  assert.equal(wrong.characterAction, 'encouraging');
});
