import crypto from 'node:crypto';
import type { Prisma, PrismaClient } from '@prisma/client';
import { AppError } from '../utils/app-error.js';
import { logger } from '../utils/logger.js';
import {
  renderNotificationTemplate,
  resolveTemplateKey,
  type RenderedTemplate,
  type TemplateAudience,
} from './notification-templates.js';

export type NotificationChannel = 'WHATSAPP' | 'EMAIL';
export type NotificationStatus =
  | 'PENDING'
  | 'SENT'
  | 'DELIVERED'
  | 'READ'
  | 'FAILED'
  | 'SKIPPED_OPT_OUT';

export interface QueueNotificationInput {
  customerId?: string | null;
  audience?: TemplateAudience;
  channel: NotificationChannel;
  templateKey: string;
  recipient: string;
  entityType?: string;
  entityId?: string;
  dedupeKey?: string;
  customerOptedIn?: boolean;
  payload?: Record<string, unknown>;
}

export interface NotificationRecord {
  id: string;
  customerId: string | null;
  audience: TemplateAudience;
  channel: NotificationChannel;
  templateKey: string;
  recipient: string;
  entityType: string | null;
  entityId: string | null;
  dedupeKey: string | null;
  status: NotificationStatus;
  providerName: string | null;
  providerMessageId: string | null;
  errorMessage: string | null;
  renderedSubject: string | null;
  renderedBody: string | null;
  payload: Record<string, unknown> | null;
  attempts: number;
  maxAttempts: number;
  lastAttemptAt: Date | null;
  nextRetryAt: Date | null;
  sentAt: Date | null;
  deliveredAt: Date | null;
  readAt: Date | null;
  createdAt: Date;
}

export interface ProviderSendResult {
  providerName: string;
  providerMessageId: string;
  status: 'SENT' | 'DELIVERED';
}

export interface NotificationTransport {
  readonly providerName: string;
  isConfigured(): boolean;
  send(record: NotificationRecord, rendered: RenderedTemplate): Promise<ProviderSendResult>;
}

export interface NotificationGateway {
  queue(input: QueueNotificationInput): Promise<NotificationRecord>;
  dispatchById(id: string): Promise<NotificationRecord>;
  retryDue(limit?: number): Promise<{ processed: number; sent: number; failed: number }>;
  applyProviderWebhook(input: {
    providerMessageId: string;
    status: 'SENT' | 'DELIVERED' | 'READ' | 'FAILED';
    errorMessage?: string;
  }): Promise<NotificationRecord | null>;
  getProviderStatus(): {
    whatsapp: { configured: boolean; provider: string };
    email: { configured: boolean; provider: string };
  };
}

export function hasWhatsAppConfig(): boolean {
  return Boolean(
    process.env.WHATSAPP_PHONE_NUMBER_ID?.trim() &&
      process.env.WHATSAPP_ACCESS_TOKEN?.trim(),
  );
}

export function hasEmailConfig(): boolean {
  return Boolean(process.env.RESEND_API_KEY?.trim());
}

export function normalizeWhatsAppDigits(rawPhone: string): string {
  const digits = rawPhone.replace(/\D/g, '');
  if (digits.length === 10) return `91${digits}`;
  return digits;
}

export function verifyWhatsAppWebhookSignature(
  rawBody: string | Buffer,
  signatureHeader: string | undefined,
  appSecret: string | undefined,
): boolean {
  if (!appSecret || !signatureHeader) return false;
  const expected =
    'sha256=' +
    crypto.createHmac('sha256', appSecret).update(rawBody).digest('hex');
  const a = Buffer.from(expected, 'utf8');
  const b = Buffer.from(signatureHeader, 'utf8');
  if (a.length !== b.length) return false;
  return crypto.timingSafeEqual(a, b);
}

export class WhatsAppCloudTransport implements NotificationTransport {
  readonly providerName = 'WHATSAPP_CLOUD_API';

  isConfigured(): boolean {
    return hasWhatsAppConfig();
  }

