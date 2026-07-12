CREATE TYPE "VerificationStatus" AS ENUM ('VERIFIED_PRIMARY_SOURCE','VERIFIED_MULTIPLE_SOURCES','VERIFIED_THIRD_PARTY','INFERRED_HIGH_CONFIDENCE','INFERRED_LOW_CONFIDENCE','INFERRED_UNVERIFIED','CONFLICTING','OUTDATED','UNKNOWN');
CREATE TYPE "ResearchJobStatus" AS ENUM ('QUEUED','RUNNING','PARTIAL','COMPLETED','FAILED','CANCEL_REQUESTED','CANCELLED','DEAD_LETTER');
CREATE TYPE "ResearchStageStatus" AS ENUM ('PENDING','RUNNING','COMPLETED','FAILED','SKIPPED','CANCELLED');
CREATE TYPE "ObservationValueType" AS ENUM ('STRING','NUMBER','BOOLEAN','DATE','URL','ADDRESS','JSON');
CREATE TYPE "AuditAction" AS ENUM ('RESEARCH_SUBMITTED','RESEARCH_STARTED','RESEARCH_STAGE_COMPLETED','RESEARCH_COMPLETED','RESEARCH_FAILED','RESEARCH_CANCEL_REQUESTED','RESEARCH_CANCELLED','CANONICAL_VALUE_CHANGED','OUTREACH_DRAFTED','OUTREACH_APPROVED','OUTREACH_SENT');

