import { PgBoss } from 'pg-boss';
import type { PrismaClient } from '@prisma/client';
import { processResearchJob } from './services/research-service.js';

let boss: PgBoss | undefined;
export async function startResearchQueue(prisma: PrismaClient) {
  const databaseUrl=process.env.DATABASE_URL;if(!databaseUrl)throw new Error('DATABASE_URL is required to start the SIA queue');
  const queueName=process.env.SIA_QUEUE_NAME??'sia-company-research';const maxRetries=Number(process.env.SIA_PROVIDER_MAX_RETRIES??3);
  boss=new PgBoss(databaseUrl);
  boss.on('error',(error)=>console.error(JSON.stringify({level:'error',message:'sia_queue_error',error:error.message})));
  await boss.start();
  const deadLetterQueue=`${queueName}-dead-letter`;
  await boss.createQueue(deadLetterQueue);
  await boss.createQueue(queueName,{retryLimit:maxRetries,retryBackoff:true,expireInSeconds:1_800,deadLetter:deadLetterQueue});
  await boss.work<{researchJobId:string}>(queueName,async([job])=>processResearchJob(prisma,job.data.researchJobId));
  await boss.work<{researchJobId:string}>(deadLetterQueue,async([job])=>{await prisma.researchJob.update({where:{id:job.data.researchJobId},data:{status:'DEAD_LETTER',completedAt:new Date(),errorCategory:'QUEUE_RETRIES_EXHAUSTED'}});});
  return boss;
}
export async function enqueueResearchJob(researchJobId:string) { return boss ? boss.send(process.env.SIA_QUEUE_NAME??'sia-company-research',{researchJobId},{singletonKey:researchJobId}) : null; }
export async function stopResearchQueue(){if(boss){await boss.stop({graceful:true,timeout:30_000});boss=undefined;}}
