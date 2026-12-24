import { Router } from 'express';
import rateLimit from 'express-rate-limit';
import { createAuthMiddleware } from '../../middleware/auth.js';
import { AuthController } from './auth.controller.js';
import { type AuthRepository, AuthService } from './auth.service.js';

export interface AuthRouterOptions {
  repository: AuthRepository;
  accessSecret: string;
  accessTtl?: string;
  refreshTtlDays?: number;
  enableRateLimit?: boolean;
}

export function createAuthRouter(options: AuthRouterOptions): Router {
  const router = Router();
  const service = new AuthService(options.repository, {
    accessSecret: options.accessSecret,
    accessTtl: options.accessTtl ?? '15m',
    refreshTtlDays: options.refreshTtlDays ?? 30,
  });
  const controller = new AuthController(service);
  const authenticate = createAuthMiddleware(options.accessSecret);

  const authLimiter = options.enableRateLimit === false
    ? []
    : [
        rateLimit({
          windowMs: 15 * 60 * 1000,
          max: 20,
          standardHeaders: true,
          legacyHeaders: false,
          message: {
            error: {
              code: 'RATE_LIMIT_EXCEEDED',
              message: 'Too many authentication attempts. Please wait before trying again.',
            },
          },
        }),
      ];

  router.post('/login', ...authLimiter, controller.login);
  router.post('/refresh', ...authLimiter, controller.refresh);
  router.post('/logout', controller.logout);
  router.get('/me', authenticate, controller.me);

  return router;
}
