import { describe, expect, it } from 'vitest';
import { executeProvider, FixtureCompanyProvider, ProviderError } from './index.js';

describe('fixture company provider',()=>{
  it('marks a submitted company website as primary-source evidence',async()=>{const result=await new FixtureCompanyProvider().researchCompany({companyName:'Example',websiteUrl:'https://example.com'},{researchJobId:'job',requestTimestamp:new Date(),timeoutMs:1000,maxRetries:0});expect(result.observations[0].verificationStatus).toBe('VERIFIED_PRIMARY_SOURCE');expect(result.sources[0].sourceUrl).toBe('https://example.com');});
  it('does not verify a company without a website',async()=>{const result=await new FixtureCompanyProvider().researchCompany({companyName:'Example'},{researchJobId:'job',requestTimestamp:new Date(),timeoutMs:1000,maxRetries:0});expect(result.observations[0].verificationStatus).toBe('INFERRED_UNVERIFIED');});
  it('retries structured transient failures',async()=>{let calls=0;const provider={name:'transient',cacheDurationMs:0,researchCompany:async()=>{calls++;if(calls===1)throw new ProviderError('busy','RATE_LIMITED',true);return{providerName:'transient',sources:[],observations:[],warnings:[]};}};await executeProvider(provider,{companyName:'Example'},{researchJobId:'job',requestTimestamp:new Date(),timeoutMs:1000,maxRetries:1});expect(calls).toBe(2);});
});
