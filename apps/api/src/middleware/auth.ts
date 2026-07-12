import type { RequestHandler } from 'express';
import { timingSafeEqual } from 'node:crypto';

export const requireApiAuth: RequestHandler = (request, response, next) => {
  const configuredToken=process.env.API_AUTH_TOKEN;
  if (!configuredToken) {
    if (process.env.NODE_ENV === 'production') return void response.status(503).json({ error: 'API authentication is not configured' });
    return next();
  }
  const supplied = request.headers.authorization?.replace(/^Bearer\s+/i, '') ?? '';
  const expected = Buffer.from(configuredToken);
  const actual = Buffer.from(supplied);
  if (actual.length !== expected.length || !timingSafeEqual(actual, expected)) return void response.status(401).json({ error: 'Unauthorized' });
  next();
};
