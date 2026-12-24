import type { Request, Response } from 'express';
import type { HealthService } from '../../services/health.service.js';

export class HealthController {
  constructor(private readonly healthService: HealthService) {}

  getHealth = (_req: Request, res: Response): void => {
    res.status(200).json({
      data: this.healthService.getStatus(),
    });
  };
}
