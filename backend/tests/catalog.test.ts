import request from 'supertest';
import { describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';

describe('Catalog & Gallery Routes', () => {
  const app = createApp({
    corsOrigin: 'http://localhost:8080',
    environment: 'test',
    enableLogging: false,
  });

  it('GET /api/v1/catalog/categories returns all 4 ordered categories', async () => {
    const res = await request(app).get('/api/v1/catalog/categories');
    expect(res.status).toBe(200);
    expect(res.body.data).toHaveLength(4);
    expect(res.body.data.map((c: { slug: string }) => c.slug)).toEqual([
      'curtains',
      'roman-blinds',
      'pvc-blinds',
      'wooden-blinds',
    ]);
  });

  it('GET /api/v1/catalog/products filters by category and search', async () => {
    const byCat = await request(app).get('/api/v1/catalog/products?category=curtains');
    expect(byCat.status).toBe(200);
    expect(byCat.body.data.length).toBeGreaterThanOrEqual(2);
    expect(
      byCat.body.data.every((p: { category: string; isActive: boolean }) => p.category === 'curtains' && p.isActive),
    ).toBe(true);

    const bySearch = await request(app).get('/api/v1/catalog/products?search=Basswood');
    expect(bySearch.status).toBe(200);
    expect(bySearch.body.data).toHaveLength(1);
    expect(bySearch.body.data[0].slug).toBe('honey-oak-basswood-blind');
  });

  it('GET /api/v1/catalog/products/:idOrSlug returns product details or 404', async () => {
    const found = await request(app).get('/api/v1/catalog/products/cloud-linen-sheer-curtain');
    expect(found.status).toBe(200);
    expect(found.body.data.material).toContain('Linen');
    expect(Array.isArray(found.body.data.features)).toBe(true);
    expect(Array.isArray(found.body.data.maintenanceInstructions)).toBe(true);

    const missing = await request(app).get('/api/v1/catalog/products/non-existent-item');
    expect(missing.status).toBe(404);
    expect(missing.body.error.code).toBe('NOT_FOUND');
  });

  it('GET /api/v1/catalog/projects returns gallery projects with before/after photos', async () => {
    const res = await request(app).get('/api/v1/catalog/projects?category=roman-blinds');
    expect(res.status).toBe(200);
    expect(res.body.data).toHaveLength(1);
    expect(res.body.data[0].isSample).toBe(true);
    expect(res.body.data[0].beforePhotos.length).toBeGreaterThan(0);
    expect(res.body.data[0].afterPhotos.length).toBeGreaterThan(0);
  });
});
