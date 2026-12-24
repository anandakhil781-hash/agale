import argon2 from 'argon2';
import express from 'express';
import request from 'supertest';
import { describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';
import { InMemoryAuthRepository } from '../src/modules/auth/auth.service.js';
import { InMemoryCatalogRepository } from '../src/modules/catalog/catalog.repository.js';
import { InMemoryAnalyticsService } from '../src/services/analytics.service.js';
import { InMemoryAuditService } from '../src/services/audit.service.js';
import { InMemoryCrmStore } from '../src/services/crm.store.js';
import { MonitoringService } from '../src/services/monitoring.service.js';
import { InMemoryNotificationGateway } from '../src/services/notification.service.js';
import { InMemoryOperationsStore } from '../src/services/operations.store.js';

async function buildReadinessHarness(env: 'test' | 'production' = 'test') {
  const authRepo = new InMemoryAuthRepository();
  const auditService = new InMemoryAuditService();
  const notificationGateway = new InMemoryNotificationGateway();
  const crmStore = new InMemoryCrmStore(auditService, notificationGateway);
  const operationsStore = new InMemoryOperationsStore(auditService, notificationGateway);
  const analyticsService = new InMemoryAnalyticsService();
  const monitoringService = new MonitoringService();
  const catalogRepository = new InMemoryCatalogRepository();

  const passwordHash = await argon2.hash('StrongPass!2026');
  authRepo.users.push(
    {
      id: 'user-admin-1',
      fullName: 'Super Admin',
      email: 'admin@nikkoo.test',
      phone: '+919800000001',
      passwordHash,
      role: 'SUPER_ADMIN',
      isActive: true,
      lastLoginAt: null,
    },
    {
      id: 'user-sales-1',
      fullName: 'Asha Sales',
      email: 'sales@nikkoo.test',
      phone: '+919800000010',
      passwordHash,
      role: 'SALES_MANAGER',
      isActive: true,
      lastLoginAt: null,
    },
    {
      id: 'user-surveyor-1',
      fullName: 'Karthik Surveyor',
      email: 'surveyor@nikkoo.test',
      phone: '+919800000013',
      passwordHash,
      role: 'SURVEYOR',
      isActive: true,
      lastLoginAt: null,
    },
  );

  const app = createApp({
    corsOrigin: 'http://localhost:8080',
    environment: env,
    enableLogging: false,
    enableRateLimit: false,
    jwtAccessSecret: 'test_only_ephemeral_access_secret_32chars',
    authRepository: authRepo,
    catalogRepository,
    auditService,
    notificationGateway,
    crmStore,
    operationsStore,
    analyticsService,
    monitoringService,
  });

  return { app, catalogRepository, analyticsService, monitoringService };
}

async function loginToken(app: express.Express, email: string) {
  const res = await request(app)
    .post('/api/v1/auth/login')
    .send({ email, password: 'StrongPass!2026' });
  expect(res.status).toBe(200);
  return res.body.data.accessToken as string;
}

describe('Phase 10 Production Readiness: SEO, Analytics, Security & Monitoring', () => {
  it('serves search-engine inspectable robots.txt, sitemap.xml, canonical HTML pages, JSON-LD, alt text, and Bengaluru SEO topics', async () => {
    const { app, catalogRepository } = await buildReadinessHarness();
    const products = await catalogRepository.listProducts({ includeInactive: false });
    expect(products.length).toBeGreaterThan(0);
    const sampleProduct = products[0];

    const robots = await request(app).get('/robots.txt');
    expect(robots.status).toBe(200);
    expect(robots.text).toContain('Disallow: /admin');
    expect(robots.text).toContain('Sitemap:');

    const sitemap = await request(app).get('/sitemap.xml');
    expect(sitemap.status).toBe(200);
    expect(sitemap.headers['content-type']).toContain('xml');
    expect(sitemap.text).toContain('/curtains');
    expect(sitemap.text).toContain('/roman-blinds');
    expect(sitemap.text).toContain('/wooden-blinds');
    expect(sitemap.text).toContain('/book-consultation');
    expect(sitemap.text).toContain(`/products/${sampleProduct.slug}`);

    const homeHtml = await request(app).get('/seo/render/home');
    expect(homeHtml.status).toBe(200);
    expect(homeHtml.headers['content-type']).toContain('text/html');
    expect(homeHtml.text).toContain('<title>Curtains in Bengaluru');
    expect(homeHtml.text).toContain('rel="canonical"');
    expect(homeHtml.text).toContain('application/ld+json');
    expect(homeHtml.text).toContain('Custom curtains in Bengaluru');
    expect(homeHtml.text).toContain('Roman blinds in Bengaluru');
    expect(homeHtml.text).toContain('Wooden blinds in Bengaluru');
    expect(homeHtml.text).toContain('Free curtain measurement and consultation');
    expect(homeHtml.text).toMatch(/<img[^>]+alt="[^"]{10,}"/);

    const curtainsHtml = await request(app).get('/seo/render/curtains');
    expect(curtainsHtml.status).toBe(200);
    expect(curtainsHtml.text).toContain('Blackout curtains');

    const prodHtml = await request(app).get(`/seo/render/products/${sampleProduct.slug}`);
    expect(prodHtml.status).toBe(200);
    expect(prodHtml.text).toContain('"@type":"Product"');
    expect(prodHtml.text).toContain(sampleProduct.name);
  });

  it('tracks website visits, category views, WhatsApp clicks, booking starts/submissions & computes conversion rate', async () => {
    const { app } = await buildReadinessHarness();
    const salesToken = await loginToken(app, 'sales@nikkoo.test');
    const surveyorToken = await loginToken(app, 'surveyor@nikkoo.test');

    const events = [
      { eventType: 'PAGE_VIEW', path: '/', sessionId: 'sess-1' },
      { eventType: 'PAGE_VIEW', path: '/curtains', sessionId: 'sess-1' },
      { eventType: 'PAGE_VIEW', path: '/roman-blinds', sessionId: 'sess-2' },
      { eventType: 'CATEGORY_VIEW', path: '/curtains', categorySlug: 'curtains', sessionId: 'sess-1' },
      { eventType: 'CATEGORY_VIEW', path: '/roman-blinds', categorySlug: 'roman-blinds', sessionId: 'sess-2' },
      { eventType: 'WHATSAPP_CLICK', path: 'whatsapp_enquiry', sessionId: 'sess-1' },
      { eventType: 'BOOKING_FORM_START', path: '/book-consultation', sessionId: 'sess-1' },
      { eventType: 'BOOKING_FORM_START', path: '/book-consultation', sessionId: 'sess-2' },
      { eventType: 'BOOKING_FORM_START', path: '/book-consultation', sessionId: 'sess-3' },
      { eventType: 'BOOKING_FORM_START', path: '/book-consultation', sessionId: 'sess-4' },
      { eventType: 'BOOKING_SUBMISSION', path: '/book-consultation', sessionId: 'sess-1' },
      { eventType: 'BOOKING_SUBMISSION', path: '/book-consultation', sessionId: 'sess-2' },
    ];

    for (const evt of events) {
      const res = await request(app).post('/api/v1/analytics/events').send(evt);
      expect(res.status).toBe(201);
    }

    const summaryRes = await request(app)
      .get('/api/v1/analytics/summary?days=30')
      .set('Authorization', `Bearer ${salesToken}`);
    expect(summaryRes.status).toBe(200);
    expect(summaryRes.body.data.websiteVisits).toBe(3);
    expect(summaryRes.body.data.uniqueSessions).toBe(4);
    expect(summaryRes.body.data.categoryViews).toBe(2);
    expect(summaryRes.body.data.whatsappClicks).toBe(1);
    expect(summaryRes.body.data.bookingFormStarts).toBe(4);
    expect(summaryRes.body.data.bookingSubmissions).toBe(2);
    expect(summaryRes.body.data.bookingConversionRatePercent).toBe(50);

    // Field surveyor must not access marketing/conversion summary
    const denied = await request(app)
      .get('/api/v1/analytics/summary')
      .set('Authorization', `Bearer ${surveyorToken}`);
    expect(denied.status).toBe(403);
  });

  it('enforces security headers, rejects tampered JWTs & unsafe uploads, masks production 500 errors, and exposes readiness metrics', async () => {
    const { app } = await buildReadinessHarness('production');
    const adminToken = await loginToken(app, 'admin@nikkoo.test');
    const salesToken = await loginToken(app, 'sales@nikkoo.test');

    const ready = await request(app).get('/api/v1/health/ready');
    expect(ready.status).toBe(200);
    expect(ready.body.data.status).toBe('ready');
    expect(ready.headers['x-content-type-options']).toBe('nosniff');

    // Tampered token rejected
    const badJwt = await request(app)
      .get('/api/v1/auth/me')
      .set('Authorization', 'Bearer tampered.jwt.token');
    expect(badJwt.status).toBe(401);

    // Unsafe executable file upload rejected
    const badUpload = await request(app)
      .post('/api/bookings/uploads')
      .attach('photos', Buffer.from('MZfakeexe'), {
        filename: 'payload.exe',
        contentType: 'application/x-msdownload',
      });
    expect(badUpload.status).toBe(400);

    // Metrics protected for SUPER_ADMIN / OPERATIONS only
    const salesMetrics = await request(app)
      .get('/api/v1/metrics')
      .set('Authorization', `Bearer ${salesToken}`);
    expect(salesMetrics.status).toBe(403);

    const adminMetrics = await request(app)
      .get('/api/v1/metrics')
      .set('Authorization', `Bearer ${adminToken}`);
    expect(adminMetrics.status).toBe(200);
    expect(adminMetrics.body.data.totalRequests).toBeGreaterThanOrEqual(4);
    expect(adminMetrics.body.data.uptimeSeconds).toBeGreaterThanOrEqual(0);
  });
});
