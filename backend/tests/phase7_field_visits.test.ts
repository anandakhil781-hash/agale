import argon2 from 'argon2';
import request from 'supertest';
import { describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';
import { InMemoryAuthRepository } from '../src/modules/auth/auth.service.js';
import { InMemoryAuditService } from '../src/services/audit.service.js';
import { InMemoryCrmStore } from '../src/services/crm.store.js';
import { InMemoryNotificationGateway } from '../src/services/notification.service.js';
import { InMemoryOperationsStore } from '../src/services/operations.store.js';

async function setupFieldHarness() {
  const authRepo = new InMemoryAuthRepository();
  const auditService = new InMemoryAuditService();
  const notificationGateway = new InMemoryNotificationGateway();
  const crmStore = new InMemoryCrmStore(auditService, notificationGateway);
  const operationsStore = new InMemoryOperationsStore(auditService, notificationGateway);
  const passwordHash = await argon2.hash('StrongPass!2026');

  authRepo.users.push(
    {
      id: 'tm-1',
      fullName: 'Karthik Field',
      email: 'karthik@nikkoo.test',
      phone: '+919800000010',
      passwordHash,
      role: 'TEAM_MEMBER',
      isActive: true,
      lastLoginAt: null,
    },
    {
      id: 'tm-2',
      fullName: 'Other Field',
      email: 'other@nikkoo.test',
      phone: '+919800000011',
      passwordHash,
      role: 'TEAM_MEMBER',
      isActive: true,
      lastLoginAt: null,
    },
  );

  const today = new Date().toISOString().slice(0, 10);
  crmStore.appointments.push(
    {
      id: 'appt-own',
      bookingReference: 'NK-BK-20261222-OWN001',
      customerId: 'cust-1',
      customerName: 'Aarav Menon',
      customerPhone: '+919876543210',
      customerWhatsapp: '+919876543210',
      assignedToId: 'tm-1',
      scheduledDate: today,
      timeSlot: 'Morning (10:00 AM - 12:30 PM)',
      propertyLocation: 'Jayanagar, Bengaluru',
      address: '14 4th Block, Jayanagar',
      mapDirectionsUrl: 'https://www.google.com/maps/search/?api=1&query=Jayanagar',
      propertyType: 'APARTMENT',
      homeStage: 'NEW_HOUSE',
      roomCount: 3,
      productInterests: ['Curtains', 'Roman blinds'],
      customerPhotoKeys: ['uploads/upl_1'],
      status: 'ASSIGNED',
      customerNotes: 'Call at security gate',
      internalNotes: null,
      createdAt: new Date().toISOString(),
    },
    {
      id: 'appt-other',
      bookingReference: 'NK-BK-20261222-OTH002',
      customerId: 'cust-2',
      customerName: 'Other Client',
      assignedToId: 'tm-2',
      scheduledDate: today,
      timeSlot: 'Afternoon (1:30 PM - 4:00 PM)',
      propertyLocation: 'HSR Layout',
      address: '99 HSR Sector 2',
      propertyType: 'VILLA',
      homeStage: 'EXISTING_HOUSE',
      roomCount: 5,
      productInterests: ['Wooden blinds'],
      status: 'ASSIGNED',
      customerNotes: null,
      internalNotes: null,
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

  const login = await request(app)
    .post('/api/v1/auth/login')
    .send({ email: 'karthik@nikkoo.test', password: 'StrongPass!2026' });
  const tm1Token = login.body.data.accessToken as string;

  const login2 = await request(app)
    .post('/api/v1/auth/login')
    .send({ email: 'other@nikkoo.test', password: 'StrongPass!2026' });
  const tm2Token = login2.body.data.accessToken as string;

  return { app, tm1Token, tm2Token };
}

describe('Phase 7 Field Team & Site Visit API', () => {
  it('completes site visit workflow with multi-room unit measurements, fabric selections, photos, and ownership security', async () => {
    const { app, tm1Token, tm2Token } = await setupFieldHarness();

    // 1. Field dashboard shows only tm-1's assigned appointment
    const dash = await request(app)
      .get('/api/v1/site-visits/dashboard')
      .set('Authorization', `Bearer ${tm1Token}`);
    expect(dash.status).toBe(200);
    expect(dash.body.data.counts.todaysAppointments).toBe(1);
    expect(dash.body.data.counts.pendingVisitUpdates).toBe(1);
    expect(dash.body.data.todaysAppointments[0].id).toBe('appt-own');

    // 2. tm-1 cannot start a visit for tm-2's appointment
    const forbiddenStart = await request(app)
      .post('/api/v1/site-visits')
      .set('Authorization', `Bearer ${tm1Token}`)
      .send({ appointmentId: 'appt-other' });
    expect(forbiddenStart.status).toBe(403);

    // 3. tm-1 marks arrival on assigned appointment
    const startRes = await request(app)
      .post('/api/v1/site-visits')
      .set('Authorization', `Bearer ${tm1Token}`)
      .send({ appointmentId: 'appt-own', markArrived: true });
    expect(startRes.status).toBe(201);
    expect(startRes.body.data.arrivedAt).toBeTruthy();
    const visitId = startRes.body.data.id as string;

    // 4. tm-2 cannot add measurements or photos to tm-1's site visit
    const forbiddenMeas = await request(app)
      .post('/api/v1/measurements')
      .set('Authorization', `Bearer ${tm2Token}`)
      .send({
        siteVisitId: visitId,
        roomName: 'Living Room',
        windowLabel: 'W1',
        productRequirement: 'Curtains',
        widthValue: 100,
        heightValue: 90,
        unit: 'INCHES',
      });
    expect(forbiddenMeas.status).toBe(403);

    // 5. tm-1 adds measurements across multiple rooms/windows with inches->mm conversion
    const m1 = await request(app)
      .post('/api/v1/measurements')
      .set('Authorization', `Bearer ${tm1Token}`)
      .send({
        siteVisitId: visitId,
        roomName: 'Living Room',
        windowLabel: 'Balcony Slider',
        productRequirement: 'Curtains',
        widthValue: 120,
        heightValue: 96,
        unit: 'INCHES',
        mountType: 'CEILING',
      });
    expect(m1.status).toBe(201);
    expect(m1.body.data.widthMm).toBe(3048);
    expect(m1.body.data.heightMm).toBe(2438);
    expect(m1.body.data.productRequirement).toBe('Curtains');

    const m2 = await request(app)
      .post('/api/v1/measurements')
      .set('Authorization', `Bearer ${tm1Token}`)
      .send({
        siteVisitId: visitId,
        roomName: 'Living Room',
        windowLabel: 'Side Casement',
        productRequirement: 'Roman blinds',
        widthValue: 150,
        heightValue: 180,
        unit: 'CM',
        mountType: 'INSIDE',
      });
    expect(m2.status).toBe(201);
    expect(m2.body.data.widthMm).toBe(1500);

    // 6. Add fabric selection with colour & finish
    const fab = await request(app)
      .post('/api/v1/fabric-selections')
      .set('Authorization', `Bearer ${tm1Token}`)
      .send({
        siteVisitId: visitId,
        measurementId: m1.body.data.id,
        roomName: 'Living Room',
        fabricName: 'Cloud Linen Sheer Curtain',
        colourPreference: 'Warm Ivory',
        finishPreference: 'Matte Slub Weave',
        liningType: 'NONE',
      });
    expect(fab.status).toBe(201);

    // 7. Upload site photo (valid PNG magic bytes)
    const pngBytes = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0x00, 0x00, 0x0d]);
    const photoRes = await request(app)
      .post(`/api/v1/site-visits/${visitId}/photos`)
      .set('Authorization', `Bearer ${tm1Token}`)
      .attach('photos', pngBytes, { filename: 'window.png', contentType: 'image/png' });
    expect(photoRes.status).toBe(201);
    expect(photoRes.body.data.sitePhotoKeys).toHaveLength(1);

    // 8. Save preferences, budget & complete site visit
    const completeRes = await request(app)
      .patch(`/api/v1/site-visits/${visitId}/submit`)
      .set('Authorization', `Bearer ${tm1Token}`)
      .send({
        customerPreferences: 'Soft ivory sheers with blackout bedroom panels',
        budgetExpectation: '₹80,000',
        summaryNotes: 'Pelmet depth verified cleanly',
      });
    expect(completeRes.status).toBe(200);
    expect(completeRes.body.data.status).toBe('SUBMITTED');
    expect(completeRes.body.data.completedAt).toBeTruthy();
  });
});
