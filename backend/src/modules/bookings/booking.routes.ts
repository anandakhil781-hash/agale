import { Router } from 'express';
import multer from 'multer';
import {
  createBookingLookupLimiter,
  createBookingSubmitLimiter,
  createBookingUploadLimiter,
} from '../../middleware/rate-limit.js';
import type { UploadStorageService } from '../../services/upload-storage.service.js';
import { badRequest } from '../../utils/app-error.js';
import { BookingController } from './booking.controller.js';
import type { BookingRepository } from './booking.repository.js';
import { BookingService } from './booking.service.js';

export interface BookingsRouterOptions {
  repository: BookingRepository;
  storageService: UploadStorageService;
  enableRateLimit?: boolean;
}

export function createBookingsRouter(options: BookingsRouterOptions): Router {
  const router = Router();
  const service = new BookingService(options.repository);
  const controller = new BookingController(service, options.storageService);

  const upload = multer({
    storage: multer.memoryStorage(),
    limits: {
      files: 5,
      fileSize: 5 * 1024 * 1024, // 5 MB max per image
    },
    fileFilter: (_req, file, cb) => {
      if (['image/jpeg', 'image/jpg', 'image/png', 'image/webp'].includes(file.mimetype)) {
        cb(null, true);
      } else {
        cb(badRequest('Only JPEG, PNG, and WEBP room photos are allowed'));
      }
    },
  });

  const submitLimit = options.enableRateLimit === false
    ? []
    : [createBookingSubmitLimiter()];
  const uploadLimit = options.enableRateLimit === false
    ? []
    : [createBookingUploadLimiter()];
  const lookupLimit = options.enableRateLimit === false
    ? []
    : [createBookingLookupLimiter()];

  router.post(
    '/uploads',
    ...uploadLimit,
    upload.array('photos', 5),
    controller.uploadPhotos,
  );
  router.post('/', ...submitLimit, controller.createBooking);
  router.get('/reference/:reference', ...lookupLimit, controller.getByReference);

  return router;
}
