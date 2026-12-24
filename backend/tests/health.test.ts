import request from 'supertest';
import { describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';

describe('Health & Fallback Routes', () => {
  const app = createApp({
    corsOrigin: 'http://localhost:8080',
    environment: 'test',
    enableLogging: false,
  });

  it('GET /api/v1/health returns service status ok', async () => {
    const res = await request(app).get('/api/v1/health');
    expect(res.status).toBe(200);
    expect(res.body.data.service).toBe('nikkoo-curtains-api');
    expect(res.body.data.status).toBe('ok');
    expect(res.body.data.environment).toBe('test');
  });

  it('returns standardized 404 JSON for unknown routes', async () => {
    const res = await request(app).get('/api/v1/does-not-exist');
    expect(res.status).toBe(404);
    expect(res.body.error.code).toBe('NOT_FOUND');
  });
});
