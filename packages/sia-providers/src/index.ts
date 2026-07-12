import type { ResearchObservationInput } from '@dispatch/sia-domain';

export interface ProviderContext { researchJobId: string; requestTimestamp: Date; timeoutMs: number; maxRetries: number; abortSignal?: AbortSignal; }
export interface ProviderSource { sourceUrl: string; sourceTitle?: string; sourceType: string; publishedAt?: Date; responseMetadata?: Record<string, unknown>; }
export interface ProviderResult { providerName: string; sources: ProviderSource[]; observations: ResearchObservationInput[]; warnings: string[]; }
export interface CompanyResearchInput { companyName: string; websiteUrl?: string; }
export interface ResearchProvider { readonly name: string; readonly cacheDurationMs: number; researchCompany(input: CompanyResearchInput, context: ProviderContext): Promise<ProviderResult>; }
export type CompanyProvider = ResearchProvider;
export type ContactProvider = ResearchProvider;
export type FacilityProvider = ResearchProvider;
export type MapProvider = ResearchProvider;
export type EmailVerificationProvider = ResearchProvider;
export type NewsProvider = ResearchProvider;
export type JobSignalProvider = ResearchProvider;

export class ProviderError extends Error {
  constructor(message: string, public readonly category: 'TIMEOUT'|'RATE_LIMITED'|'INVALID_RESPONSE'|'UNAUTHORIZED'|'UNAVAILABLE', public readonly retryable: boolean, public readonly metadata: Record<string, unknown> = {}) { super(message); this.name = 'ProviderError'; }
}

export async function executeProvider(provider: ResearchProvider,input: CompanyResearchInput,context: ProviderContext): Promise<ProviderResult> {
  let lastError:unknown;
  for(let attempt=0;attempt<=context.maxRetries;attempt++){
    const controller=new AbortController();
    try {
      return await Promise.race([provider.researchCompany(input,{...context,requestTimestamp:new Date(),abortSignal:controller.signal}),new Promise<never>((_,reject)=>{const timer=setTimeout(()=>reject(new ProviderError(`${provider.name} timed out`,'TIMEOUT',true,{attempt:attempt+1})),context.timeoutMs);controller.signal.addEventListener('abort',()=>clearTimeout(timer),{once:true});})]);
    } catch(error) {
      lastError=error; const retryable=error instanceof ProviderError&&error.retryable;
      if(!retryable||attempt===context.maxRetries)throw error;
      await new Promise(resolve=>setTimeout(resolve,Math.min(250*2**attempt,5_000)));
    } finally {controller.abort();}
  }
  throw lastError;
}

export class FixtureCompanyProvider implements CompanyProvider {
  readonly name = 'fixture-company'; readonly cacheDurationMs = 86_400_000;
  async researchCompany(input: CompanyResearchInput, _context: ProviderContext): Promise<ProviderResult> {
    const sourceUrl = input.websiteUrl ?? `https://example.invalid/company/${encodeURIComponent(input.companyName)}`;
    return { providerName: this.name, sources: [{ sourceUrl, sourceTitle: input.companyName, sourceType: 'COMPANY_WEBSITE' }], observations: [{ entityType:'Company', entityKey:'company', fieldPath:'brandName', valueType:'STRING', value:input.companyName, confidenceScore: input.websiteUrl ? 95 : 40, verificationStatus: input.websiteUrl ? 'VERIFIED_PRIMARY_SOURCE' : 'INFERRED_UNVERIFIED', ...(input.websiteUrl ? {} : { inferenceMethod:'Submitted company name without a verified website' }), supportingObservationIds:[] }], warnings: input.websiteUrl ? [] : ['No website was supplied; company identity remains unverified.'] };
  }
}
