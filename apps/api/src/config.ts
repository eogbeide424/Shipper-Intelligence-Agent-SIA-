import { z } from 'zod';

const envBoolean = z.enum(['true', 'false']).default('false').transform((value) => value === 'true');

export const env = z
  .object({
    NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
    PORT: z.coerce.number().int().positive().default(3000),
    DATABASE_URL: z.string().url(),
    DASHBOARD_ORIGIN: z.string().url().default('http://localhost:5173'),
    LOG_LEVEL: z.string().default('info'),
    SIA_RESEARCH_ENABLED: envBoolean,
    SIA_QUEUE_NAME: z.string().default('sia-company-research'),
    SIA_PROVIDER_TIMEOUT_MS: z.coerce.number().int().positive().default(15_000),
    SIA_PROVIDER_MAX_RETRIES: z.coerce.number().int().min(0).max(10).default(3),
    SIA_RAW_CONTENT_MAX_BYTES: z.coerce.number().int().positive().default(1_000_000),
    OUTREACH_MODE: z.literal('DRAFT_ONLY').default('DRAFT_ONLY'),
    API_AUTH_TOKEN: z.preprocess((value) => value === '' ? undefined : value, z.string().min(32).optional()),
    SIA_WORKER_POLL_MS: z.coerce.number().int().min(500).default(2_000),
  })
  .parse(process.env);
