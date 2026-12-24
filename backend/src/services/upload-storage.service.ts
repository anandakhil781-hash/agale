import crypto from 'node:crypto';
import fs from 'node:fs/promises';
import path from 'node:path';
import { badRequest } from '../utils/app-error.js';

export type VerifiedImageFormat = 'jpeg' | 'png' | 'webp';

export interface StoredFileMeta {
  uploadToken: string;
  objectKey: string;
  mimeType: string;
  sizeBytes: number;
}

export interface UploadStorageService {
  saveBookingPhoto(buffer: Buffer, declaredMime: string): Promise<StoredFileMeta>;
}

const MIME_TO_EXT: Record<VerifiedImageFormat, { mime: string; ext: string }> = {
  jpeg: { mime: 'image/jpeg', ext: 'jpg' },
  png: { mime: 'image/png', ext: 'png' },
  webp: { mime: 'image/webp', ext: 'webp' },
};

/** Inspects file header magic bytes to reject spoofed non-image uploads. */
export function detectVerifiedImageType(buffer: Buffer): VerifiedImageFormat | null {
  if (buffer.length < 12) return null;

  // JPEG: FF D8 FF
  if (buffer[0] === 0xff && buffer[1] === 0xd8 && buffer[2] === 0xff) {
    return 'jpeg';
  }

  // PNG: 89 50 4E 47 0D 0A 1A 0A
  if (
    buffer[0] === 0x89 &&
    buffer[1] === 0x50 &&
    buffer[2] === 0x4e &&
    buffer[3] === 0x47 &&
    buffer[4] === 0x0d &&
    buffer[5] === 0x0a &&
    buffer[6] === 0x1a &&
    buffer[7] === 0x0a
  ) {
    return 'png';
  }

  // WEBP: "RIFF" .... "WEBP"
  if (
    buffer.subarray(0, 4).toString('ascii') === 'RIFF' &&
    buffer.subarray(8, 12).toString('ascii') === 'WEBP'
  ) {
    return 'webp';
  }

  return null;
}

export class LocalUploadStorageService implements UploadStorageService {
  constructor(private readonly rootDir = path.resolve(process.cwd(), 'uploads', 'bookings')) {}

  async saveBookingPhoto(buffer: Buffer, declaredMime: string): Promise<StoredFileMeta> {
    const detected = detectVerifiedImageType(buffer);
    if (!detected) {
      throw badRequest('Uploaded file is not a valid JPEG, PNG, or WEBP image');
    }

    const formatInfo = MIME_TO_EXT[detected];
    if (declaredMime && !['image/jpeg', 'image/jpg', 'image/png', 'image/webp'].includes(declaredMime)) {
      throw badRequest('Unsupported image MIME type');
    }

    const id = crypto.randomUUID();
    const fileName = `${id}.${formatInfo.ext}`;
    const objectKey = `bookings/${fileName}`;

    await fs.mkdir(this.rootDir, { recursive: true });
    await fs.writeFile(path.join(this.rootDir, fileName), buffer);

    return {
      uploadToken: `upl_${id.replace(/-/g, '')}`,
      objectKey,
      mimeType: formatInfo.mime,
      sizeBytes: buffer.length,
    };
  }
}

export class InMemoryUploadStorageService implements UploadStorageService {
  public readonly files = new Map<string, StoredFileMeta>();

  async saveBookingPhoto(buffer: Buffer, declaredMime: string): Promise<StoredFileMeta> {
    const detected = detectVerifiedImageType(buffer);
    if (!detected) {
      throw badRequest('Uploaded file is not a valid JPEG, PNG, or WEBP image');
    }

    if (declaredMime && !['image/jpeg', 'image/jpg', 'image/png', 'image/webp'].includes(declaredMime)) {
      throw badRequest('Unsupported image MIME type');
    }

    const formatInfo = MIME_TO_EXT[detected];
    const id = crypto.randomUUID();
    const meta: StoredFileMeta = {
      uploadToken: `upl_${id.replace(/-/g, '')}`,
      objectKey: `bookings/${id}.${formatInfo.ext}`,
      mimeType: formatInfo.mime,
      sizeBytes: buffer.length,
    };
    this.files.set(meta.uploadToken, meta);
    return meta;
  }
}
