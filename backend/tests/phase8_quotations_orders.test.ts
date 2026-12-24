import argon2 from 'argon2';
import request from 'supertest';
import { describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';
import { InMemoryAuthRepository } from '../src/modules/auth/auth.service.js';
import { InMemoryAuditService } from '../src/services/audit.service.js';
import { InMemoryCrmStore } from '../src/services/crm.store.js';
import { InMemoryNotificationGateway } from '../src/services/notification.service.js';
import { InMemoryOperationsStore } from '../src/services/operations.store.js';

async function buildPhase8Harness() {
  const authRepo = new InMemoryAuthRepository();
  const auditService = new InMemoryAuditService();
  const notificationGateway = new InMemoryNotificationGateway();
  const crmStore = new InMemoryCrmStore(auditService, notificationGateway);
  const operationsStore = new InMemoryOperationsStore(auditService, notificationGateway);

  const passwordHash = await argon2.hash('StrongPass!2026');
  authRepo.users.push(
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
      id: 'user-ops-1',
      fullName: 'Vikram Ops',
      email: 'ops@nikkoo.test',
      phone: '+919800000011',
      passwordHash,
      role: 'OPERATIONS',
      isActive: true,
      lastLoginAt: null,
    },
    {
      id: 'user-installer-1',
      fullName: 'Ravi Installer',
      email: 'installer@nikkoo.test',
      phone: '+919800000012',
      passwordHash,
      role: 'INSTALLER',
      isActive: true,
      lastLoginAt: null,
    },
  );
  crmStore.team.push({
    id: 'user-installer-1',
    fullName: 'Ravi Installer',
    email: 'installer@nikkoo.test',
    phone: '+919800000012',
    role: 'INSTALLER',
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

  return { app, crmStore, notificationGateway };
}

async function loginToken(
  app: ReturnType<typeof createApp>,
  email: string,
): Promise<string> {
  const res = await request(app)
    .post('/api/v1/auth/login')
    .send({ email, password: 'StrongPass!2026' });
  expect(res.status).toBe(200);
  return res.body.data.accessToken as string;
}

describe('Phase 8 Quotation & Order Management API', () => {
  it('computes exact decimal GST totals, preserves version history, locks issued quotes, generates PDF, and shares via WhatsApp/Email', async () => {
    const { app, notificationGateway } = await buildPhase8Harness();
    const salesToken = await loginToken(app, 'sales@nikkoo.test');
    const opsToken = await loginToken(app, 'ops@nikkoo.test');
    const salesAuth = { Authorization: `Bearer ${salesToken}` };
    const opsAuth = { Authorization: `Bearer ${opsToken}` };

    const custRes = await request(app)
      .post('/api/v1/customers')
      .set(salesAuth)
      .send({
        fullName: 'Kavita Deshmukh',
        phone: '9876501234',
        whatsappPhone: '9876501234',
        email: 'kavita@example.com',
        addressLine1: '18 Indiranagar 100ft Rd',
        city: 'Bengaluru',
      });
    expect(custRes.status).toBe(201);
    const customerId = custRes.body.data.id as string;

    // Decimal inputs: 2 * 1250.55 = 2501.10; + 300.00 install + 100.00 extra - 150.00 discount = 2751.10 taxable;
    // GST 18% of 2751.10 = 495.198 -> 495.20; Total = 3246.30
    const createRes = await request(app)
      .post('/api/v1/quotations')
      .set(salesAuth)
      .send({
        customerId,
        installationChargeDecimal: '300.00',
        additionalChargeDecimal: '100.00',
        discountDecimal: '150.00',
        gstRatePercent: 18,
        validUntil: '2026-12-31',
        termsAndConditions: '50% advance, 50% before dispatch.',
        items: [
          {
            productName: 'Belgian Linen Curtains',
            fabricSelectionNote: 'Warm Sand • Blackout Lining',
            roomName: 'Master Bedroom',
            windowLabel: 'Bay Window',
            description: 'Custom Pinch Pleat Linen Drape',
            quantity: 2,
            widthMm: 2800,
            heightMm: 2600,
            unitPriceDecimal: '1250.55',
          },
        ],
      });
    expect(createRes.status).toBe(201);
    const q1 = createRes.body.data;
    expect(q1.version).toBe(1);
    expect(q1.status).toBe('DRAFT');
    expect(q1.subtotalMinor).toBe(250110);
    expect(q1.taxableValueMinor).toBe(275110);
    expect(q1.taxMinor).toBe(49520);
    expect(q1.totalMinor).toBe(324630);

    // Draft quotation can be edited
    const patchDraft = await request(app)
      .patch(`/api/v1/quotations/${q1.id}`)
      .set(salesAuth)
      .send({ notes: 'Includes wooden pelmet finishing.' });
    expect(patchDraft.status).toBe(200);
    expect(patchDraft.body.data.notes).toBe('Includes wooden pelmet finishing.');

    // PDF generation returns valid PDF buffer
    const pdfRes = await request(app)
      .get(`/api/v1/quotations/${q1.id}/pdf`)
      .set(salesAuth);
    expect(pdfRes.status).toBe(200);
    expect(pdfRes.headers['content-type']).toContain('application/pdf');
    expect(pdfRes.body.subarray(0, 4).toString('utf8')).toBe('%PDF');

    // Share via WhatsApp transitions DRAFT -> SENT and queues notification
    const shareWa = await request(app)
      .post(`/api/v1/quotations/${q1.id}/share`)
      .set(salesAuth)
      .send({ channel: 'WHATSAPP' });
    expect(shareWa.status).toBe(200);
    expect(shareWa.body.data.quotation.status).toBe('SENT');
    expect(shareWa.body.data.whatsappUrl).toContain('https://wa.me/919876501234');
    expect(
      notificationGateway.logs.some(
        (n) => n.entityId === q1.id && n.channel === 'WHATSAPP',
      ),
    ).toBe(true);

    // Share via Email also returns mailtoUrl
    const shareEmail = await request(app)
      .post(`/api/v1/quotations/${q1.id}/share`)
      .set(salesAuth)
      .send({ channel: 'EMAIL' });
    expect(shareEmail.status).toBe(200);
    expect(shareEmail.body.data.mailtoUrl).toContain('mailto:kavita%40example.com');

    // Issued (SENT) quotation cannot be overwritten directly
    const immutablePatch = await request(app)
      .patch(`/api/v1/quotations/${q1.id}`)
      .set(salesAuth)
      .send({ discountMinor: 0 });
    expect(immutablePatch.status).toBe(409);
    expect(immutablePatch.body.error.code).toBe('QUOTATION_IMMUTABLE');

    // Operations user cannot access quotations endpoint (RBAC check)
    const opsDenied = await request(app).get('/api/v1/quotations').set(opsAuth);
    expect(opsDenied.status).toBe(403);

    // Create revised version v2 while keeping v1 intact
    const reviseRes = await request(app)
      .post(`/api/v1/quotations/${q1.id}/revise`)
      .set(salesAuth)
      .send({
        revisionReason: 'Customer requested additional 5% festive discount',
        discountDecimal: '250.00',
      });
    expect(reviseRes.status).toBe(201);
    const q2 = reviseRes.body.data;
    expect(q2.version).toBe(2);
    expect(q2.quoteNumber).toBe(q1.quoteNumber);
    expect(q2.parentQuotationId).toBe(q1.id);
    expect(q2.status).toBe('DRAFT');
    expect(q2.totalMinor).toBeLessThan(q1.totalMinor);

    // Both v1 and v2 are retained in revision history
    const revisionsRes = await request(app)
      .get(`/api/v1/quotations/${q2.id}/revisions`)
      .set(salesAuth);
    expect(revisionsRes.status).toBe(200);
    expect(revisionsRes.body.data).toHaveLength(2);
    expect(revisionsRes.body.data[0].version).toBe(2);
    expect(revisionsRes.body.data[1].totalMinor).toBe(324630);
  });

  it('converts approved quotation to order, tracks advance/remaining balance, production, installation & handover closure', async () => {
    const { app } = await buildPhase8Harness();
    const salesToken = await loginToken(app, 'sales@nikkoo.test');
    const opsToken = await loginToken(app, 'ops@nikkoo.test');
    const installerToken = await loginToken(app, 'installer@nikkoo.test');

    const salesAuth = { Authorization: `Bearer ${salesToken}` };
    const opsAuth = { Authorization: `Bearer ${opsToken}` };
    const installerAuth = { Authorization: `Bearer ${installerToken}` };

    const cust = await request(app)
      .post('/api/v1/customers')
      .set(salesAuth)
      .send({ fullName: 'Rohan Kulkarni', phone: '9876543210' });
    const customerId = cust.body.data.id as string;

    const quote = await request(app)
      .post('/api/v1/quotations')
      .set(salesAuth)
      .send({
        customerId,
        gstRatePercent: 18,
        items: [
          {
            description: 'Motorised Roman Blinds',
            quantity: 1,
            unitPriceDecimal: '10000.00',
          },
        ],
      });
    expect(quote.status).toBe(201);
    const quotationId = quote.body.data.id as string;
    expect(quote.body.data.totalMinor).toBe(1180000);

    // Must be approved before order conversion
    const prematureOrder = await request(app)
      .post(`/api/v1/orders/from-quotation/${quotationId}`)
      .set(opsAuth);
    expect(prematureOrder.status).toBe(400);

    await request(app)
      .patch(`/api/v1/quotations/${quotationId}/status`)
      .set(salesAuth)
      .send({ status: 'APPROVED' })
      .expect(200);

    const orderRes = await request(app)
      .post(`/api/v1/orders/from-quotation/${quotationId}`)
      .set(salesAuth);
    expect(orderRes.status).toBe(201);
    const order = orderRes.body.data;
    expect(order.status).toBe('CONFIRMED');
    expect(order.remainingBalanceMinor).toBe(1180000);

    // Advance payment 5000.00 INR
    const pay1 = await request(app)
      .post(`/api/v1/orders/${order.id}/payments`)
      .set(opsAuth)
      .send({ amountMinor: 500000, method: 'UPI', reference: 'UPI-ADV-01' });
    expect(pay1.status).toBe(201);
    expect(pay1.body.data.order.paidMinor).toBe(500000);
    expect(pay1.body.data.order.remainingBalanceMinor).toBe(680000);

    // Production -> Installation scheduled -> Installation completed -> Closed handover
    await request(app)
      .patch(`/api/v1/orders/${order.id}/status`)
      .set(opsAuth)
      .send({ status: 'PRODUCTION' })
      .expect(200);

    const schedRes = await request(app)
      .patch(`/api/v1/orders/${order.id}/status`)
      .set(opsAuth)
      .send({
        status: 'INSTALLATION_SCHEDULED',
        installerId: 'user-installer-1',
        installationDate: '2026-12-30',
      });
    expect(schedRes.status).toBe(200);
    expect(schedRes.body.data.installerId).toBe('user-installer-1');

    const installedRes = await request(app)
      .patch(`/api/v1/orders/${order.id}/status`)
      .set(installerAuth)
      .send({ status: 'INSTALLATION_COMPLETED' });
    expect(installedRes.status).toBe(200);
    expect(installedRes.body.data.installedAt).toBeTruthy();

    // Balance payment
    await request(app)
      .post(`/api/v1/orders/${order.id}/payments`)
      .set(opsAuth)
      .send({ amountMinor: 680000, method: 'BANK_TRANSFER', reference: 'NEFT-BAL' })
      .expect(201);

    const closedRes = await request(app)
      .patch(`/api/v1/orders/${order.id}/status`)
      .set(opsAuth)
      .send({
        status: 'CLOSED',
        handoverReceivedBy: 'Rohan Kulkarni',
        handoverNotes: 'Motor calibration verified and remote handed over.',
      });
    expect(closedRes.status).toBe(200);
    expect(closedRes.body.data.handoverAt).toBeTruthy();
    expect(closedRes.body.data.handoverReceivedBy).toBe('Rohan Kulkarni');
    expect(closedRes.body.data.remainingBalanceMinor).toBe(0);

    const paymentsList = await request(app)
      .get(`/api/v1/orders/${order.id}/payments`)
      .set(opsAuth);
    expect(paymentsList.status).toBe(200);
    expect(paymentsList.body.data).toHaveLength(2);
  });
});
