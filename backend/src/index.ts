import 'dotenv/config';
import cors from 'cors';
import express, {
  type ErrorRequestHandler,
  type Request,
  type Response,
} from 'express';
import {
  PedagogyEngine,
  TutorServiceUnavailableError,
} from './services/pedagogyEngine.js';
import { tutorRequestSchema } from './services/tutorContract.js';

const requestWindowMs = 60_000;
const requestLimit = 30;

export function createApp(engine = new PedagogyEngine()) {
  const app = express();
  const allowedOrigins = (process.env.CORS_ORIGINS || '')
    .split(',')
    .map((origin) => origin.trim())
    .filter(Boolean);
  const requestsByIp = new Map<string, { startedAt: number; count: number }>();

  app.use(
    cors({
      origin(origin, callback) {
        if (
          !origin ||
          process.env.NODE_ENV !== 'production' ||
          allowedOrigins.includes(origin)
        ) {
          callback(null, true);
          return;
        }
        callback(null, false);
      },
    }),
  );
  app.use(express.json({ limit: '64kb' }));

  app.get('/api/v1/health', (_req: Request, res: Response) => {
    res.json({
      status: 'ok',
      service: 'EduMate Pedagogical Backend',
      version: '2.0.0',
    });
  });

  app.post('/api/v1/tutor/respond', async (req: Request, res: Response) => {
    const ip = req.ip || req.socket.remoteAddress || 'unknown';
    const now = Date.now();
    const record = requestsByIp.get(ip);
    if (record && now - record.startedAt < requestWindowMs) {
      if (record.count >= requestLimit) {
        res.setHeader(
          'Retry-After',
          String(Math.ceil((requestWindowMs - (now - record.startedAt)) / 1000)),
        );
        res.status(429).json({ error: 'Request limit reached. Try again soon.' });
        return;
      }
      record.count += 1;
    } else {
      requestsByIp.set(ip, { startedAt: now, count: 1 });
    }

    const parsedRequest = tutorRequestSchema.safeParse(req.body);
    if (!parsedRequest.success) {
      res.status(400).json({
        error: 'Invalid tutor request.',
        details: parsedRequest.error.issues.map((issue) => ({
          field: issue.path.join('.'),
          message: issue.message,
        })),
      });
      return;
    }

    try {
      res.json(await engine.respond(parsedRequest.data));
    } catch (error) {
      const status = error instanceof TutorServiceUnavailableError ? 503 : 502;
      console.error(
        'Tutor request failed:',
        error instanceof Error ? error.message : 'Unknown provider error',
      );
      res.status(status).json({
        error:
          status === 503
            ? 'The educational assistant is not configured.'
            : 'The educational assistant could not complete this request.',
      });
    }
  });

  const jsonErrorHandler: ErrorRequestHandler = (error, _req, res, _next) => {
    const status =
      typeof error === 'object' &&
      error !== null &&
      'status' in error &&
      typeof error.status === 'number'
        ? error.status
        : 400;
    res.status(status).json({
      error:
        status === 413
          ? 'Request body is too large.'
          : 'Request body must contain valid JSON.',
    });
  };
  app.use(jsonErrorHandler);

  return app;
}

if (process.env.NODE_ENV !== 'test') {
  const port = Number(process.env.PORT || 3001);
  const host = process.env.HOST || '127.0.0.1';
  createApp().listen(port, host, () => {
    console.log(`EduMate Pedagogical Backend listening on ${host}:${port}`);
  });
}

export default createApp;
