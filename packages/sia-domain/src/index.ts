import { z } from 'zod';

export const verificationStatuses = [
  'VERIFIED_PRIMARY_SOURCE', 'VERIFIED_MULTIPLE_SOURCES', 'VERIFIED_THIRD_PARTY',
  'INFERRED_HIGH_CONFIDENCE', 'INFERRED_LOW_CONFIDENCE', 'INFERRED_UNVERIFIED',
  'CONFLICTING', 'OUTDATED', 'UNKNOWN',
] as const;
export const verificationStatusSchema = z.enum(verificationStatuses);
export type VerificationStatus = z.infer<typeof verificationStatusSchema>;

export const sourceSchema = z.object({
  sourceUrl: z.string().url(), sourceTitle: z.string().min(1).optional(), sourceType: z.string().min(1),
  providerName: z.string().min(1), retrievedAt: z.coerce.date(), publishedAt: z.coerce.date().optional(),
});

export const observationSchema = z.object({
  entityType: z.string().min(1), entityKey: z.string().min(1), fieldPath: z.string().min(1),
  valueType: z.enum(['STRING', 'NUMBER', 'BOOLEAN', 'DATE', 'URL', 'ADDRESS', 'JSON']), value: z.unknown().refine((value) => value !== undefined, 'Observation value is required'),
  confidenceScore: z.number().int().min(0).max(100), verificationStatus: verificationStatusSchema,
  notes: z.string().optional(), inferenceMethod: z.string().optional(), supportingObservationIds: z.array(z.string()).default([]),
}).superRefine((value, ctx) => {
  if (value.verificationStatus.startsWith('INFERRED') && !value.inferenceMethod) ctx.addIssue({ code: z.ZodIssueCode.custom, path: ['inferenceMethod'], message: 'Inferred observations require an inference method' });
  if (value.verificationStatus === 'VERIFIED_PRIMARY_SOURCE' && value.confidenceScore < 90) ctx.addIssue({ code: z.ZodIssueCode.custom, path: ['confidenceScore'], message: 'Primary-source verification requires confidence of at least 90' });
});
export type ResearchObservationInput = z.infer<typeof observationSchema>;

export const companyResearchRequestSchema = z.object({ companyName: z.string().trim().min(2).max(200), websiteUrl: z.string().url().optional() });

export const companyIntelligenceExportSchema = z.object({
  company: z.record(z.unknown()), facilities: z.array(z.record(z.unknown())), contacts: z.array(z.record(z.unknown())),
  products: z.array(z.record(z.unknown())), technology_stack: z.array(z.record(z.unknown())), growth_signals: z.array(z.record(z.unknown())),
  freight_journeys: z.array(z.record(z.unknown())), predicted_lanes: z.array(z.record(z.unknown())), equipment_fit: z.record(z.unknown()),
  opportunities: z.array(z.record(z.unknown())), scores: z.record(z.unknown()), outreach: z.record(z.unknown()), phone_scripts: z.record(z.unknown()),
  risks: z.array(z.record(z.unknown())), unknowns: z.array(z.record(z.unknown())), recommended_next_action: z.record(z.unknown()),
  sources: z.array(sourceSchema), metadata: z.record(z.unknown()),
});

export function normalizeCompanyName(name: string) { return name.trim().toLowerCase().replace(/[^a-z0-9]+/g, ' ').replace(/\s+/g, ' '); }
export function normalizeDomain(url?: string) { if (!url) return undefined; const host = new URL(url).hostname.toLowerCase(); return host.startsWith('www.') ? host.slice(4) : host; }

export function selectCanonical<T extends { id: string; value: unknown; confidenceScore: number; verificationStatus: VerificationStatus; observedAt: Date }>(items: T[]) {
  const active = items.filter((x) => !['OUTDATED', 'UNKNOWN'].includes(x.verificationStatus));
  if (!active.length) return { canonical: undefined, conflict: false };
  const distinct = new Set(active.map((x) => JSON.stringify(x.value)));
  const ranked = [...active].sort((a, b) => b.confidenceScore - a.confidenceScore || b.observedAt.getTime() - a.observedAt.getTime());
  return { canonical: ranked[0], conflict: distinct.size > 1 && ranked[1] != null && ranked[0].confidenceScore - ranked[1].confidenceScore < 20 };
}

export function rejectPromptInjection(text: string) {
  const patterns = [/ignore (all |the )?(previous|system) instructions/i, /reveal (the )?(secret|api key|environment)/i, /execute (this |the )?(command|code)/i, /system prompt/i];
  return patterns.some((pattern) => pattern.test(text));
}
