import type { Request, Response } from 'express';
import { unauthorized } from '../../utils/app-error.js';
import { asyncHandler } from '../../utils/async-handler.js';
import { loginSchema } from './auth.schemas.js';
import type { AuthService } from './auth.service.js';

export const REFRESH_COOKIE_NAME = 'nikkoo_refresh_token';

function setRefreshCookie(res: Response, token: string, expiresAt: Date): void {
  res.cookie(REFRESH_COOKIE_NAME, token, {
    httpOnly: true,
    secure: process.env.NODE_ENV === 'production',
    sameSite: 'strict',
    path: '/api/v1/auth',
    expires: expiresAt,
  });
}

export class AuthController {
  constructor(private readonly authService: AuthService) {}

  login = asyncHandler(async (req: Request, res: Response) => {
    const { email, password } = loginSchema.parse(req.body);
    const result = await this.authService.login(
      email,
      password,
      req.header('user-agent') ?? null,
    );

    setRefreshCookie(res, result.refreshToken, result.refreshExpiresAt);

    res.status(200).json({
      data: {
        accessToken: result.accessToken,
        user: result.user,
      },
    });
  });

  refresh = asyncHandler(async (req: Request, res: Response) => {
    const rawToken = req.cookies?.[REFRESH_COOKIE_NAME] as string | undefined;
    if (!rawToken) {
      throw unauthorized('Missing refresh token cookie');
    }

    const result = await this.authService.refresh(
      rawToken,
      req.header('user-agent') ?? null,
    );
    setRefreshCookie(res, result.refreshToken, result.refreshExpiresAt);

    res.status(200).json({
      data: {
        accessToken: result.accessToken,
        user: result.user,
      },
    });
  });

  logout = asyncHandler(async (req: Request, res: Response) => {
    const rawToken = req.cookies?.[REFRESH_COOKIE_NAME] as string | undefined;
    await this.authService.logout(rawToken);
    res.clearCookie(REFRESH_COOKIE_NAME, { path: '/api/v1/auth' });
    res.status(200).json({ data: { loggedOut: true } });
  });

  me = asyncHandler(async (req: Request, res: Response) => {
    if (!req.authUser) throw unauthorized();
    const profile = await this.authService.getProfile(req.authUser.userId);
    res.status(200).json({ data: profile });
  });
}
