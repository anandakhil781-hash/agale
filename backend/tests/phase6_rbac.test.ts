import argon2 from 'argon2';
import request from 'supertest';
import { describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';
import { InMemoryAuthRepository } from '../src/modules/auth/auth.service.js';
import { InMemoryAuditService } from '../src/services/audit.service.js';
import { InMemoryCrmStore } from '../src/services/crm.store.js';
import { InMemoryNotificationGateway } from '../src/services/notification.service.js';
import { InMemoryOperationsStore } from '../src/services/operations.store.js';

async function setupRoleHarness() {
  const authRepo = new InMemoryAuthRepository();
  const auditService = new InMemoryAuditService();
  const notificationGateway = new InMemoryNotificationGateway();
  const crmStore = new InMemoryCrmStore(auditService, notificationGateway);
  const operationsStore = new InMemoryOperationsStore(auditService, notificationGateway);
  const passwordHash = await argon2.hash('StrongPass!2026');

  const users = [
    { id: 'u-super', fullName: 'Super Admin', email: 'super@nikkoo.test', phone: '+919800000001', role: 'SUPER_ADMIN' as const },
    { id: 'u-sales', fullName: 'Sales Rep', email: 'sales@nikkoo.test', phone: '+919800000002', role: 'SALES_MANAGER' as const },
    { id: 'u-ops', fullName: 'Ops Lead', email: 'ops@nikkoo.test', phone: '+919800000003', role: 'OPERATIONS' as const },
    { id: 'u-team-1', fullName: 'Team Member 1', email: 'team1@nikkoo.test', phone: '+919800000004', role: 'TEAM_MEMBER' as const },
    { id: 'u-team-2', fullName: 'Team Member 2', email: 'team2@nikkoo.test', phone: '+919800000005', role: 'TEAM_MEMBER' as const },
  ];

  for (const u of users) {
    authRepo.users.push({ ...u, passwordHash, isActive: true, lastLoginAt: null });
    crmStore.team.push({ ...u, isActive: true, lastLoginAt: null, createdAt: new Date().toISOString() });
  }

  crmStore.customers.push({
    id: 'cust-1',
    fullName: 'Meera Nair',
    phone: '+919876500001',
    whatsappPhone: '+919876500001',
    email: 'meera@example.com',
    addressLine1: '10 Residency Rd',
    city: 'Bengaluru',
    pincode: '560025',
    notes: null,
    createdAt: new Date().toISOString(),
  });
  crmStore.leads.push({
    id: 'lead-1',
    customerId: 'cust-1',
    customerName: 'Meera Nair',
    source: 'WEBSITE_BOOKING',
    status: 'NEW',
    assignedToId: null,
    estimatedBudgetMinor: 9000000,
    notes: 'Interested in linen curtains',
    lostReason: null,
    createdAt: new Date().toISOString(),
  });
  crmStore.appointments.push(
    {
      id: 'appt-team1',
      bookingReference: 'NK-BK-20261222-T00001',
      customerId: 'cust-1',
      customerName: 'Meera Nair',
      assignedToId: 'u-team-1',
      scheduledDate: '2026-12-26',
      timeSlot: 'Morning (10:00 AM - 12:30 PM)',
      propertyLocation: 'Residency Rd',
      address: '10 Residency Rd',
      propertyType: 'APARTMENT',
      homeStage: 'NEW_HOUSE',
      roomCount: 4,
      productInterests: ['Curtains'],
      status: 'ASSIGNED',
      customerNotes: null,
      internalNotes: null,
      createdAt: new Date().toISOString(),
    },
    {
      id: 'appt-team2',
      bookingReference: 'NK-BK-20261222-T00002',
      customerId: 'cust-1',
      customerName: 'Meera Nair',
      assignedToId: 'u-team-2',
      scheduledDate: '2026-12-27',
      timeSlot: 'Afternoon (1:30 PM - 4:00 PM)',
      propertyLocation: 'Whitefield',
      address: '22 Whitefield',
      propertyType: 'VILLA',
      homeStage: 'RENOVATION',
      roomCount: 6,
      productInterests: ['Wooden blinds'],
      status: 'ASSIGNED',
      customerNotes: null,
      internalNotes: null,
      createdAt: new Date().toISOString(),
    },
  );
  operationsStore.siteVisits.push({
    id: 'visit-team2',
    appointmentId: 'appt-team2',
    surveyorId: 'u-team-2',
    status: 'IN_PROGRESS',
    summaryNotes: null,
    visitedAt: new Date().toISOString(),
    measurementCount: 0,
    fabricSelectionCount: 0,
  });
  operationsStore.orders.push({
    id: 'ord-1',
    orderNumber: 'NK-O-2026-0001',
    quotationId: 'q-1',
    customerId: 'cust-1',
    installerId: null,
    status: 'CONFIRMED',
    totalMinor: 5000000,
    paidMinor: 2000000,
    installationDate: null,
    notes: null,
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

  async function loginAs(email: string) {
    const res = await request(app)
      .post('/api/v1/auth/login')
      .send({ email, password: 'StrongPass!2026' });
    return res.body.data.accessToken as string;
  }

  return { app, loginAs };
}

describe('Phase 6 Role-Based Permissions & Dashboard API', () => {
  it('enforces backend permissions across Super Admin, Sales, Operations, and Team Member', async () => {
    const { app, loginAs } = await setupRoleHarness();
    const superTok = await loginAs('super@nikkoo.test');
    const salesTok = await loginAs('sales@nikkoo.test');
    const opsTok = await loginAs('ops@nikkoo.test');
    const team1Tok = await loginAs('team1@nikkoo.test');

    // Dashboard overview returns live counts
    const dash = await request(app)
      .get('/api/v1/dashboard/summary')
      .set('Authorization', `Bearer ${superTok}`);
    expect(dash.status).toBe(200);
    expect(dash.body.data.totalLeads).toBe(1);
    expect(dash.body.data.newEnquiries).toBe(1);
    expect(dash.body.data.upcomingAppointments).toBe(2);
    expect(dash.body.data.activeOrders).toBe(1);

    // Sales can inspect lead detail with customer history, but cannot create team or update orders
    const leadDetail = await request(app)
      .get('/api/v1/leads/lead-1')
      .set('Authorization', `Bearer ${salesTok}`);
    expect(leadDetail.status).toBe(200);
    expect(leadDetail.body.data.customer.fullName).toBe('Meera Nair');
    expect(leadDetail.body.data.appointments).toHaveLength(2);

    const salesTeamDeny = await request(app)
      .post('/api/v1/team')
      .set('Authorization', `Bearer ${salesTok}`)
      .send({
        fullName: 'X',
        email: 'x@nikkoo.test',
        phone: '9876543210',
        password: 'StrongPass!2026',
        role: 'TEAM_MEMBER',
      });
    expect(salesTeamDeny.status).toBe(403);

    const salesOrderMutDeny = await request(app)
      .patch('/api/v1/orders/ord-1/status')
      .set('Authorization', `Bearer ${salesTok}`)
      .send({ status: 'STITCHING' });
    expect(salesOrderMutDeny.status).toBe(403);

    // Operations can manage orders, but cannot access leads or assign appointments
    const opsOrderOk = await request(app)
      .patch('/api/v1/orders/ord-1/status')
      .set('Authorization', `Bearer ${opsTok}`)
      .send({ status: 'STITCHING' });
    expect(opsOrderOk.status).toBe(200);
    expect(opsOrderOk.body.data.status).toBe('STITCHING');

    const opsLeadsDeny = await request(app)
      .get('/api/v1/leads')
      .set('Authorization', `Bearer ${opsTok}`);
    expect(opsLeadsDeny.status).toBe(403);

    // Team Member sees ONLY their assigned appointments and cannot access others' appointments or site visits
    const teamAppts = await request(app)
      .get('/api/v1/appointments')
      .set('Authorization', `Bearer ${team1Tok}`);
    expect(teamAppts.status).toBe(200);
    expect(teamAppts.body.data).toHaveLength(1);
    expect(teamAppts.body.data[0].id).toBe('appt-team1');

    const teamOtherApptDeny = await request(app)
      .get('/api/v1/appointments/appt-team2')
      .set('Authorization', `Bearer ${team1Tok}`);
    expect(teamOtherApptDeny.status).toBe(403);

    const teamOtherVisitDeny = await request(app)
      .get('/api/v1/site-visits/visit-team2')
      .set('Authorization', `Bearer ${team1Tok}`);
    expect(teamOtherVisitDeny.status).toBe(403);

    // Super Admin can view team workload
    const workloadRes = await request(app)
      .get('/api/v1/team/u-team-1/workload')
      .set('Authorization', `Bearer ${superTok}`);
    expect(workloadRes.status).toBe(200);
    expect(workloadRes.body.data.appointments).toHaveLength(1);
  });
});