CREATE TABLE "Company" ("id" TEXT PRIMARY KEY,"legalName" TEXT,"brandName" TEXT NOT NULL,"normalizedName" TEXT NOT NULL,"websiteUrl" TEXT,"normalizedDomain" TEXT,"headquarters" JSONB,"industry" TEXT,"businessModel" TEXT[] NOT NULL,"employeeCount" INTEGER,"estimatedRevenueRange" TEXT,"foundedYear" INTEGER,"researchStatus" "ResearchJobStatus" NOT NULL DEFAULT 'QUEUED',"createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,"updatedAt" TIMESTAMP(3) NOT NULL);
CREATE UNIQUE INDEX "Company_normalizedDomain_key" ON "Company"("normalizedDomain");
CREATE INDEX "Company_normalizedName_idx" ON "Company"("normalizedName");

CREATE TABLE "SourceRecord" ("id" TEXT PRIMARY KEY,"companyId" TEXT,"providerName" TEXT NOT NULL,"sourceUrl" TEXT NOT NULL,"sourceTitle" TEXT,"sourceType" TEXT NOT NULL,"retrievedAt" TIMESTAMP(3) NOT NULL,"publishedAt" TIMESTAMP(3),"contentHash" TEXT,"responseMeta" JSONB,"createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP);
CREATE UNIQUE INDEX "SourceRecord_providerName_sourceUrl_retrievedAt_key" ON "SourceRecord"("providerName","sourceUrl","retrievedAt");
CREATE INDEX "SourceRecord_companyId_retrievedAt_idx" ON "SourceRecord"("companyId","retrievedAt");

CREATE TABLE "ResearchObservation" ("id" TEXT PRIMARY KEY,"companyId" TEXT NOT NULL,"sourceRecordId" TEXT,"entityType" TEXT NOT NULL,"entityKey" TEXT NOT NULL,"fieldPath" TEXT NOT NULL,"valueType" "ObservationValueType" NOT NULL,"value" JSONB NOT NULL,"confidenceScore" INTEGER NOT NULL,"verificationStatus" "VerificationStatus" NOT NULL,"notes" TEXT,"inferenceMethod" TEXT,"supportingObservationIds" TEXT[] NOT NULL,"isCanonical" BOOLEAN NOT NULL DEFAULT false,"observedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,"validUntil" TIMESTAMP(3),"supersededAt" TIMESTAMP(3),"createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,CONSTRAINT "ResearchObservation_confidence_check" CHECK ("confidenceScore" BETWEEN 0 AND 100));
CREATE INDEX "ResearchObservation_company_entity_field_idx" ON "ResearchObservation"("companyId","entityType","entityKey","fieldPath");
CREATE INDEX "ResearchObservation_sourceRecordId_idx" ON "ResearchObservation"("sourceRecordId");

CREATE TABLE "ResearchConflict" ("id" TEXT PRIMARY KEY,"companyId" TEXT NOT NULL,"entityType" TEXT NOT NULL,"entityKey" TEXT NOT NULL,"fieldPath" TEXT NOT NULL,"observationIds" TEXT[] NOT NULL,"resolution" TEXT,"resolvedAt" TIMESTAMP(3),"createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP);
CREATE INDEX "ResearchConflict_companyId_fieldPath_idx" ON "ResearchConflict"("companyId","fieldPath");

CREATE TABLE "ResearchJob" ("id" TEXT PRIMARY KEY,"companyId" TEXT NOT NULL,"idempotencyKey" TEXT NOT NULL,"queueJobId" TEXT,"status" "ResearchJobStatus" NOT NULL DEFAULT 'QUEUED',"progressPercent" INTEGER NOT NULL DEFAULT 0,"requestedByUserId" TEXT,"startedAt" TIMESTAMP(3),"completedAt" TIMESTAMP(3),"cancelledAt" TIMESTAMP(3),"errorCategory" TEXT,"errorMessage" TEXT,"createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,"updatedAt" TIMESTAMP(3) NOT NULL,CONSTRAINT "ResearchJob_progress_check" CHECK ("progressPercent" BETWEEN 0 AND 100));
CREATE UNIQUE INDEX "ResearchJob_idempotencyKey_key" ON "ResearchJob"("idempotencyKey");
CREATE INDEX "ResearchJob_status_createdAt_idx" ON "ResearchJob"("status","createdAt");

CREATE TABLE "ResearchJobStage" ("id" TEXT PRIMARY KEY,"researchJobId" TEXT NOT NULL,"stage" TEXT NOT NULL,"status" "ResearchStageStatus" NOT NULL DEFAULT 'PENDING',"attemptCount" INTEGER NOT NULL DEFAULT 0,"resultSummary" JSONB,"errorCategory" TEXT,"errorMessage" TEXT,"startedAt" TIMESTAMP(3),"completedAt" TIMESTAMP(3),"updatedAt" TIMESTAMP(3) NOT NULL);
CREATE UNIQUE INDEX "ResearchJobStage_researchJobId_stage_key" ON "ResearchJobStage"("researchJobId","stage");

CREATE TABLE "ProviderRequest" ("id" TEXT PRIMARY KEY,"researchJobId" TEXT NOT NULL,"providerName" TEXT NOT NULL,"operation" TEXT NOT NULL,"cacheKey" TEXT NOT NULL,"status" TEXT NOT NULL,"requestTimestamp" TIMESTAMP(3) NOT NULL,"completedAt" TIMESTAMP(3),"durationMs" INTEGER,"attemptCount" INTEGER NOT NULL DEFAULT 1,"responseMetadata" JSONB,"errorCategory" TEXT,"errorMessage" TEXT,"createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP);
CREATE INDEX "ProviderRequest_researchJobId_providerName_idx" ON "ProviderRequest"("researchJobId","providerName");
CREATE INDEX "ProviderRequest_cacheKey_requestTimestamp_idx" ON "ProviderRequest"("cacheKey","requestTimestamp");

CREATE TABLE "AgentRun" ("id" TEXT PRIMARY KEY,"researchJobId" TEXT NOT NULL,"status" TEXT NOT NULL,"modelProvider" TEXT,"modelName" TEXT,"inputTokens" INTEGER,"outputTokens" INTEGER,"estimatedCost" DECIMAL(12,6),"startedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,"completedAt" TIMESTAMP(3),"metadata" JSONB);
CREATE TABLE "ProspectScore" ("id" TEXT PRIMARY KEY,"companyId" TEXT NOT NULL,"overallOpportunity" DECIMAL(5,2) NOT NULL,"dataCompleteness" DECIMAL(5,2) NOT NULL,"researchConfidence" DECIMAL(5,2) NOT NULL,"equipmentFit" DECIMAL(5,2) NOT NULL,"contactability" DECIMAL(5,2) NOT NULL,"growth" DECIMAL(5,2) NOT NULL,"weights" JSONB NOT NULL,"components" JSONB NOT NULL,"explanation" JSONB NOT NULL,"createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP);
CREATE INDEX "ProspectScore_companyId_createdAt_idx" ON "ProspectScore"("companyId","createdAt");
CREATE TABLE "AuditEvent" ("id" TEXT PRIMARY KEY,"actorUserId" TEXT,"action" "AuditAction" NOT NULL,"entityType" TEXT NOT NULL,"entityId" TEXT NOT NULL,"researchJobId" TEXT,"requestId" TEXT,"before" JSONB,"after" JSONB,"metadata" JSONB,"createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP);
CREATE INDEX "AuditEvent_entity_idx" ON "AuditEvent"("entityType","entityId","createdAt");
CREATE INDEX "AuditEvent_researchJobId_idx" ON "AuditEvent"("researchJobId","createdAt");

ALTER TABLE "SourceRecord" ADD CONSTRAINT "SourceRecord_companyId_fkey" FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "ResearchObservation" ADD CONSTRAINT "ResearchObservation_companyId_fkey" FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "ResearchObservation" ADD CONSTRAINT "ResearchObservation_sourceRecordId_fkey" FOREIGN KEY ("sourceRecordId") REFERENCES "SourceRecord"("id") ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE "ResearchConflict" ADD CONSTRAINT "ResearchConflict_companyId_fkey" FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "ResearchJob" ADD CONSTRAINT "ResearchJob_companyId_fkey" FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "ResearchJobStage" ADD CONSTRAINT "ResearchJobStage_researchJobId_fkey" FOREIGN KEY ("researchJobId") REFERENCES "ResearchJob"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "ProviderRequest" ADD CONSTRAINT "ProviderRequest_researchJobId_fkey" FOREIGN KEY ("researchJobId") REFERENCES "ResearchJob"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "AgentRun" ADD CONSTRAINT "AgentRun_researchJobId_fkey" FOREIGN KEY ("researchJobId") REFERENCES "ResearchJob"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "ProspectScore" ADD CONSTRAINT "ProspectScore_companyId_fkey" FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE ON UPDATE CASCADE;
