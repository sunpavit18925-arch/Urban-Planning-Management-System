import { createApp } from './app';
import { database } from './data/database';
const app = createApp();
const PORT = Number(process.env.PORT) || 4000;
const HOST = process.env.HOST || '0.0.0.0';
const server = app.listen(PORT, HOST, () => {
  console.log(`[UPMS API] Express TypeScript server running at http://${HOST}:${PORT}`);
  console.log('[UPMS API] SQLite storage ready; changes persist across restarts');
});
for (const signal of ['SIGINT', 'SIGTERM'] as const) process.on(signal, () => {
  server.close(() => { database.close(); process.exit(0); });
});
