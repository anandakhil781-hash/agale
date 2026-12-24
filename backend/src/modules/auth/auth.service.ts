import crypto from 'node:crypto';
import argon2 from 'argon2';
import jwt from 'jsonwebtoken';
import type { PrismaClient } from '@prisma/client';
import type { StaffRole } from '../../middleware/auth.js';
import { unauthorized } from '../../utils/app-error.js';

export interface StaffAccountRecord {
  id: string;
  fullName: string;
  email: string;
  phone: string;
  passwordHash: string;
  role: StaffRole;
  isActive: boolean;
  lastLoginAt: Date | null;
}

export interface RefreshTokenRecord {
  id: string;
  userId: string;
  tokenHash: string;
  userAgent: string | null;
  expiresAt: Date;
  revokedAt: Date | null;
}

export interface AuthRepository {
  findUserByEmail(email: string): Promise<StaffAccountRecord | null>;
  findUserById(id: string): Promise<StaffAccountRecord | null>;
  updateLastLogin(userId: string): Promise<void>;
  createRefreshToken(input: {
    userId: string;
    tokenHash: string;
    userAgent: string | null;
    expiresAt: Date;
  }): Promise<RefreshTokenRecord>;
  findRefreshTokenByHash(tokenHash: string): Promise<RefreshTokenRecord | null>;
  revokeRefreshToken(id: string): Promise<void>;
  revokeAllUserRefreshTokens(userId: string): Promise<void>;
}

export class PrismaAuthRepository implements AuthRepository {
  constructor(private readonly prisma: PrismaClient) {}

  findUserByEmail(email: string): Promise<StaffAccountRecord | null> {
    return this.prisma.user.findUnique({ where: { email } }) as Promise<StaffAccountRecord | null>;
  }

  findUserById(id: string): Promise<StaffAccountRecord | null> {
    return this.prisma.user.findUnique({ where: { id } }) as Promise<StaffAccountRecord | null>;
  }

  async updateLastLogin(userId: string): Promise<void> {
    await this.prisma.user.update({
      where: { id: userId },
      data: { lastLoginAt: new Date() },
    });
  }

  createRefreshToken(input: {
    userId: string;
    tokenHash: string;
    userAgent: string | null;
    expiresAt: Date;
  }): Promise<RefreshTokenRecord> {
    return this.prisma.refreshToken.create({ data: input });
  }

  findRefreshTokenByHash(tokenHash: string): Promise<RefreshTokenRecord | null> {
    return this.prisma.refreshToken.findUnique({ where: { tokenHash } });
  }

  async revokeRefreshToken(id: string): Promise<void> {
    await this.prisma.refreshToken.update({
      where: { id },
      data: { revokedAt: new Date() },
    });
  }

  async revokeAllUserRefreshTokens(userId: string): Promise<void> {
    await this.prisma.refreshToken.updateMany({
      where: { userId, revokedAt: null },
      data: { revokedAt: new Date() },
    });
  }
}

export class InMemoryAuthRepository implements AuthRepository {
  public readonly users: StaffAccountRecord[] = [];
  public readonly refreshTokens: RefreshTokenRecord[] = [];

  async findUserByEmail(email: string): Promise<StaffAccountRecord | null> {
    return this.users.find((u) => u.email === email) ?? null;
  }

  async findUserById(id: string): Promise<StaffAccountRecord | null> {
    return this.users.find((u) => u.id === id) ?? null;
  }

  async updateLastLogin(userId: string): Promise<void> {
    const user = this.users.find((u) => u.id === userId);
    if (user) user.lastLoginAt = new Date();
  }

  async createRefreshToken(input: {
    userId: string;
    tokenHash: string;
    userAgent: string | null;
    expiresAt: Date;
  }): Promise<RefreshTokenRecord> {
    const rec: RefreshTokenRecord = {
      id: `rt_${this.refreshTokens.length + 1}`,
      revokedAt: null,
      ...input,
    };
    this.refreshTokens.push(rec);
    return rec;
  }

