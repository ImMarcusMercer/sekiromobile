import { createApp } from './app.mjs';

const port = Number(process.env.PORT ?? '8080');
if (!Number.isInteger(port) || port < 1 || port > 65535) {
  throw new Error('PORT must be an integer from 1 to 65535');
}
const server = createApp({ version: process.env.APP_VERSION || 'development' });
server.listen(port, process.env.HOST || '127.0.0.1', () => {
  console.log(JSON.stringify({ event: 'listening', port, version: process.env.APP_VERSION || 'development' }));
});
for (const signal of ['SIGTERM', 'SIGINT']) {
  process.on(signal, () => {
    server.close(() => process.exit(0));
    setTimeout(() => process.exit(1), 5000).unref();
  });
}
