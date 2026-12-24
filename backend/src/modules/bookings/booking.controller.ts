import type { NextFunction, Request, Response } from 'express';
import { badRequest } from '../../utils/app-error.js';
import type { UploadStorageService } from '../../services/upload-storage.service.js';
import {
  bookingReferenceParamSchema,
  createBookingSchema,
} from './booking.schemas.js';
import type { BookingService } from './booking.service.js';

export class BookingController {
  constructor(
    private readonly bookingService: BookingService,
    private readonly storageService: UploadStorageService,
  ) {}

  uploadPhotos = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const files = (req.files as Express.Multer.File[] | undefined) ?? [];
      if (files.length === 0) {
        throw badRequest('At least one image file is required');
      }

      const uploaded = await Promise.all(
        files.map((file) =>
          this.storageService.saveBookingPhoto(file.buffer, file.mimetype),
        ),
      );

      res.status(201).json({
        data: uploaded.map((item) => ({
          uploadToken: item.uploadToken,
          mimeType: item.mimeType,
          sizeBytes: item.sizeBytes,
        })),
      });
    } catch (err) {
      next(err);
    }
  };

  createBooking = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const payload = createBookingSchema.parse(req.body);
      const rawKey = req.header('Idempotency-Key')?.trim();
      const idempotencyKey =
        rawKey && rawKey.length >= 8 && rawKey.length <= 128 ? rawKey : null;

      const result = await this.bookingService.createBooking(payload, idempotencyKey);
      res.status(result.replayed ? 200 : 201).json({
        data: result.booking,
        meta: {
          replayed: result.replayed,
        },
      });
    } catch (err) {
      next(err);
    }
  };

  getByReference = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { reference } = bookingReferenceParamSchema.parse(req.params);
      const booking = await this.bookingService.getByReference(reference);
      res.status(200).json({ data: booking });
    } catch (err) {
      next(err);
    }
  };
}