  async findRefreshTokenByHash(tokenHash: string): Promise<RefreshTokenRecord | null> {
    return this.refreshTokens.find((t) => t.tokenHash === tokenHash) ?? null;
  }

  async revokeRefreshToken(id: string): Promise<void> {
    const rec = this.refreshTokens.find((t) => t.id === id);
    if (rec) rec.revokedAt = new Date();
  }

  async revokeAllUserRefreshTokens(userId: string): Promise<void> {
    for (const rec of this.refreshTokens) {
      if (rec.userId === userId && rec.revokedAt === null) {
        rec.revokedAt = new Date();
      }
    }
  }
}

export interface AuthTokenConfig {
  accessSecret: string;
  accessTtl: string;
  refreshTtlDays: number;
}

export function hashRefreshToken(rawToken: string): string {
  return crypto.createHash('sha256').update(rawToken).digest('hex');
}

export class AuthService {
  constructor(
    private readonly repository: AuthRepository,
    private readonly tokenConfig: AuthTokenConfig,
  ) {}

  async login(email: string, password: string, userAgent: string | null) {
    const user = await this.repository.findUserByEmail(email);
    if (!user || !user.isActive) {
      throw unauthorized('Invalid email or password');
    }

    const valid = await argon2.verify(user.passwordHash, password);
    if (!valid) {
      throw unauthorized('Invalid email or password');
    }

    await this.repository.updateLastLogin(user.id);
    return this._issueTokenPair(user, userAgent);
  }

  async refresh(rawRefreshToken: string, userAgent: string | null) {
    const tokenHash = hashRefreshToken(rawRefreshToken);
    const existing = await this.repository.findRefreshTokenByHash(tokenHash);

    if (!existing) {
      throw unauthorized('Invalid refresh token');
    }

    if (existing.revokedAt !== null) {
      // Reuse detected — revoke all active tokens for this user
      await this.repository.revokeAllUserRefreshTokens(existing.userId);
      throw unauthorized('Refresh token has been revoked');
    }

    if (existing.expiresAt.getTime() <= Date.now()) {
      throw unauthorized('Refresh token has expired');
    }

    const user = await this.repository.findUserById(existing.userId);
    if (!user || !user.isActive) {
      throw unauthorized('Account is inactive');
    }

    await this.repository.revokeRefreshToken(existing.id);
    return this._issueTokenPair(user, userAgent);
  }

  async logout(rawRefreshToken: string | undefined): Promise<void> {
    if (!rawRefreshToken) return;
    const tokenHash = hashRefreshToken(rawRefreshToken);
    const existing = await this.repository.findRefreshTokenByHash(tokenHash);
    if (existing && existing.revokedAt === null) {
      await this.repository.revokeRefreshToken(existing.id);
    }
  }

  async getProfile(userId: string) {
    const user = await this.repository.findUserById(userId);
    if (!user || !user.isActive) {
      throw unauthorized('Account not found or inactive');
    }
    return {
      id: user.id,
      fullName: user.fullName,
      email: user.email,
      phone: user.phone,
      role: user.role,
    };
  }

  private async _issueTokenPair(user: StaffAccountRecord, userAgent: string | null) {
    const accessToken = jwt.sign(
      { email: user.email, role: user.role },
      this.tokenConfig.accessSecret,
      {
        subject: user.id,
        expiresIn: this.tokenConfig.accessTtl as jwt.SignOptions['expiresIn'],
      },
    );

    const rawRefreshToken = crypto.randomBytes(40).toString('hex');
    const tokenHash = hashRefreshToken(rawRefreshToken);
    const expiresAt = new Date(
      Date.now() + this.tokenConfig.refreshTtlDays * 24 * 60 * 60 * 1000,
    );

    await this.repository.createRefreshToken({
      userId: user.id,
      tokenHash,
      userAgent,
      expiresAt,
    });

    return {
      accessToken,
      refreshToken: rawRefreshToken,
      refreshExpiresAt: expiresAt,
      user: {
        id: user.id,
        fullName: user.fullName,
        email: user.email,
        phone: user.phone,
        role: user.role,
      },
    };
  }
}
