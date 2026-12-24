import type { NextFunction, Request, Response } from 'express';
import jwt from 'jsonwebtoken';
import { forbidden, unauthorized } from '../utils/app-error.js';

export type StaffRole =
  | 'SUPER_ADMIN'
  | 'SALES_MANAGER'
  | 'OPERATIONS'
  | 'TEAM_MEMBER'
  | 'SURVEYOR'
  | 'INSTALLER';

export interface AuthUserContext {
  userId: string;
  email: string;
  role: StaffRole;
}

declare global {
  namespace Express {
    interface Request {
      authUser?: AuthUserContext;
    }
  }
}

export function createAuthMiddleware(accessSecret: string) {
  return (req: Request, _res: Response, next: NextFunction): void => {
    const authHeader = req.header('authorization');
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      next(unauthorized('Missing bearer access token'));
      return;
    }

    const token = authHeader.slice(7).trim();
    if (!token) {
      next(unauthorized('Empty bearer token'));
      return;
    }

    try {
      const payload = jwt.verify(token, accessSecret) as jwt.JwtPayload;
      if (!payload.sub || !payload.role || !payload.email) {
        next(unauthorized('Invalid access token claims'));
        return;
      }
      req.authUser = {
        userId: String(payload.sub),
        email: String(payload.email),
        role: String(payload.role) as StaffRole,
      };
      next();
    } catch {
      next(unauthorized('Invalid or expired access token'));
    }
  };
}

export function requireRole(...allowedRoles: StaffRole[]) {
  return (req: Request, _res: Response, next: NextFunction): void => {
    if (!req.authUser) {
      next(unauthorized());
      return;
    }
    if (!allowedRoles.includes(req.authUser.role)) {
      next(forbidden('Your role does not have permission for this operation'));
      return;
    }
    next();
  };
}
