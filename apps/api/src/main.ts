import { createApp, prisma } from './app.js';
import { env } from './config.js';
import { startResearchQueue, stopResearchQueue } from './queue.js';

const server = createApp().listen(env.PORT, () =>
  console.log(JSON.stringify({ level: 'info', message: 'api_started', port: env.PORT })),
);
if (env.SIA_RESEARCH_ENABLED) await startResearchQueue(prisma);

const shutdown = async () => {
  server.close();
  await stopResearchQueue();
  await prisma.$disconnect();
  process.exit(0);
};
process.on('SIGINT', shutdown);
process.on('SIGTERM', shutdown);
