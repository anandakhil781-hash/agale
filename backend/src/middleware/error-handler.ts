import type { NextFunction, Request, Response } from 'express';
import { ZodError } from 'zod';
import type { MonitoringService } from '../services/monitoring.service.js';
import { AppError } from '../utils/app-error.js';
import { logger } from '../utils/logger.js';

export function createErrorHandler(monitoring?: MonitoringService) {
  return function errorHandler(
    err: unknown,
    req: Request,
    res: Response,
    _next: NextFunction,
  ): void {
    if (err instanceof AppError) {
      monitoring?.recordError({
        method: req.method,
        path: req.originalUrl,
        statusCode: err.statusCode,
        code: err.code,
      });
      res.status(err.statusCode).json({
        error: {
          code: err.code,
          message: err.message,
          ...(err.details !== undefined ? { details: err.details } : {}),
        },
      });
      return;
    }

    if (err instanceof ZodError) {
      monitoring?.recordError({
        method: req.method,
        path: req.originalUrl,
        statusCode: 400,
        code: 'VALIDATION_ERROR',
      });
      res.status(400).json({
        error: {
          code: 'VALIDATION_ERROR',
          message: 'Request validation failed',
          details: err.flatten(),
        },
      });
      return;
    }

    monitoring?.recordError({
      method: req.method,
      path: req.originalUrl,
      statusCode: 500,
      code: 'INTERNAL_SERVER_ERROR',
    });

    logger.error({ err, path: req.originalUrl, method: req.method }, 'Unhandled error');

    const message =
      process.env.NODE_ENV === 'production'
        ? 'Internal server error'
        : err instanceof Error
          ? err.message
          : 'Internal server error';

    res.status(500).json({
      error: {
        code: 'INTERNAL_SERVER_ERROR',
        message,
      },
    });
  };
}

export const errorHandler = createErrorHandler();