  async send(
    record: NotificationRecord,
    rendered: RenderedTemplate,
  ): Promise<ProviderSendResult> {
    const phoneNumberId = process.env.WHATSAPP_PHONE_NUMBER_ID?.trim() ?? '';
    const accessToken = process.env.WHATSAPP_ACCESS_TOKEN?.trim() ?? '';
    const apiBase =
      process.env.WHATSAPP_API_URL?.trim() || 'https://graph.facebook.com/v22.0';
    if (!phoneNumberId || !accessToken) {
      throw new AppError(
        503,
        'PROVIDER_NOT_CONFIGURED',
        'WHATSAPP provider credentials are not configured.',
      );
    }

    const to = normalizeWhatsAppDigits(record.recipient);
    const bodyPayload = {
      messaging_product: 'whatsapp',
      to,
      type: 'template',
      template: {
        name: rendered.whatsappTemplateName,
        language: { code: 'en_IN' },
        components:
          rendered.templateParams.length > 0
            ? [
                {
                  type: 'body',
                  parameters: rendered.templateParams.map((text) => ({
                    type: 'text',
                    text,
                  })),
                },
              ]
            : undefined,
      },
    };

    const response = await fetch(`${apiBase}/${phoneNumberId}/messages`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${accessToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(bodyPayload),
    });

    const json = (await response.json().catch(() => ({}))) as {
      messages?: Array<{ id?: string }>;
      error?: { message?: string };
    };

    if (!response.ok || !json.messages?.[0]?.id) {
      throw new Error(
        json.error?.message || `WhatsApp API failed with HTTP ${response.status}`,
      );
    }

    // Meta Cloud API accepts the message for delivery; final DELIVERED status comes via webhook.
    return {
      providerName: this.providerName,
      providerMessageId: json.messages[0].id,
      status: 'SENT',
    };
  }
}

export class ResendEmailTransport implements NotificationTransport {
  readonly providerName = 'RESEND_EMAIL_API';

  isConfigured(): boolean {
    return hasEmailConfig();
  }

  async send(
    record: NotificationRecord,
    rendered: RenderedTemplate,
  ): Promise<ProviderSendResult> {
    const apiKey = process.env.RESEND_API_KEY?.trim() ?? '';
    const from =
      process.env.EMAIL_FROM?.trim() || 'Nikkoo Curtains <no-reply@nikkoocurtains.com>';
    if (!apiKey) {
      throw new AppError(
        503,
        'PROVIDER_NOT_CONFIGURED',
        'EMAIL provider credentials are not configured.',
      );
    }

    const response = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${apiKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        from,
        to: [record.recipient],
        subject: rendered.subject,
        text: rendered.body,
        html: rendered.htmlBody,
      }),
    });

    const json = (await response.json().catch(() => ({}))) as {
      id?: string;
      message?: string;
    };

    if (!response.ok || !json.id) {
      throw new Error(json.message || `Email API failed with HTTP ${response.status}`);
    }

    return {
      providerName: this.providerName,
      providerMessageId: json.id,
      status: 'SENT',
    };
  }
}

/**
 * Explicit Sandbox Transport for integration verification before live provider activation.
 * Captures outgoing template sends in memory and marks SENT (never DELIVERED without webhook confirmation).
 */
export class SandboxNotificationTransport implements NotificationTransport {
  public readonly dispatched: Array<{
    notificationId: string;
    providerMessageId: string;
    recipient: string;
    rendered: RenderedTemplate;
    sentAt: Date;
  }> = [];

  constructor(
    public readonly providerName: string,
    private readonly shouldFailOnce = false,
  ) {}

  private failedIds = new Set<string>();

  isConfigured(): boolean {
    return true;
  }

  async send(
    record: NotificationRecord,
    rendered: RenderedTemplate,
  ): Promise<ProviderSendResult> {
    if (this.shouldFailOnce && !this.failedIds.has(record.id)) {
      this.failedIds.add(record.id);
      throw new Error('Simulated sandbox transient provider error');
    }
    const providerMessageId = `sbx_${crypto.randomBytes(6).toString('hex')}`;
    this.dispatched.push({
      notificationId: record.id,
      providerMessageId,
      recipient: record.recipient,
      rendered,
      sentAt: new Date(),
    });
    return {
      providerName: this.providerName,
      providerMessageId,
      status: 'SENT',
    };
  }
}

function buildDefaultDedupeKey(input: QueueNotificationInput, templateKey: string): string | null {
  if (input.dedupeKey) return input.dedupeKey;
  if (input.entityType && input.entityId) {
    return `${input.channel}:${templateKey}:${input.entityType}:${input.entityId}:${input.recipient}`;
  }
  return null;
}

