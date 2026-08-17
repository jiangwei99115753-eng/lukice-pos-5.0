import pino from 'pino';
import { config } from './config';

export const logger = pino({
  level: config.env === 'production' ? 'info' : 'debug',
  base: { service: 'lukice-pos-server' },
  timestamp: pino.stdTimeFunctions.isoTime,
});

export type Logger = typeof logger;
