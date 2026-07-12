import { Router } from 'express';
import type { PrismaClient } from '@prisma/client';
import { companyResearchRequestSchema } from '@dispatch/sia-domain';
import { requireApiAuth } from '../middleware/auth.js';
import { submitResearch } from '../services/research-service.js';
import { enqueueResearchJob } from '../queue.js';

export function createProspectRouter(prisma: PrismaClient) {
  const router=Router(); router.use(requireApiAuth);
  router.post('/prospects/research',async(req,res)=>{const result=await submitResearch(prisma,companyResearchRequestSchema.parse(req.body),req.header('Idempotency-Key')??undefined);const queueJobId=await enqueueResearchJob(result.job.id);if(queueJobId)await prisma.researchJob.update({where:{id:result.job.id},data:{queueJobId}});res.status(202).json({companyId:result.company.id,researchJobId:result.job.id,status:result.job.status,queued:Boolean(queueJobId)});});
  router.get('/prospects',async(_req,res)=>res.json(await prisma.company.findMany({include:{scores:{take:1,orderBy:{createdAt:'desc'}}},orderBy:{createdAt:'desc'}})));
  router.get('/prospects/:id',async(req,res)=>{const x=await prisma.company.findUnique({where:{id:req.params.id},include:{sources:true,observations:true,researchJobs:{include:{stages:true}},scores:true}});x?res.json(x):res.status(404).json({error:'Prospect not found'});});
  router.get('/research-jobs/:id',async(req,res)=>{const x=await prisma.researchJob.findUnique({where:{id:req.params.id},include:{stages:true,providerRequests:true}});x?res.json(x):res.status(404).json({error:'Research job not found'});});
  router.post('/research-jobs/:id/cancel',async(req,res)=>{const job=await prisma.$transaction(async tx=>{const updated=await tx.researchJob.update({where:{id:req.params.id},data:{status:'CANCEL_REQUESTED'}});await tx.auditEvent.create({data:{action:'RESEARCH_CANCEL_REQUESTED',entityType:'ResearchJob',entityId:updated.id,researchJobId:updated.id,after:{status:'CANCEL_REQUESTED'}}});return updated;});res.json(job);});
  return router;
}