export class PrismaNotificationGateway implements NotificationGateway {
  constructor(
    private readonly prisma: PrismaClient,
    private readonly transports: {
      whatsapp?: NotificationTransport;
      email?: NotificationTransport;
    } = {},
  ) {}

  private get whatsappTransport(): NotificationTransport {
    return this.transports.whatsapp ?? new WhatsAppCloudTransport();
  }

  private get emailTransport(): NotificationTransport {
    return this.transports.email ?? new ResendEmailTransport();
  }

  getProviderStatus() {
    return {
      whatsapp: {
        configured: this.whatsappTransport.isConfigured(),
        provider: this.whatsappTransport.providerName,
      },
      email: {
        configured: this.emailTransport.isConfigured(),
        provider: this.emailTransport.providerName,
      },
    };
  }

  async queue(input: QueueNotificationInput): Promise<NotificationRecord> {
    const resolvedKey = resolveTemplateKey(input.templateKey);
    const rendered = renderNotificationTemplate(
      resolvedKey,
      input.channel,
      input.payload ?? {},
    );
    const audience = input.audience ?? rendered.audience;
    const dedupeKey = buildDefaultDedupeKey(input, resolvedKey);

    if (dedupeKey) {
      const existing = await this.prisma.notificationLog.findFirst({
        where: {
          dedupeKey,
          status: { in: ['PENDING', 'SENT', 'DELIVERED', 'READ'] },
        },
        orderBy: { createdAt: 'desc' },
      });
      if (existing) {
        return existing as unknown as NotificationRecord;
      }
    }

    let optedIn = input.customerOptedIn;
    if (optedIn === undefined && audience === 'CUSTOMER' && input.customerId) {
      const cust = await this.prisma.customer.findUnique({
        where: { id: input.customerId },
        select: { whatsappOptIn: true, emailOptIn: true },
      });
      if (cust) {
        const flag = input.channel === 'WHATSAPP' ? cust.whatsappOptIn : cust.emailOptIn;
        if (flag === false && input.customerId) {
          // Allow system-created customers without consent to queue only if explicitly configured?
          // If customer explicitly opted out or never opted in, mark SKIPPED_OPT_OUT when optedIn is false.
          optedIn = flag;
        }
      }
    }

    const shouldSkipOptOut = audience === 'CUSTOMER' && optedIn === false;

    const row = await this.prisma.notificationLog.create({
      data: {
        customerId: input.customerId ?? null,
        audience,
        channel: input.channel,
        templateKey: resolvedKey,
        recipient: input.recipient,
        entityType: input.entityType ?? null,
        entityId: input.entityId ?? null,
        dedupeKey,
        status: shouldSkipOptOut ? 'SKIPPED_OPT_OUT' : 'PENDING',
        errorMessage: shouldSkipOptOut
          ? `Customer has not opted in to ${input.channel} notifications`
          : null,
        renderedSubject: rendered.subject,
        renderedBody: rendered.body,
        payload: (input.payload ?? undefined) as Prisma.InputJsonValue | undefined,
      },
    });
    return row as unknown as NotificationRecord;
  }

  async dispatchById(id: string): Promise<NotificationRecord> {
    const existing = await this.prisma.notificationLog.findUnique({ where: { id } });
    if (!existing) {
      throw new AppError(404, 'NOT_FOUND', `Notification "${id}" not found`);
    }

    const transport =
      existing.channel === 'WHATSAPP' ? this.whatsappTransport : this.emailTransport;

    if (!transport.isConfigured()) {
      await this.prisma.notificationLog.update({
        where: { id },
        data: {
          attempts: { increment: 1 },
          lastAttemptAt: new Date(),
          errorMessage: `${existing.channel} provider credentials are not configured`,
        },
      });
      throw new AppError(
        503,
        'PROVIDER_NOT_CONFIGURED',
        `${existing.channel} provider credentials are not configured. Set the required environment variables to enable live dispatch.`,
      );
    }

    if (existing.status === 'SKIPPED_OPT_OUT') {
      throw new AppError(
        422,
        'CONSENT_REQUIRED',
        `Cannot send ${existing.channel} message without customer opt-in consent.`,
      );
    }

    const rendered = renderNotificationTemplate(
      existing.templateKey,
      existing.channel as NotificationChannel,
      (existing.payload as Record<string, unknown> | null) ?? {},
    );

    try {
      const result = await transport.send(
        existing as unknown as NotificationRecord,
        rendered,
      );
      const now = new Date();
      const updated = await this.prisma.notificationLog.update({
        where: { id },
        data: {
          status: result.status,
          providerName: result.providerName,
          providerMessageId: result.providerMessageId,
          attempts: { increment: 1 },
          lastAttemptAt: now,
          sentAt: now,
          nextRetryAt: null,
          errorMessage: null,
        },
      });
      return updated as unknown as NotificationRecord;
    } catch (err) {
      const nextAttempts = existing.attempts + 1;
      const exhausted = nextAttempts >= existing.maxAttempts;
      const backoffMs = 60_000 * Math.pow(2, nextAttempts - 1);
      const message = err instanceof Error ? err.message : 'Notification dispatch failed';
      logger.error({ err, notificationId: id }, 'Notification dispatch failed');

      await this.prisma.notificationLog.update({
        where: { id },
        data: {
          attempts: nextAttempts,
          lastAttemptAt: new Date(),
          status: exhausted ? 'FAILED' : 'PENDING',
          nextRetryAt: exhausted ? null : new Date(Date.now() + backoffMs),
          errorMessage: message,
        },
      });
      throw new AppError(502, 'PROVIDER_DELIVERY_FAILED', message);
    }
  }

