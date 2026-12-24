import rateLimit from 'express-rate-limit';

export function createBookingSubmitLimiter(maxRequests = 10) {
  return rateLimit({
    windowMs: 15 * 60 * 1000,
    max: maxRequests,
    standardHeaders: true,
    legacyHeaders: false,
    message: {
      error: {
        code: 'RATE_LIMIT_EXCEEDED',
        message: 'Too many booking requests from this network. Please wait a few minutes and try again.',
      },
    },
  });
}

export function createBookingUploadLimiter(maxRequests = 20) {
  return rateLimit({
    windowMs: 15 * 60 * 1000,
    max: maxRequests,
    standardHeaders: true,
    legacyHeaders: false,
    message: {
      error: {
        code: 'RATE_LIMIT_EXCEEDED',
        message: 'Too many photo upload attempts. Please wait a few minutes.',
      },
    },
  });
}

export function createBookingLookupLimiter(maxRequests = 30) {
  return rateLimit({
    windowMs: 15 * 60 * 1000,
    max: maxRequests,
    standardHeaders: true,
    legacyHeaders: false,
    message: {
      error: {
        code: 'RATE_LIMIT_EXCEEDED',
        message: 'Too many reference lookups. Please wait before trying again.',
      },
    },
  });
}
