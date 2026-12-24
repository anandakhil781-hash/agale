import request from 'supertest';
import { describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';

function futureIsoDate(daysFromToday = 2): string {
  const dt = new Date(Date.now() + daysFromToday * 24 * 60 * 60 * 1000);
  return dt.toISOString().slice(0, 10);
}

function validPayload(overrides: Record<string, unknown> = {}) {
  return {
    fullName: 'Ananya Rao',
    mobileNumber: '98765 43210',
    whatsappNumber: '+919876543210',
    email: 'ananya@example.com',
    propertyLocation: 'Indiranagar, Bengaluru',
    completeAddress: '12 Palm Grove, 100ft Road, Indiranagar',
    dwellingType: 'APARTMENT',
    homeStage: 'NEW_HOUSE',
    roomCount: 4,
    productInterests: ['Curtains', 'Roman blinds'],
    preferredDate: futureIsoDate(3),
    preferredTimeSlot: 'Morning (10:00 AM - 12:30 PM)',
    additionalComments: 'Looking for living room sheers and blackout curtains',
    approximateBudget: '₹60,000 – ₹1,20,000',
    designReferences: 'Warm ivory and pastel sage palette',
    roomPhotoTokens: [],
    consentAccepted: true,
    ...overrides,
  };
}

describe('Bookings API (/api/bookings)', () => {
  it('validates Indian mobile numbers and consent before persisting', async () => {
    const app = createApp({
      corsOrigin: 'http://localhost:8080',
      environment: 'test',
      enableLogging: false,
      enableRateLimit: false,
    });

    const badMobile = await request(app)
      .post('/api/bookings')
      .send(validPayload({ mobileNumber: '1234567890' }));
    expect(badMobile.status).toBe(400);
    expect(badMobile.body.error.code).toBe('VALIDATION_ERROR');

    const noConsent = await request(app)
      .post('/api/bookings')
      .send(validPayload({ consentAccepted: false }));
    expect(noConsent.status).toBe(400);
  });

  it('creates booking in REQUESTED status, enforces idempotency and duplicate protection, and omits internal IDs', async () => {
    const app = createApp({
      corsOrigin: 'http://localhost:8080',
      environment: 'test',
      enableLogging: false,
      enableRateLimit: false,
    });

    const payload = validPayload();
    const first = await request(app)
      .post('/api/bookings')
      .set('Idempotency-Key', 'idem-key-12345678')
      .send(payload);

    expect(first.status).toBe(201);
    expect(first.body.data.bookingReference).toMatch(/^NK-BK-\d{8}-[A-Z0-9]{6}$/);
    expect(first.body.data.status).toBe('REQUESTED');
    expect(first.body.data.preparedNotification.status).toBe('PENDING');
    expect(first.body.data.id).toBeUndefined();
    expect(first.body.data.customerId).toBeUndefined();
    expect(first.body.data.leadId).toBeUndefined();

    // Idempotent replay returns same booking reference
    const replay = await request(app)
      .post('/api/bookings')
      .set('Idempotency-Key', 'idem-key-12345678')
      .send(payload);
    expect(replay.status).toBe(200);
    expect(replay.body.meta.replayed).toBe(true);
    expect(replay.body.data.bookingReference).toBe(first.body.data.bookingReference);

    // Separate submission for same mobile + date + slot is blocked as duplicate
    const duplicate = await request(app)
      .post('/api/bookings')
      .send(payload);
    expect(duplicate.status).toBe(409);
    expect(duplicate.body.error.code).toBe('DUPLICATE_BOOKING');

    // Reference lookup returns masked mobile and booking status
    const lookup = await request(app).get(
      `/api/bookings/reference/${first.body.data.bookingReference}`,
    );
    expect(lookup.status).toBe(200);
    expect(lookup.body.data.maskedMobile).toBe('+9198****3210');
    expect(lookup.body.data.status).toBe('REQUESTED');
    expect(lookup.body.data.id).toBeUndefined();
  });

  it('enforces slot capacity rule (max 5 bookings per slot)', async () => {
    const app = createApp({
      corsOrigin: 'http://localhost:8080',
      environment: 'test',
      enableLogging: false,
      enableRateLimit: false,
    });

    const date = futureIsoDate(5);
    for (let i = 0; i < 5; i++) {
      const mobile = `987654321${i}`;
      const res = await request(app)
        .post('/api/bookings')
        .send(validPayload({ mobileNumber: mobile, whatsappNumber: mobile, preferredDate: date }));
      expect(res.status).toBe(201);
    }

    const overflow = await request(app)
      .post('/api/bookings')
      .send(validPayload({ mobileNumber: '9876543220', whatsappNumber: '9876543220', preferredDate: date }));
    expect(overflow.status).toBe(409);
    expect(overflow.body.error.code).toBe('SLOT_UNAVAILABLE');
  });

  it('validates image magic bytes on /api/bookings/uploads', async () => {
    const app = createApp({
      corsOrigin: 'http://localhost:8080',
      environment: 'test',
      enableLogging: false,
      enableRateLimit: false,
    });

    // Real PNG header magic bytes
    const validPng = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0x00, 0x00, 0x0d]);
    const ok = await request(app)
      .post('/api/bookings/uploads')
      .attach('photos', validPng, { filename: 'living-room.png', contentType: 'image/png' });
    expect(ok.status).toBe(201);
    expect(ok.body.data[0].uploadToken).toMatch(/^upl_[a-f0-9]{32}$/);

    // Spoofed JPEG content
    const spoofed = Buffer.from('not-really-an-image-payload-text');
    const rejected = await request(app)
      .post('/api/bookings/uploads')
      .attach('photos', spoofed, { filename: 'fake.jpg', contentType: 'image/jpeg' });
    expect(rejected.status).toBe(400);
    expect(rejected.body.error.code).toBe('BAD_REQUEST');
  });
});