  async retryDue(limit = 25) {
    const due = await this.prisma.notificationLog.findMany({
      where: {
        status: 'PENDING',
        attempts: { gt: 0 },
        OR: [{ nextRetryAt: null }, { nextRetryAt: { lte: new Date() } }],
      },
      orderBy: { createdAt: 'asc' },
      take: limit,
    });
    let sent = 0;
    let failed = 0;
    for (const row of due) {
      if (row.attempts >= row.maxAttempts) continue;
      try {
        await this.dispatchById(row.id);
        sent += 1;
      } catch {
        failed += 1;
      }
    }
    return { processed: due.length, sent, failed };
  }

  async applyProviderWebhook(input: {
    providerMessageId: string;
    status: 'SENT' | 'DELIVERED' | 'READ' | 'FAILED';
    errorMessage?: string;
  }): Promise<NotificationRecord | null> {
    const existing = await this.prisma.notificationLog.findFirst({
      where: { providerMessageId: input.providerMessageId },
    });
    if (!existing) return null;

    const now = new Date();
    const updated = await this.prisma.notificationLog.update({
      where: { id: existing.id },
      data: {
        status: input.status,
        ...(input.status === 'DELIVERED' ? { deliveredAt: now } : {}),
        ...(input.status === 'READ'
          ? { deliveredAt: existing.deliveredAt ?? now, readAt: now }
          : {}),
        ...(input.errorMessage ? { errorMessage: input.errorMessage } : {}),
      },
    });
    return updated as unknown as NotificationRecord;
  }
}

export class InMemoryNotificationGateway implements NotificationGateway {
  public readonly logs: NotificationRecord[] = [];
  private readonly whatsappTransport: NotificationTransport;
  private readonly emailTransport: NotificationTransport;

  constructor(options?: {
    whatsappTransport?: NotificationTransport;
    emailTransport?: NotificationTransport;
  }) {
    this.whatsappTransport =
      options?.whatsappTransport ?? new WhatsAppCloudTransport();
    this.emailTransport = options?.emailTransport ?? new ResendEmailTransport();
  }

  getProviderStatus() {
    return {
      whatsapp: {
        configured: this.whatsappTransport.isConfigured(),
        provider: this.whatsappTransport.providerName,
      },
      email: {
        configured: this.emailTransport.isConfigured(),
        provider: this.emailTransport.providerName,
      },
    };
  }

