const BASE = process.argv[2] || 'http://localhost:3001/api/v1';

async function post(path, body) {
  const res = await fetch(`${BASE}${path}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json; charset=utf-8' },
    body: JSON.stringify(body),
  });
  const text = await res.text();
  try {
    return { status: res.status, json: JSON.parse(text) };
  } catch {
    return { status: res.status, raw: text };
  }
}

const waterLesson =
  'الماء يتكون من ذرتي هيدروجين وذرة أكسجين. درجة التجمد هي صفر درجة مئوية ودرجة الغليان هي 100 درجة مئوية عند ضغط جوي واحد.';

const tests = [
  {
    name: 'explain (water)',
    body: { task: 'explain', lesson_text: waterLesson, mistake_count: 0, learning_level: 2 },
  },
  {
    name: 'ask (out of scope -> must refuse)',
    body: {
      task: 'ask',
      lesson_text: waterLesson,
      child_question: 'من هو رئيس مصر؟',
      mistake_count: 0,
      learning_level: 2,
    },
  },
  {
    name: 'hint (never reveals answer)',
    body: {
      task: 'hint',
      lesson_text: waterLesson,
      exercise_prompt: 'كم عدد ذرات الأكسجين في جزيء الماء؟',
      mistake_count: 2,
      learning_level: 2,
    },
  },
  {
    name: 'evaluate (correct answer)',
    body: {
      task: 'evaluate',
      lesson_text: waterLesson,
      exercise_prompt: 'كم عدد ذرات الأكسجين في جزيء الماء؟',
      child_answer: 'ذرة أكسجين واحدة',
      mistake_count: 0,
      learning_level: 2,
    },
  },
  {
    name: 'explain (math lesson)',
    body: {
      task: 'explain',
      lesson_text: 'القاعدة: مساحة المستطيل = الطول × العرض. مربع طول ضلعه 5 سم مساحته 25 سم مربع.',
      mistake_count: 0,
      learning_level: 2,
    },
  },
];

(async () => {
  for (const test of tests) {
    const { status, json, raw } = await post('/tutor/respond', test.body);
    console.log(`\n######## ${test.name} :: HTTP ${status}`);
    if (raw) {
      console.log(raw);
      continue;
    }
    console.log(`out_of_scope : ${json.is_out_of_scope}`);
    console.log(`animation    : ${json.mascot_animation}`);
    console.log(`speech       : ${json.speech_text}`);
    console.log(`caption      : ${json.caption_text}`);
    console.log(`explanation  : ${json.explanation}`);
    console.log(`target       : ${json.target_element}`);
  }
})();
