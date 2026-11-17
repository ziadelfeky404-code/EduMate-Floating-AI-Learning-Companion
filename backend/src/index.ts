import express, { Request, Response } from 'express';
import cors from 'cors';
import { PedagogyEngine } from './services/pedagogyEngine.js';

const app = express();
const port = process.env.PORT || 3001;
const engine = new PedagogyEngine();

app.use(cors());
app.use(express.json());

// Health Check
app.get('/api/v1/health', (_req: Request, res: Response) => {
  res.json({
    status: 'ok',
    service: 'EduMate Pedagogical Backend',
    version: '1.0.0',
    timestamp: new Date().toISOString(),
  });
});

// Explain Concept
app.post('/api/v1/explain', async (req: Request, res: Response) => {
  try {
    const { lessonText, selectedText, childQuestion, mistakeCount } = req.body;
    const result = await engine.explainConcept({
      lessonText,
      selectedText,
      childQuestion,
      mistakeCount,
    });
    res.json(result);
  } catch (error) {
    console.error('Explain endpoint error:', error);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

// Request Hint
app.post('/api/v1/hint', async (req: Request, res: Response) => {
  try {
    const { lessonText, exercisePrompt, mistakeCount } = req.body;
    const result = await engine.generateHint({
      lessonText: lessonText || '',
      exercisePrompt: exercisePrompt || '',
      mistakeCount: Number(mistakeCount || 0),
    });
    res.json(result);
  } catch (error) {
    console.error('Hint endpoint error:', error);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

// Evaluate Student Answer
app.post('/api/v1/evaluate', async (req: Request, res: Response) => {
  try {
    const { lessonText, exercisePrompt, childAnswer, mistakeCount } = req.body;
    const result = await engine.evaluateAnswer({
      lessonText: lessonText || '',
      exercisePrompt: exercisePrompt || '',
      childAnswer: childAnswer || '',
      mistakeCount: Number(mistakeCount || 0),
    });
    res.json(result);
  } catch (error) {
    console.error('Evaluate endpoint error:', error);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

if (process.env.NODE_ENV !== 'test') {
  app.listen(port, () => {
    console.log(`EduMate Pedagogical Backend listening on http://localhost:${port}`);
  });
}

export default app;
