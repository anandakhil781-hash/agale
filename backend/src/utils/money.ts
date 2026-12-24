import { Decimal } from 'decimal.js';
import { badRequest } from './app-error.js';

Decimal.set({ rounding: Decimal.ROUND_HALF_UP });

export interface MonetaryLineInput {
  quantity: number;
  unitPriceMinor?: number;
  unitPriceDecimal?: string | number;
}

export interface ComputedLineAmount {
  unitPriceMinor: number;
  lineTotalMinor: number;
}

export interface QuotationFinancialSummary {
  items: ComputedLineAmount[];
  subtotalMinor: number;
  installationChargeMinor: number;
  additionalChargeMinor: number;
  discountMinor: number;
  taxableValueMinor: number;
  gstRatePercent: number;
  taxMinor: number;
  totalMinor: number;
}

export function decimalToMinor(value: string | number): number {
  const dec = new Decimal(value);
  if (!dec.isFinite() || dec.isNegative()) {
    throw badRequest('Monetary amount must be a non-negative number');
  }
  return dec.mul(100).toDecimalPlaces(0, Decimal.ROUND_HALF_UP).toNumber();
}

export function minorToDecimalString(minor: number): string {
  return new Decimal(minor).div(100).toFixed(2);
}

export function calculateQuotationTotals(params: {
  items: MonetaryLineInput[];
  installationChargeMinor?: number;
  additionalChargeMinor?: number;
  discountMinor?: number;
  gstRatePercent: number;
}): QuotationFinancialSummary {
  const computedItems: ComputedLineAmount[] = params.items.map((item) => {
    const unitDec =
      item.unitPriceDecimal !== undefined
        ? new Decimal(item.unitPriceDecimal).toDecimalPlaces(2, Decimal.ROUND_HALF_UP)
        : new Decimal(item.unitPriceMinor ?? 0).div(100);

    if (!unitDec.isFinite() || unitDec.isNegative()) {
      throw badRequest('Unit price cannot be negative');
    }

    const qtyDec = new Decimal(item.quantity);
    const lineDec = unitDec.mul(qtyDec).toDecimalPlaces(2, Decimal.ROUND_HALF_UP);

    return {
      unitPriceMinor: unitDec.mul(100).toDecimalPlaces(0, Decimal.ROUND_HALF_UP).toNumber(),
      lineTotalMinor: lineDec.mul(100).toDecimalPlaces(0, Decimal.ROUND_HALF_UP).toNumber(),
    };
  });

  const subtotalDec = computedItems.reduce(
    (acc, item) => acc.plus(new Decimal(item.lineTotalMinor).div(100)),
    new Decimal(0),
  );
  const installDec = new Decimal(params.installationChargeMinor ?? 0).div(100);
  const additionalDec = new Decimal(params.additionalChargeMinor ?? 0).div(100);
  const discountDec = new Decimal(params.discountMinor ?? 0).div(100);

  const grossBeforeDiscount = subtotalDec.plus(installDec).plus(additionalDec);
  if (discountDec.greaterThan(grossBeforeDiscount)) {
    throw badRequest('Discount cannot exceed subtotal plus charges');
  }

  const taxableDec = grossBeforeDiscount
    .minus(discountDec)
    .toDecimalPlaces(2, Decimal.ROUND_HALF_UP);
  const gstRateDec = new Decimal(params.gstRatePercent);
  const taxDec = taxableDec
    .mul(gstRateDec)
    .div(100)
    .toDecimalPlaces(2, Decimal.ROUND_HALF_UP);
  const totalDec = taxableDec.plus(taxDec).toDecimalPlaces(2, Decimal.ROUND_HALF_UP);

  return {
    items: computedItems,
    subtotalMinor: subtotalDec.mul(100).toNumber(),
    installationChargeMinor: installDec.mul(100).toNumber(),
    additionalChargeMinor: additionalDec.mul(100).toNumber(),
    discountMinor: discountDec.mul(100).toNumber(),
    taxableValueMinor: taxableDec.mul(100).toNumber(),
    gstRatePercent: params.gstRatePercent,
    taxMinor: taxDec.mul(100).toNumber(),
    totalMinor: totalDec.mul(100).toNumber(),
  };
}
