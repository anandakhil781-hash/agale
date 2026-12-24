import type { Prisma, PrismaClient } from '@prisma/client';

export type AnalyticsEventType =
  | 'PAGE_VIEW'
  | 'CATEGORY_VIEW'
  | 'WHATSAPP_CLICK'
  | 'BOOKING_FORM_START'
  | 'BOOKING_SUBMISSION';

export interface RecordAnalyticsEventInput {
  eventType: AnalyticsEventType;
  path: string;
  categorySlug?: string | null;
  sessionId?: string | null;
  referrer?: string | null;
  metadata?: Record<string, unknown> | null;
}

export interface AnalyticsSummaryDto {
  windowDays: number;
  websiteVisits: number;
  uniqueSessions: number;
  categoryViews: number;
  categoryBreakdown: Array<{ category: string; views: number }>;
  whatsappClicks: number;
  bookingFormStarts: number;
  bookingSubmissions: number;
  bookingConversionRatePercent: number;
  visitToBookingRatePercent: number;
}

export interface AnalyticsService {
  recordEvent(input: RecordAnalyticsEventInput): Promise<{ id: string; recordedAt: string }>;
  getSummary(windowDays?: number): Promise<AnalyticsSummaryDto>;
}

function roundPercent(numerator: number, denominator: number): number {
  if (denominator <= 0 || numerator <= 0) return 0;
  return Number(((numerator / denominator) * 100).toFixed(2));
}

export class PrismaAnalyticsService implements AnalyticsService {
  constructor(private readonly prisma: PrismaClient) {}

  async recordEvent(
    input: RecordAnalyticsEventInput,
  ): Promise<{ id: string; recordedAt: string }> {
    const row = await this.prisma.analyticsEvent.create({
      data: {
        eventType: input.eventType,
        path: input.path.slice(0, 200),
        categorySlug: input.categorySlug ? input.categorySlug.slice(0, 80) : null,
        sessionId: input.sessionId ? input.sessionId.slice(0, 80) : null,
        referrer: input.referrer ? input.referrer.slice(0, 250) : null,
        metadata: (input.metadata ?? undefined) as Prisma.InputJsonValue | undefined,
      },
    });
    return { id: row.id, recordedAt: row.createdAt.toISOString() };
  }

  async getSummary(windowDays = 30): Promise<AnalyticsSummaryDto> {
    const since = new Date(Date.now() - windowDays * 24 * 60 * 60 * 1000);
    const rows = await this.prisma.analyticsEvent.findMany({
      where: { createdAt: { gte: since } },
      select: {
        eventType: true,
        categorySlug: true,
        sessionId: true,
      },
    });

    return aggregateAnalyticsRows(rows, windowDays);
  }
}

export class InMemoryAnalyticsService implements AnalyticsService {
  public readonly events: Array<
    RecordAnalyticsEventInput & { id: string; createdAt: Date }
  > = [];

  async recordEvent(
    input: RecordAnalyticsEventInput,
  ): Promise<{ id: string; recordedAt: string }> {
    const row = {
      id: `evt_${this.events.length + 1}`,
      ...input,
      createdAt: new Date(),
    };
    this.events.push(row);
    return { id: row.id, recordedAt: row.createdAt.toISOString() };
  }

  async getSummary(windowDays = 30): Promise<AnalyticsSummaryDto> {
    const since = new Date(Date.now() - windowDays * 24 * 60 * 60 * 1000);
    const rows = this.events.filter((e) => e.createdAt >= since);
    return aggregateAnalyticsRows(rows, windowDays);
  }
}

function aggregateAnalyticsRows(
  rows: Array<{
    eventType: string;
    categorySlug?: string | null;
    sessionId?: string | null;
  }>,
  windowDays: number,
): AnalyticsSummaryDto {
  let websiteVisits = 0;
  let categoryViews = 0;
  let whatsappClicks = 0;
  let bookingFormStarts = 0;
  let bookingSubmissions = 0;
  const sessions = new Set<string>();
  const categoryMap = new Map<string, number>();

  for (const row of rows) {
    if (row.sessionId) sessions.add(row.sessionId);
    switch (row.eventType) {
      case 'PAGE_VIEW':
        websiteVisits += 1;
        break;
      case 'CATEGORY_VIEW': {
        categoryViews += 1;
        const key = row.categorySlug || 'unknown';
        categoryMap.set(key, (categoryMap.get(key) ?? 0) + 1);
        break;
      }
      case 'WHATSAPP_CLICK':
        whatsappClicks += 1;
        break;
      case 'BOOKING_FORM_START':
        bookingFormStarts += 1;
        break;
      case 'BOOKING_SUBMISSION':
        bookingSubmissions += 1;
        break;
    }
  }

  const categoryBreakdown = Array.from(categoryMap.entries())
    .map(([category, views]) => ({ category, views }))
    .sort((a, b) => b.views - a.views);

  return {
    windowDays,
    websiteVisits,
    uniqueSessions: sessions.size,
    categoryViews,
    categoryBreakdown,
    whatsappClicks,
    bookingFormStarts,
    bookingSubmissions,
    bookingConversionRatePercent: roundPercent(bookingSubmissions, bookingFormStarts),
    visitToBookingRatePercent: roundPercent(bookingSubmissions, websiteVisits),
  };
}