  async queue(input: QueueNotificationInput): Promise<NotificationRecord> {
    const resolvedKey = resolveTemplateKey(input.templateKey);
    const rendered = renderNotificationTemplate(
      resolvedKey,
      input.channel,
      input.payload ?? {},
    );
    const audience = input.audience ?? rendered.audience;
    const dedupeKey = buildDefaultDedupeKey(input, resolvedKey);

    if (dedupeKey) {
      const existing = this.logs.find(
        (l) =>
          l.dedupeKey === dedupeKey &&
          ['PENDING', 'SENT', 'DELIVERED', 'READ'].includes(l.status),
      );
      if (existing) {
        return existing;
      }
    }

    const shouldSkipOptOut =
      audience === 'CUSTOMER' && input.customerOptedIn === false;

    const record: NotificationRecord = {
      id: `ntf_${this.logs.length + 1}`,
      customerId: input.customerId ?? null,
      audience,
      channel: input.channel,
      templateKey: resolvedKey,
      recipient: input.recipient,
      entityType: input.entityType ?? null,
      entityId: input.entityId ?? null,
      dedupeKey,
      status: shouldSkipOptOut ? 'SKIPPED_OPT_OUT' : 'PENDING',
      providerName: null,
      providerMessageId: null,
      errorMessage: shouldSkipOptOut
        ? `Customer has not opted in to ${input.channel} notifications`
        : null,
      renderedSubject: rendered.subject,
      renderedBody: rendered.body,
      payload: input.payload ?? null,
      attempts: 0,
      maxAttempts: 3,
      lastAttemptAt: null,
      nextRetryAt: null,
      sentAt: null,
      deliveredAt: null,
      readAt: null,
      createdAt: new Date(),
    };
    this.logs.unshift(record);
    return record;
  }

  async dispatchById(id: string): Promise<NotificationRecord> {
    const found = this.logs.find((l) => l.id === id);
    if (!found) {
      throw new AppError(404, 'NOT_FOUND', `Notification "${id}" not found`);
    }

    const transport =
      found.channel === 'WHATSAPP' ? this.whatsappTransport : this.emailTransport;

    if (!transport.isConfigured()) {
      found.attempts += 1;
      found.lastAttemptAt = new Date();
      found.errorMessage = `${found.channel} provider credentials are not configured`;
      throw new AppError(
        503,
        'PROVIDER_NOT_CONFIGURED',
        `${found.channel} provider credentials are not configured.`,
      );
    }

    if (found.status === 'SKIPPED_OPT_OUT') {
      throw new AppError(
        422,
        'CONSENT_REQUIRED',
        `Cannot send ${found.channel} message without customer opt-in consent.`,
      );
    }

    const rendered = renderNotificationTemplate(
      found.templateKey,
      found.channel,
      found.payload ?? {},
    );

    try {
      const result = await transport.send(found, rendered);
      const now = new Date();
      found.attempts += 1;
      found.lastAttemptAt = now;
      found.sentAt = now;
      found.status = result.status;
      found.providerName = result.providerName;
      found.providerMessageId = result.providerMessageId;
      found.nextRetryAt = null;
      found.errorMessage = null;
      return found;
    } catch (err) {
      const message = err instanceof Error ? err.message : 'Notification dispatch failed';
      found.attempts += 1;
      found.lastAttemptAt = new Date();
      found.errorMessage = message;
      if (found.attempts >= found.maxAttempts) {
        found.status = 'FAILED';
        found.nextRetryAt = null;
      } else {
        const backoffMs = 60_000 * Math.pow(2, found.attempts - 1);
        found.nextRetryAt = new Date(Date.now() + backoffMs);
      }
      logger.error({ err, notificationId: id }, 'Notification dispatch failed');
      throw new AppError(502, 'PROVIDER_DELIVERY_FAILED', message);
    }
  }

  async retryDue(limit = 25) {
    const now = new Date();
    const due = this.logs
      .filter(
        (l) =>
          l.status === 'PENDING' &&
          l.attempts > 0 &&
          l.attempts < l.maxAttempts &&
          (l.nextRetryAt == null || l.nextRetryAt <= now),
      )
      .slice(0, limit);
    let sent = 0;
    let failed = 0;
    for (const item of due) {
      try {
        await this.dispatchById(item.id);
        sent += 1;
      } catch {
        failed += 1;
      }
    }
    return { processed: due.length, sent, failed };
  }

  async applyProviderWebhook(input: {
    providerMessageId: string;
    status: 'SENT' | 'DELIVERED' | 'READ' | 'FAILED';
    errorMessage?: string;
  }): Promise<NotificationRecord | null> {
    const found = this.logs.find((l) => l.providerMessageId === input.providerMessageId);
    if (!found) return null;
    const now = new Date();
    found.status = input.status;
    if (input.status === 'DELIVERED') {
      found.deliveredAt = now;
    } else if (input.status === 'READ') {
      found.deliveredAt ??= now;
      found.readAt = now;
    }
    if (input.errorMessage) found.errorMessage = input.errorMessage;
    return found;
  }
}
