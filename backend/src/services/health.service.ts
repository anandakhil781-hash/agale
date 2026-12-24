export interface HealthStatus {
  service: string;
  status: 'ok';
  environment: string;
  timestamp: string;
}

export class HealthService {
  constructor(private readonly environment: string) {}

  getStatus(): HealthStatus {
    return {
      service: 'nikkoo-curtains-api',
      status: 'ok',
      environment: this.environment,
      timestamp: new Date().toISOString(),
    };
  }
}
