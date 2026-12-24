import PDFDocument from 'pdfkit';
import type { QuotationDto } from './operations.store.js';
import { minorToDecimalString } from '../utils/money.js';

export interface QuotationPdfCustomerInfo {
  fullName: string;
  phone?: string | null;
  email?: string | null;
  address?: string | null;
}

export async function generateQuotationPdfBuffer(
  quotation: QuotationDto,
  customer: QuotationPdfCustomerInfo,
): Promise<Buffer> {
  return new Promise<Buffer>((resolve, reject) => {
    const doc = new PDFDocument({ size: 'A4', margin: 48 });
    const chunks: Buffer[] = [];

    doc.on('data', (chunk: Buffer) => chunks.push(chunk));
    doc.on('end', () => resolve(Buffer.concat(chunks)));
    doc.on('error', reject);

    // Header
    doc
      .fontSize(20)
      .fillColor('#23211E')
      .text('NIKKOO CURTAINS', { align: 'left' })
      .fontSize(10)
      .fillColor('#5D5750')
      .text('Bespoke Curtains & Architectural Window Blinds')
      .moveDown(0.5);

    doc
      .fontSize(14)
      .fillColor('#23211E')
      .text(`QUOTATION ${quotation.quoteNumber} (v${quotation.version})`, {
        align: 'right',
      })
      .fontSize(10)
      .fillColor('#5D5750')
      .text(`Status: ${quotation.status}`, { align: 'right' })
      .text(`Date: ${quotation.createdAt.slice(0, 10)}`, { align: 'right' });

    if (quotation.validUntil) {
      doc.text(`Valid Until: ${quotation.validUntil}`, { align: 'right' });
    }

    doc.moveDown(1);
    doc.moveTo(48, doc.y).lineTo(547, doc.y).strokeColor('#E7DFD3').stroke();
    doc.moveDown(0.8);

    // Customer section
    doc.fontSize(11).fillColor('#23211E').text('Prepared For:', { underline: false });
    doc.fontSize(10).fillColor('#23211E').text(customer.fullName);
    if (customer.phone) doc.fillColor('#5D5750').text(`Phone: ${customer.phone}`);
    if (customer.email) doc.fillColor('#5D5750').text(`Email: ${customer.email}`);
    if (customer.address) doc.fillColor('#5D5750').text(`Address: ${customer.address}`);
    doc.moveDown(1.2);

    // Line items header
    const tableTop = doc.y;
    doc.fontSize(9).fillColor('#23211E');
    doc.text('#', 48, tableTop, { width: 22 });
    doc.text('Description / Room / Fabric', 72, tableTop, { width: 255 });
    doc.text('Qty', 332, tableTop, { width: 40, align: 'right' });
    doc.text('Rate (INR)', 380, tableTop, { width: 75, align: 'right' });
    doc.text('Amount (INR)', 462, tableTop, { width: 85, align: 'right' });

    doc.moveDown(0.4);
    doc.moveTo(48, doc.y).lineTo(547, doc.y).strokeColor('#23211E').stroke();
    doc.moveDown(0.5);

    quotation.items.forEach((item, idx) => {
      const y = doc.y;
      const roomInfo = [item.roomName, item.windowLabel, item.productName, item.fabricSelectionNote]
        .filter(Boolean)
        .join(' • ');
      const fullDesc = roomInfo ? `${item.description}\n${roomInfo}` : item.description;

      doc.fontSize(9).fillColor('#23211E');
      doc.text(String(idx + 1), 48, y, { width: 22 });
      doc.text(fullDesc, 72, y, { width: 255 });
      const endY = doc.y;
      doc.text(String(item.quantity), 332, y, { width: 40, align: 'right' });
      doc.text(minorToDecimalString(item.unitPriceMinor), 380, y, {
        width: 75,
        align: 'right',
      });
      doc.text(minorToDecimalString(item.lineTotalMinor), 462, y, {
        width: 85,
        align: 'right',
      });
      doc.y = Math.max(endY, y + 16) + 6;
    });

    doc.moveDown(0.6);
    doc.moveTo(48, doc.y).lineTo(547, doc.y).strokeColor('#E7DFD3').stroke();
    doc.moveDown(0.8);

    // Financial breakdown (Taxable value, GST, Total clearly separated)
    const addSummaryRow = (label: string, amountMinor: number, bold = false) => {
      const rowY = doc.y;
      doc
        .fontSize(bold ? 11 : 10)
        .fillColor('#23211E')
        .text(label, 300, rowY, { width: 155, align: 'right' })
        .text(`INR ${minorToDecimalString(amountMinor)}`, 462, rowY, {
          width: 85,
          align: 'right',
        });
      doc.moveDown(0.35);
    };

    addSummaryRow('Items Subtotal', quotation.subtotalMinor);
    if (quotation.installationChargeMinor > 0) {
      addSummaryRow('Installation Charges', quotation.installationChargeMinor);
    }
    if (quotation.additionalChargeMinor > 0) {
      addSummaryRow('Additional Charges', quotation.additionalChargeMinor);
    }
    if (quotation.discountMinor > 0) {
      addSummaryRow('Discount (-)', quotation.discountMinor);
    }
    addSummaryRow('Taxable Value', quotation.taxableValueMinor, true);
    addSummaryRow(`GST (${quotation.gstRatePercent}%)`, quotation.taxMinor);
    addSummaryRow('Grand Total', quotation.totalMinor, true);

    if (quotation.termsAndConditions) {
      doc.moveDown(1.2);
      doc.fontSize(10).fillColor('#23211E').text('Terms & Conditions');
      doc.fontSize(9).fillColor('#5D5750').text(quotation.termsAndConditions);
    }

    if (quotation.notes) {
      doc.moveDown(0.8);
      doc.fontSize(10).fillColor('#23211E').text('Notes');
      doc.fontSize(9).fillColor('#5D5750').text(quotation.notes);
    }

    doc.end();
  });
}
