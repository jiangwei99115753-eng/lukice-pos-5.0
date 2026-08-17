import { resolve } from 'node:path';
import express, { type Express } from 'express';
import cors from 'cors';
import pinoHttp from 'pino-http';
import { logger } from './core/logger';
import { config } from './core/config';
import { healthRouter } from './api/health';
import { authRouter } from './api/auth';
import { reportsRouter } from './api/reports';
import { accountsRouter } from './api/accounts';
import { adminRouter } from './api/admin';
import { operatorsRouter } from './api/operators';
import { errorsRouter } from './api/errors';
import { waRouter } from './api/wa';
import { opsRouter } from './api/ops';
import { merchantsRouter } from './api/merchants';
import { billingRouter } from './api/billing';
import { menuRouter } from './api/menu';
import { settlementRouter } from './api/settlement';
import { cashbookRouter } from './api/cashbook';
import { inventoryRouter } from './api/inventory';
import { notFoundHandler, errorHandler } from './middleware/error';

export function createApp(): Express {
  const app = express();
  app.set('trust proxy', true);
  app.use(cors());
  app.use(express.json({ limit: '8mb' }));
  app.use('/media', express.static(resolve(config.uploadsDir)));
  app.use(pinoHttp({ logger, autoLogging: { ignore: (req) => req.url === '/healthz' } }));

  app.use('/', healthRouter);
  app.use('/api/v1', authRouter);
  app.use('/api/v1', reportsRouter);
  app.use('/api/v1', accountsRouter);
  app.use('/api/v1', adminRouter);
  app.use('/api/v1', operatorsRouter);
  app.use('/api/v1', errorsRouter);
  app.use('/api/v1', waRouter);
  app.use('/api/v1', opsRouter);
  app.use('/api/v1', merchantsRouter);
  app.use('/api/v1', billingRouter);
  app.use('/api/v1', menuRouter);
  app.use('/api/v1', settlementRouter);
  app.use('/api/v1', cashbookRouter);
  app.use('/api/v1', inventoryRouter);

  app.use(notFoundHandler);
  app.use(errorHandler);
  return app;
}
