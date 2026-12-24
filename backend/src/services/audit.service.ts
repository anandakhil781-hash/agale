import type { Prisma, PrismaClient } from '@prisma/client';

export interface AuditEntryInput {
  actorId?: string | null;
  action: string;
  entityType: string;
  entityId: string;
  changes?: Record<string, unknown>;
  ipAddress?: string | null;
}

export interface AuditLogRecord extends AuditEntryInput {
  id: string;
  createdAt: Date;
}

export interface AuditService {
  record(entry: AuditEntryInput): Promise<void>;
}

export class PrismaAuditService implements AuditService {
  constructor(private readonly prisma: PrismaClient) {}

  async record(entry: AuditEntryInput): Promise<void> {
    await this.prisma.auditLog.create({
      data: {
        actorId: entry.actorId ?? null,
        action: entry.action,
        entityType: entry.entityType,
        entityId: entry.entityId,
        changes: (entry.changes ?? undefined) as Prisma.InputJsonValue | undefined,
        ipAddress: entry.ipAddress ?? null,
      },
    });
  }
}

export class InMemoryAuditService implements AuditService {
  public readonly entries: AuditLogRecord[] = [];

  async record(entry: AuditEntryInput): Promise<void> {
    this.entries.unshift({
      id: `aud_${this.entries.length + 1}`,
      ...entry,
      createdAt: new Date(),
    });
  }
}
