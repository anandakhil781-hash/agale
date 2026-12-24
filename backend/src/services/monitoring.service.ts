export interface TrackedErrorEntry {
  timestamp: string;
  method: string;
  path: string;
  statusCode: number;
  code: string;
}

export class MonitoringService {
  private readonly startedAt = Date.now();
  private totalRequests = 0;
  private clientErrors = 0;
  private serverErrors = 0;
  private readonly recentErrors: TrackedErrorEntry[] = [];

  recordRequestCompleted(statusCode: number): void {
    this.totalRequests += 1;
    if (statusCode >= 500) {
      this.serverErrors += 1;
    } else if (statusCode >= 400) {
      this.clientErrors += 1;
    }
  }

  recordError(entry: Omit<TrackedErrorEntry, 'timestamp'>): void {
    this.recentErrors.unshift({
      ...entry,
      timestamp: new Date().toISOString(),
    });
    if (this.recentErrors.length > 50) {
      this.recentErrors.pop();
    }
  }

  getMetricsSnapshot() {
    const mem = process.memoryUsage();
    return {
      uptimeSeconds: Math.round((Date.now() - this.startedAt) / 1000),
      totalRequests: this.totalRequests,
      clientErrors: this.clientErrors,
      serverErrors: this.serverErrors,
      memoryRssMb: Number((mem.rss / (1024 * 1024)).toFixed(2)),
      heapUsedMb: Number((mem.heapUsed / (1024 * 1024)).toFixed(2)),
      recentErrors: this.recentErrors.slice(0, 15),
    };
  }
}
