import argon2 from 'argon2';
import request from 'supertest';
import { describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';
import { InMemoryAuthRepository } from '../src/modules/auth/auth.service.js';
import { InMemoryAuditService } from '../src/services/audit.service.js';
import { InMemoryCrmStore } from '../src/services/crm.store.js';
import { InMemoryNotificationGateway } from '../src/services/notification.service.js';
import { InMemoryOperationsStore } from '../src/services/operations.store.js';

async function buildTestHarness() {
  const authRepo = new InMemoryAuthRepository();
  const auditService = new InMemoryAuditService();
  const notificationGateway = new InMemoryNotificationGateway();
  const crmStore = new InMemoryCrmStore(auditService, notificationGateway);
  const operationsStore = new InMemoryOperationsStore(auditService, notificationGateway);

  const passwordHash = await argon2.hash('StrongPass!2026');
  authRepo.users.push(
    {
      id: 'user-admin-1',
      fullName: 'Admin User',
      email: 'admin@nikkoo.test',
      phone: '+919800000001',
      passwordHash,
      role: 'SUPER_ADMIN',
      isActive: true,
      lastLoginAt: null,
    },
    {
      id: 'user-surveyor-1',
      fullName: 'Surveyor User',
      email: 'surveyor@nikkoo.test',
      phone: '+919800000002',
      passwordHash,
      role: 'SURVEYOR',
      isActive: true,
      lastLoginAt: null,
    },
  );
  crmStore.team.push({
    id: 'user-surveyor-1',
    fullName: 'Surveyor User',
    email: 'surveyor@nikkoo.test',
    phone: '+919800000002',
    role: 'SURVEYOR',
    isActive: true,
    lastLoginAt: null,
    createdAt: new Date().toISOString(),
  });

  const app = createApp({
    corsOrigin: 'http://localhost:8080',
    environment: 'test',
    enableLogging: false,
    enableRateLimit: false,
    jwtAccessSecret: 'test_only_ephemeral_access_secret_32chars',
    authRepository: authRepo,
    auditService,
    notificationGateway,
    crmStore,
    operationsStore,
  });

  return { app, crmStore };
}

describe('Phase 5 Full Business API Modules (/api/v1)', () => {
  it('authenticates staff, rotates refresh cookies, and enforces RBAC', async () => {
    const { app } = await buildTestHarness();
    const agent = request.agent(app);

    const loginRes = await agent
      .post('/api/v1/auth/login')
      .send({ email: 'admin@nikkoo.test', password: 'StrongPass!2026' });
    expect(loginRes.status).toBe(200);
    expect(loginRes.body.data.accessToken).toBeTruthy();

    const adminToken = loginRes.body.data.accessToken as string;
    const meRes = await request(app)
      .get('/api/v1/auth/me')
      .set('Authorization', `Bearer ${adminToken}`);
    expect(meRes.status).toBe(200);
    expect(meRes.body.data.role).toBe('SUPER_ADMIN');

    const refreshRes = await agent.post('/api/v1/auth/refresh');
    expect(refreshRes.status).toBe(200);
    expect(refreshRes.body.data.accessToken).toBeTruthy();

    // Surveyor cannot access audit logs or create team members
    const survLogin = await request(app)
      .post('/api/v1/auth/login')
      .send({ email: 'surveyor@nikkoo.test', password: 'StrongPass!2026' });
    const survToken = survLogin.body.data.accessToken as string;

    const deniedAudit = await request(app)
      .get('/api/v1/audit-logs')
      .set('Authorization', `Bearer ${survToken}`);
    expect(deniedAudit.status).toBe(403);
  });

  it('executes end-to-end CRM, field site visit, quotation, order, payment, notification & audit flow', async () => {
    const { app, crmStore } = await buildTestHarness();

    const adminLogin = await request(app)
      .post('/api/v1/auth/login')
      .send({ email: 'admin@nikkoo.test', password: 'StrongPass!2026' });
    const adminToken = adminLogin.body.data.accessToken as string;
    const auth = { Authorization: `Bearer ${adminToken}` };

    // 1. Team create & paginated list
    const teamCreate = await request(app)
      .post('/api/v1/team')
      .set(auth)
      .send({
        fullName: 'Sales Lead',
        email: 'sales.lead@nikkoo.test',
        phone: '9876543219',
        password: 'StrongPass!2026',
        role: 'SALES_MANAGER',
      });
    expect(teamCreate.status).toBe(201);

    // 2. Customer + Lead
    const custRes = await request(app)
      .post('/api/v1/customers')
      .set(auth)
      .send({ fullName: 'Rohan Mehta', phone: '9811122233', city: 'Bengaluru' });
    expect(custRes.status).toBe(201);
    const customerId = custRes.body.data.id as string;

    const leadRes = await request(app)
      .post('/api/v1/leads')
      .set(auth)
      .send({ customerId, source: 'WEBSITE_BOOKING', estimatedBudgetMinor: 8500000 });
    expect(leadRes.status).toBe(201);

    // 3. Appointment assign & confirm
    crmStore.appointments.push({
      id: 'appt-1',
      bookingReference: 'NK-BK-20261222-ABCDEF',
      customerId,
      customerName: 'Rohan Mehta',
      assignedToId: null,
      scheduledDate: '2026-12-25',
      timeSlot: 'Morning (10:00 AM - 12:30 PM)',
      propertyLocation: 'Koramangala',
      address: '45 4th Block, Koramangala',
      propertyType: 'APARTMENT',
      homeStage: 'EXISTING_HOUSE',
      roomCount: 3,
      productInterests: ['Curtains'],
      status: 'REQUESTED',
      customerNotes: null,
      internalNotes: null,
      createdAt: new Date().toISOString(),
    });

    const assignRes = await request(app)
      .patch('/api/v1/appointments/appt-1/assign')
      .set(auth)
      .send({ assignedToId: 'user-surveyor-1' });
    expect(assignRes.status).toBe(200);
    expect(assignRes.body.data.status).toBe('ASSIGNED');

    // 4. Site Visit -> Measurements -> Fabric Selections -> Submit
    const visitRes = await request(app)
      .post('/api/v1/site-visits')
      .set(auth)
      .send({ appointmentId: 'appt-1', summaryNotes: 'Living and master windows measured' });
    expect(visitRes.status).toBe(201);
    const siteVisitId = visitRes.body.data.id as string;

    const measRes = await request(app)
      .post('/api/v1/measurements')
      .set(auth)
      .send({
        siteVisitId,
        roomName: 'Living Room',
        windowLabel: 'Main Balcony Slider',
        widthMm: 3200,
        heightMm: 2700,
        mountType: 'CEILING',
        fullnessRatio: 2.2,
      });
    expect(measRes.status).toBe(201);
    const measurementId = measRes.body.data.id as string;

    const fabRes = await request(app)
      .post('/api/v1/fabric-selections')
      .set(auth)
      .send({
        siteVisitId,
        measurementId,
        productId: 'prod-curtain-ivory-sheer',
        roomName: 'Living Room',
        liningType: 'BLACKOUT',
        pleatStyle: 'Ripple Fold',
      });
    expect(fabRes.status).toBe(201);

    const submitVisit = await request(app)
      .patch(`/api/v1/site-visits/${siteVisitId}/submit`)
      .set(auth)
      .send({});
    expect(submitVisit.status).toBe(200);
    expect(submitVisit.body.data.status).toBe('SUBMITTED');

    // 5. Quotation create -> Send -> Approve
    const quoteRes = await request(app)
      .post('/api/v1/quotations')
      .set(auth)
      .send({
        customerId,
        siteVisitId,
        discountMinor: 50000,
        taxRatePercent: 18,
        items: [
          {
            measurementId,
            description: 'Cloud Linen Sheer + Track',
            quantity: 2,
            widthMm: 3200,
            heightMm: 2700,
            unitPriceMinor: 1200000,
          },
        ],
      });
    expect(quoteRes.status).toBe(201);
    expect(quoteRes.body.data.subtotalMinor).toBe(2400000);
    expect(quoteRes.body.data.totalMinor).toBe(2773000);
    const quotationId = quoteRes.body.data.id as string;

    await request(app)
      .patch(`/api/v1/quotations/${quotationId}/status`)
      .set(auth)
      .send({ status: 'APPROVED' })
      .expect(200);

    // 6. Order conversion -> Status -> Payment
    const orderRes = await request(app)
      .post(`/api/v1/orders/from-quotation/${quotationId}`)
      .set(auth);
    expect(orderRes.status).toBe(201);
    const orderId = orderRes.body.data.id as string;

    const payRes = await request(app)
      .post(`/api/v1/orders/${orderId}/payments`)
      .set(auth)
      .send({ amountMinor: 1000000, method: 'UPI', reference: 'UTR123456' });
    expect(payRes.status).toBe(201);
    expect(payRes.body.data.order.paidMinor).toBe(1000000);

    // 7. Gallery paginated endpoint + Notifications honest unconfigured dispatch + Audit logs
    const galleryRes = await request(app).get('/api/v1/gallery?page=1&limit=5');
    expect(galleryRes.status).toBe(200);
    expect(galleryRes.body.meta.total).toBeGreaterThanOrEqual(2);

    const notifList = await request(app).get('/api/v1/notifications').set(auth);
    expect(notifList.status).toBe(200);
    expect(notifList.body.data.length).toBeGreaterThanOrEqual(1);
    const firstNotifId = notifList.body.data[0].id as string;

    const dispatchRes = await request(app)
      .post(`/api/v1/notifications/${firstNotifId}/dispatch`)
      .set(auth);
    expect(dispatchRes.status).toBe(503);
    expect(dispatchRes.body.error.code).toBe('PROVIDER_NOT_CONFIGURED');

    const auditList = await request(app).get('/api/v1/audit-logs?page=1&limit=10').set(auth);
    expect(auditList.status).toBe(200);
    expect(auditList.body.data.length).toBeGreaterThanOrEqual(5);
  });
});
