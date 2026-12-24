import crypto from 'node:crypto';
import argon2 from 'argon2';
import request from 'supertest';
import { describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';
import { InMemoryAuthRepository } from '../src/modules/auth/auth.service.js';
import { InMemoryAuditService } from '../src/services/audit.service.js';
import { InMemoryCrmStore } from '../src/services/crm.store.js';
import {
  InMemoryNotificationGateway,
  SandboxNotificationTransport,
} from '../src/services/notification.service.js';
import { listNotificationTemplates } from '../src/services/notification-templates.js';
import { InMemoryOperationsStore } from '../src/services/operations.store.js';

async function buildPhase9Harness(options?: {
  withSandboxTransport?: boolean;
  failOnce?: boolean;
}) {
  const authRepo = new InMemoryAuthRepository();
  const auditService = new InMemoryAuditService();
  const whatsappSandbox = options?.withSandboxTransport
    ? new SandboxNotificationTransport('SANDBOX_WHATSAPP', options?.failOnce)
    : undefined;
  const emailSandbox = options?.withSandboxTransport
    ? new SandboxNotificationTransport('SANDBOX_EMAIL', options?.failOnce)
    : undefined;

  const notificationGateway = new InMemoryNotificationGateway({
    whatsappTransport: whatsappSandbox,
    emailTransport: emailSandbox,
  });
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
  crmStore.team.push(
    {
      id: 'user-sales-1',
      fullName: 'Asha Sales',
      email: 'sales@nikkoo.test',
      phone: '+919800000010',
      role: 'SALES_MANAGER',
      isActive: true,
      lastLoginAt: null,
      createdAt: new Date().toISOString(),
    },
    {
      id: 'user-surveyor-1',
      fullName: 'Karthik Surveyor',
      email: 'surveyor@nikkoo.test',
      phone: '+919800000013',
      role: 'SURVEYOR',
      isActive: true,
      lastLoginAt: null,
      createdAt: new Date().toISOString(),
    },
  );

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

  return {
    app,
    crmStore,
    operationsStore,
    notificationGateway,
    whatsappSandbox,
    emailSandbox,
  };
}

async function loginToken(app: ReturnType<typeof createApp>, email: string) {
  const res = await request(app)
    .post('/api/v1/auth/login')
    .send({ email, password: 'StrongPass!2026' });
  expect(res.status).toBe(200);
  return res.body.data.accessToken as string;
}

describe('Phase 9 Notifications, Consent, Maps & Authorised Calendar Integrations', () => {
  it('exposes all 8 customer and 8 internal templates and verifies delivery via sandbox + HMAC webhook', async () => {
    const { app, whatsappSandbox, emailSandbox, notificationGateway } =
      await buildPhase9Harness({ withSandboxTransport: true });
    const salesToken = await loginToken(app, 'sales@nikkoo.test');
    const auth = { Authorization: `Bearer ${salesToken}` };

    const templates = listNotificationTemplates();
    const customerTemplates = templates.filter((t) => t.audience === 'CUSTOMER');
    const internalTemplates = templates.filter((t) => t.audience === 'INTERNAL');
    expect(customerTemplates).toHaveLength(8);
    expect(internalTemplates).toHaveLength(8);

    const templatesRes = await request(app)
      .get('/api/v1/notifications/templates')
      .set(auth);
    expect(templatesRes.status).toBe(200);
    expect(templatesRes.body.data).toHaveLength(16);

    // Create opted-in customer
    const custRes = await request(app)
      .post('/api/v1/customers')
      .set(auth)
      .send({
        fullName: 'Meera Nair',
        phone: '9876500111',
        whatsappPhone: '9876500111',
        email: 'meera@example.com',
        addressLine1: '42 Lavelle Road',
        city: 'Bengaluru',
        pincode: '560001',
        whatsappOptIn: true,
        emailOptIn: true,
      });
    expect(custRes.status).toBe(201);
    const customerId = custRes.body.data.id as string;
    expect(custRes.body.data.mapDirectionsUrl).toContain('google.com/maps/search');

    // Test queuing and sandbox dispatching all 16 templates (WhatsApp + Email)
    for (const tpl of templates) {
      const channel = tpl.key === 'quotation_shared' ? 'EMAIL' : tpl.defaultChannel;
      const recipient =
        channel === 'EMAIL'
          ? 'meera@example.com'
          : tpl.audience === 'INTERNAL'
            ? '+919800000013'
            : '+919876500111';

      const queued = await request(app)
        .post('/api/v1/notifications/queue')
        .set(auth)
        .send({
          customerId: tpl.audience === 'CUSTOMER' ? customerId : null,
          audience: tpl.audience,
          channel,
          templateKey: tpl.key,
          recipient,
          entityType: 'SandboxCheck',
          entityId: tpl.key,
          payload: {
            customerName: 'Meera Nair',
            bookingReference: 'NK-BK-20261225-ABC',
            preferredDate: '2026-12-25',
            preferredTimeSlot: 'Morning',
            scheduledDate: '2026-12-25',
            timeSlot: 'Morning',
            propertyLocation: 'Bengaluru',
            address: '42 Lavelle Road',
            quoteNumber: 'NK-Q-2026-0001',
            version: '1',
            totalInr: '15000.00',
            validUntil: '2026-12-31',
            orderNumber: 'NK-O-2026-0001',
            installationDate: '2026-12-30',
            specialistName: 'Karthik Surveyor',
            appointmentId: 'appt-1',
            status: 'CONFIRMED',
          },
        });
      expect(queued.status).toBe(201);
      expect(queued.body.data.status).toBe('PENDING');

      const dispatched = await request(app)
        .post(`/api/v1/notifications/${queued.body.data.id}/dispatch`)
        .set(auth);
      expect(dispatched.status).toBe(200);
      // Must NOT mark DELIVERED until provider webhook confirms delivery
      expect(dispatched.body.data.status).toBe('SENT');
      expect(dispatched.body.data.deliveredAt).toBeNull();
    }

    expect(whatsappSandbox!.dispatched).toHaveLength(15);
    expect(emailSandbox!.dispatched).toHaveLength(1);

    // Duplicate prevention: re-queuing same dedupeKey returns existing SENT record
    const duplicateRes = await request(app)
      .post('/api/v1/notifications/queue')
      .set(auth)
      .send({
        customerId,
        audience: 'CUSTOMER',
        channel: 'WHATSAPP',
        templateKey: 'booking_confirmation',
        recipient: '+919876500111',
        entityType: 'SandboxCheck',
        entityId: 'booking_confirmation',
      });
    expect(duplicateRes.status).toBe(201);
    expect(duplicateRes.body.data.status).toBe('SENT');
    expect(
      notificationGateway.logs.filter((l) => l.templateKey === 'booking_confirmation'),
    ).toHaveLength(1);

    // Provider webhook with HMAC updates SENT -> DELIVERED
    const sentId = whatsappSandbox!.dispatched[0].providerMessageId;
    process.env.WHATSAPP_APP_SECRET = 'test_webhook_secret_123';
    const webhookPayload = {
      entry: [
        {
          changes: [
            {
              value: {
                statuses: [{ id: sentId, status: 'delivered' }],
              },
            },
          ],
        },
      ],
    };
    const sig =
      'sha256=' +
      crypto
        .createHmac('sha256', process.env.WHATSAPP_APP_SECRET)
        .update(JSON.stringify(webhookPayload))
        .digest('hex');

    await request(app)
      .post('/api/v1/notifications/webhooks/whatsapp')
      .set('x-hub-signature-256', sig)
      .send(webhookPayload)
      .expect(200);

    const updatedRecord = notificationGateway.logs.find(
      (l) => l.providerMessageId === sentId,
    );
    expect(updatedRecord?.status).toBe('DELIVERED');
    expect(updatedRecord?.deliveredAt).toBeTruthy();
    delete process.env.WHATSAPP_APP_SECRET;
  });

  it('blocks unsolicited WhatsApp messages without opt-in and supports retry handling on transient errors', async () => {
    const { app, notificationGateway } = await buildPhase9Harness({
      withSandboxTransport: true,
      failOnce: true,
    });
    const salesToken = await loginToken(app, 'sales@nikkoo.test');
    const auth = { Authorization: `Bearer ${salesToken}` };

    const cust = await request(app)
      .post('/api/v1/customers')
      .set(auth)
      .send({
        fullName: 'OptOut Customer',
        phone: '9876500222',
        whatsappOptIn: false,
        emailOptIn: true,
        email: 'opt@example.com',
      });
    const customerId = cust.body.data.id as string;

    // Customer has NOT opted in to WhatsApp -> recorded as SKIPPED_OPT_OUT and blocked from sending
    const skipped = await request(app)
      .post('/api/v1/notifications/queue')
      .set(auth)
      .send({
        customerId,
        audience: 'CUSTOMER',
        channel: 'WHATSAPP',
        templateKey: 'appointment_reminder',
        recipient: '+919876500222',
        entityType: 'Reminder',
        entityId: 'r-1',
      });
    expect(skipped.status).toBe(201);
    expect(skipped.body.data.status).toBe('SKIPPED_OPT_OUT');

    const blockedDispatch = await request(app)
      .post(`/api/v1/notifications/${skipped.body.data.id}/dispatch`)
      .set(auth);
    expect(blockedDispatch.status).toBe(422);
    expect(blockedDispatch.body.error.code).toBe('CONSENT_REQUIRED');

    // Update preferences via PATCH /customers/:id/preferences
    const prefRes = await request(app)
      .patch(`/api/v1/customers/${customerId}/preferences`)
      .set(auth)
      .send({
        whatsappOptIn: true,
        emailOptIn: true,
        preferredChannel: 'WHATSAPP',
      });
    expect(prefRes.status).toBe(200);
    expect(prefRes.body.data.whatsappOptIn).toBe(true);

    // Transient provider failure triggers backoff & retryDue succeeds on 2nd attempt
    const qOk = await request(app)
      .post('/api/v1/notifications/queue')
      .set(auth)
      .send({
        customerId,
        audience: 'CUSTOMER',
        channel: 'WHATSAPP',
        templateKey: 'appointment_reminder',
        recipient: '+919876500222',
        entityType: 'Reminder',
        entityId: 'r-2',
      });
    expect(qOk.status).toBe(201);

    const firstAttempt = await request(app)
      .post(`/api/v1/notifications/${qOk.body.data.id}/dispatch`)
      .set(auth);
    expect(firstAttempt.status).toBe(502);

    const rec = notificationGateway.logs.find((l) => l.id === qOk.body.data.id)!;
    expect(rec.attempts).toBe(1);
    expect(rec.status).toBe('PENDING');
    rec.nextRetryAt = new Date(Date.now() - 1000);

    const retryRes = await request(app)
      .post('/api/v1/notifications/retry-due')
      .set(auth);
    expect(retryRes.status).toBe(200);
    expect(retryRes.body.data.sent).toBe(1);
    expect(rec.status).toBe('SENT');
  });

  it('serves Maps directions, single-appointment .ics / Google Calendar links, and authorised team calendar feed', async () => {
    const { app, crmStore } = await buildPhase9Harness();
    const surveyorToken = await loginToken(app, 'surveyor@nikkoo.test');
    const auth = { Authorization: `Bearer ${surveyorToken}` };

    crmStore.appointments.push({
      id: 'appt-cal-1',
      bookingReference: 'NK-BK-CAL-01',
      customerId: 'cust-1',
      customerName: 'Vikram Rao',
      customerPhone: '+919811111111',
      assignedToId: 'user-surveyor-1',
      scheduledDate: '2026-12-28',
      timeSlot: 'Morning (10:00 AM - 12:30 PM)',
      propertyLocation: 'Koramangala',
      address: '21 4th Block Koramangala',
      mapDirectionsUrl:
        'https://www.google.com/maps/search/?api=1&query=21%204th%20Block%20Koramangala%2C%20Koramangala',
      propertyType: 'VILLA',
      homeStage: 'NEW_HOUSE',
      roomCount: 4,
      productInterests: ['Curtains', 'Wooden Blinds'],
      status: 'ASSIGNED',
      customerNotes: 'Gate code 4411',
      internalNotes: null,
      createdAt: new Date().toISOString(),
    });

    const linksRes = await request(app)
      .get('/api/v1/appointments/appt-cal-1/calendar-links')
      .set(auth);
    expect(linksRes.status).toBe(200);
    expect(linksRes.body.data.googleCalendarUrl).toContain('calendar.google.com/calendar/render');

    const icsRes = await request(app)
      .get('/api/v1/appointments/appt-cal-1/calendar.ics')
      .set(auth);
    expect(icsRes.status).toBe(200);
    expect(icsRes.text).toContain('BEGIN:VCALENDAR');
    expect(icsRes.text).toContain('NK-BK-CAL-01');

    // Authorised subscription feed token
    const tokenRes = await request(app)
      .post('/api/v1/integrations/calendar/token')
      .set(auth);
    expect(tokenRes.status).toBe(200);
    const feedPath = tokenRes.body.data.feedPath as string;

    const feedRes = await request(app).get(feedPath);
    expect(feedRes.status).toBe(200);
    expect(feedRes.text).toContain('Nikkoo Curtains — Karthik Surveyor');
    expect(feedRes.text).toContain('BEGIN:VEVENT');

    // Invalid token must fail
    const badFeed = await request(app).get(
      '/api/v1/integrations/calendar/feed/invalidtoken123.ics',
    );
    expect(badFeed.status).toBe(404);

    // Maps directions helper
    const mapsRes = await request(app)
      .get('/api/v1/integrations/maps/directions?address=Indiranagar,Bengaluru')
      .set(auth);
    expect(mapsRes.status).toBe(200);
    expect(mapsRes.body.data.mapDirectionsUrl).toContain('google.com/maps/search');
  });
});
