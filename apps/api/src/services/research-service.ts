import { createHash } from 'node:crypto';
import type { Prisma, PrismaClient } from '@prisma/client';
import { normalizeCompanyName, normalizeDomain, rejectPromptInjection } from '@dispatch/sia-domain';
import { executeProvider, FixtureCompanyProvider, type ResearchProvider } from '@dispatch/sia-providers';

export const researchStages = ['COMPANY_PROFILE', 'FACILITIES', 'CONTACTS', 'GROWTH_SIGNALS', 'PRODUCT_PROFILE', 'FREIGHT_JOURNEY', 'OPPORTUNITIES', 'SCORING', 'OUTREACH_DRAFT'];

export async function submitResearch(prisma: PrismaClient, input: { companyName: string; websiteUrl?: string }, idempotencyKey?: string) {
  const normalizedName=normalizeCompanyName(input.companyName); const domain=normalizeDomain(input.websiteUrl);
  let company=domain ? await prisma.company.findUnique({where:{normalizedDomain:domain}}) : await prisma.company.findFirst({where:{normalizedName,normalizedDomain:null}});
  company = company ? await prisma.company.update({where:{id:company.id},data:{brandName:input.companyName,websiteUrl:input.websiteUrl}}) : await prisma.company.create({data:{brandName:input.companyName,normalizedName,websiteUrl:input.websiteUrl,normalizedDomain:domain,businessModel:[]}});
  const key=idempotencyKey ?? createHash('sha256').update(`${company.id}:${new Date().toISOString().slice(0,10)}`).digest('hex');
  const job=await prisma.researchJob.upsert({where:{idempotencyKey:key},update:{},create:{companyId:company.id,idempotencyKey:key,stages:{create:researchStages.map(stage=>({stage}))}},include:{stages:true}});
  await prisma.auditEvent.create({data:{action:'RESEARCH_SUBMITTED',entityType:'ResearchJob',entityId:job.id,researchJobId:job.id}});
  return {company,job};
}

export async function processResearchJob(prisma: PrismaClient, jobId: string, providers: ResearchProvider[]=[new FixtureCompanyProvider()]) {
  const pending=await prisma.researchJob.findUniqueOrThrow({where:{id:jobId}});
  if (pending.status==='CANCEL_REQUESTED') return prisma.$transaction(async tx=>{const cancelled=await tx.researchJob.update({where:{id:jobId},data:{status:'CANCELLED',cancelledAt:new Date()}});await tx.auditEvent.create({data:{action:'RESEARCH_CANCELLED',entityType:'ResearchJob',entityId:jobId,researchJobId:jobId}});return cancelled;});
  const job=await prisma.researchJob.update({where:{id:jobId},data:{status:'RUNNING',startedAt:new Date(),progressPercent:5},include:{company:true}});
  const agentRun=await prisma.agentRun.create({data:{researchJobId:jobId,status:'RUNNING',metadata:{workflow:'SIA_COMPANY_RESEARCH_V1'}}});
  await prisma.researchJobStage.update({where:{researchJobId_stage:{researchJobId:jobId,stage:'COMPANY_PROFILE'}},data:{status:'RUNNING',startedAt:new Date(),attemptCount:{increment:1}}});
  const warnings:string[]=[];
  for (const provider of providers) {
    const started=new Date(); const cacheKey=`${provider.name}:${job.company.normalizedDomain ?? job.company.normalizedName}`;
    const request=await prisma.providerRequest.create({data:{researchJobId:jobId,providerName:provider.name,operation:'researchCompany',cacheKey,status:'RUNNING',requestTimestamp:started}});
    try {
      const timeoutMs=Number(process.env.SIA_PROVIDER_TIMEOUT_MS??15_000);const maxRetries=Number(process.env.SIA_PROVIDER_MAX_RETRIES??3);
      const result=await executeProvider(provider,{companyName:job.company.brandName,websiteUrl:job.company.websiteUrl ?? undefined},{researchJobId:jobId,requestTimestamp:started,timeoutMs,maxRetries});
      const sourceInput=result.sources[0];
      const source=sourceInput ? await prisma.sourceRecord.create({data:{companyId:job.companyId,providerName:provider.name,sourceUrl:sourceInput.sourceUrl,sourceTitle:sourceInput.sourceTitle,sourceType:sourceInput.sourceType,retrievedAt:started,publishedAt:sourceInput.publishedAt,...(sourceInput.responseMetadata?{responseMeta:sourceInput.responseMetadata as Prisma.InputJsonValue}:{})}}) : undefined;
      for (const candidate of result.observations) {
        if (typeof candidate.value==='string' && rejectPromptInjection(candidate.value)) { warnings.push(`Rejected instruction-like content from ${provider.name}`); continue; }
        await prisma.researchObservation.create({data:{companyId:job.companyId,sourceRecordId:source?.id,entityType:candidate.entityType,entityKey:candidate.entityKey,fieldPath:candidate.fieldPath,valueType:candidate.valueType,value:candidate.value as object,confidenceScore:candidate.confidenceScore,verificationStatus:candidate.verificationStatus,notes:candidate.notes,inferenceMethod:candidate.inferenceMethod,supportingObservationIds:candidate.supportingObservationIds}});
      }
      warnings.push(...result.warnings);
      await prisma.providerRequest.update({where:{id:request.id},data:{status:'COMPLETED',completedAt:new Date(),durationMs:Date.now()-started.getTime(),responseMetadata:{warnings:result.warnings}}});
    } catch(error) {
      warnings.push(`${provider.name}: ${error instanceof Error?error.message:'provider failure'}`);
      await prisma.providerRequest.update({where:{id:request.id},data:{status:'FAILED',completedAt:new Date(),durationMs:Date.now()-started.getTime(),errorCategory:'PROVIDER_FAILURE',errorMessage:error instanceof Error?error.message:'Provider failure'}});
    }
  }
  await prisma.researchJobStage.update({where:{researchJobId_stage:{researchJobId:jobId,stage:'COMPANY_PROFILE'}},data:{status:'COMPLETED',completedAt:new Date(),resultSummary:{warnings}}});
  for (const stage of researchStages.slice(1)) await prisma.researchJobStage.update({where:{researchJobId_stage:{researchJobId:jobId,stage}},data:{status:'SKIPPED',resultSummary:{reason:'Later milestone'}}});
  const status=warnings.length?'PARTIAL':'COMPLETED'; const completed=await prisma.researchJob.update({where:{id:jobId},data:{status,progressPercent:100,completedAt:new Date()}});
  await prisma.agentRun.update({where:{id:agentRun.id},data:{status,completedAt:new Date(),metadata:{workflow:'SIA_COMPANY_RESEARCH_V1',warnings}}});
  await prisma.company.update({where:{id:job.companyId},data:{researchStatus:status}});
  await prisma.auditEvent.create({data:{action:'RESEARCH_COMPLETED',entityType:'ResearchJob',entityId:jobId,researchJobId:jobId,after:{status,warnings}}});
  return completed;
}
