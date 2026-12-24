export function buildGoogleMapsDirectionsUrl(addressParts: Array<string | null | undefined>): string | null {
  const cleaned = addressParts
    .map((part) => (part ?? '').trim())
    .filter((part) => part.length > 0);
  if (cleaned.length === 0) return null;
  const query = encodeURIComponent(cleaned.join(', '));
  return `https://www.google.com/maps/search/?api=1&query=${query}`;
}

export interface CalendarAppointmentInput {
  id: string;
  bookingReference: string;
  customerName?: string | null;
  customerPhone?: string | null;
  scheduledDate: string;
  timeSlot: string;
  propertyLocation: string;
  address: string;
  mapDirectionsUrl?: string | null;
  status: string;
  productInterests?: string[];
  customerNotes?: string | null;
}

function parseSlotHours(timeSlot: string): { startHour: number; startMin: number; endHour: number; endMin: number } {
  const lower = timeSlot.toLowerCase();
  if (lower.includes('morning') || lower.includes('10:00')) {
    return { startHour: 10, startMin: 0, endHour: 11, endMin: 30 };
  }
  if (lower.includes('afternoon') || lower.includes('1:30') || lower.includes('13:30')) {
    return { startHour: 13, startMin: 30, endHour: 15, endMin: 0 };
  }
  if (lower.includes('evening') || lower.includes('4:30') || lower.includes('16:30')) {
    return { startHour: 16, startMin: 30, endHour: 18, endMin: 0 };
  }
  return { startHour: 10, startMin: 30, endHour: 12, endMin: 0 };
}

function formatIcsLocalDateTime(isoDate: string, hour: number, minute: number): string {
  const compact = isoDate.replace(/-/g, '');
  const hh = String(hour).padStart(2, '0');
  const mm = String(minute).padStart(2, '0');
  return `${compact}T${hh}${mm}00`;
}

function escapeIcsText(value: string): string {
  return value
    .replace(/\\/g, '\\\\')
    .replace(/\r?\n/g, '\\n')
    .replace(/;/g, '\\;')
    .replace(/,/g, '\\,');
}

export function buildAppointmentIcsEvent(appt: CalendarAppointmentInput): string {
  const { startHour, startMin, endHour, endMin } = parseSlotHours(appt.timeSlot);
  const dtStart = formatIcsLocalDateTime(appt.scheduledDate, startHour, startMin);
  const dtEnd = formatIcsLocalDateTime(appt.scheduledDate, endHour, endMin);
  const dtStamp = new Date().toISOString().replace(/[-:]/g, '').replace(/\.\d{3}Z$/, 'Z');
  const summary = `Nikkoo Site Visit — ${appt.customerName ?? 'Customer'} (${appt.bookingReference})`;
  const location = [appt.address, appt.propertyLocation].filter(Boolean).join(', ');
  const mapsUrl = appt.mapDirectionsUrl ?? buildGoogleMapsDirectionsUrl([appt.address, appt.propertyLocation]);
  const descriptionParts = [
    `Reference: ${appt.bookingReference}`,
    `Status: ${appt.status}`,
    appt.customerPhone ? `Phone: ${appt.customerPhone}` : null,
    appt.productInterests?.length ? `Interests: ${appt.productInterests.join(', ')}` : null,
    mapsUrl ? `Map Directions: ${mapsUrl}` : null,
    appt.customerNotes ? `Notes: ${appt.customerNotes}` : null,
  ].filter(Boolean);

  return [
    'BEGIN:VEVENT',
    `UID:${appt.id}@nikkoocurtains.com`,
    `DTSTAMP:${dtStamp}`,
    `DTSTART;TZID=Asia/Kolkata:${dtStart}`,
    `DTEND;TZID=Asia/Kolkata:${dtEnd}`,
    `SUMMARY:${escapeIcsText(summary)}`,
    `LOCATION:${escapeIcsText(location)}`,
    `DESCRIPTION:${escapeIcsText(descriptionParts.join('\n'))}`,
    'END:VEVENT',
  ].join('\r\n');
}

export function buildCalendarFeedIcs(
  calendarName: string,
  appointments: CalendarAppointmentInput[],
): string {
  const events = appointments.map((a) => buildAppointmentIcsEvent(a)).join('\r\n');
  return [
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//Nikkoo Curtains//Operations Calendar//EN',
    'CALSCALE:GREGORIAN',
    'METHOD:PUBLISH',
    `X-WR-CALNAME:${escapeIcsText(calendarName)}`,
    'X-WR-TIMEZONE:Asia/Kolkata',
    events,
    'END:VCALENDAR',
    '',
  ]
    .filter((line) => line.length > 0 || events.length === 0)
    .join('\r\n');
}

export function buildExternalCalendarLinks(
  appt: CalendarAppointmentInput,
  apiBaseUrl: string,
): {
  googleCalendarUrl: string;
  outlookCalendarUrl: string;
  icsPath: string;
  icsUrl: string;
} {
  const { startHour, startMin, endHour, endMin } = parseSlotHours(appt.timeSlot);
  const startLocal = formatIcsLocalDateTime(appt.scheduledDate, startHour, startMin);
  const endLocal = formatIcsLocalDateTime(appt.scheduledDate, endHour, endMin);
  const startIso = `${appt.scheduledDate}T${String(startHour).padStart(2, '0')}:${String(startMin).padStart(2, '0')}:00+05:30`;
  const endIso = `${appt.scheduledDate}T${String(endHour).padStart(2, '0')}:${String(endMin).padStart(2, '0')}:00+05:30`;

  const title = `Nikkoo Site Visit: ${appt.customerName ?? appt.bookingReference}`;
  const location = [appt.address, appt.propertyLocation].filter(Boolean).join(', ');
  const details = `Booking ${appt.bookingReference} (${appt.status}). Map: ${appt.mapDirectionsUrl ?? buildGoogleMapsDirectionsUrl([location]) ?? ''}`;

  const googleParams = new URLSearchParams({
    action: 'TEMPLATE',
    text: title,
    dates: `${startLocal}/${endLocal}`,
    ctz: 'Asia/Kolkata',
    location,
    details,
  });

  const outlookParams = new URLSearchParams({
    path: '/calendar/action/compose',
    rru: 'addevent',
    subject: title,
    startdt: startIso,
    enddt: endIso,
    location,
    body: details,
  });

  const base = apiBaseUrl.replace(/\/+$/, '');
  const icsPath = `/api/v1/appointments/${appt.id}/calendar.ics`;

  return {
    googleCalendarUrl: `https://calendar.google.com/calendar/render?${googleParams.toString()}`,
    outlookCalendarUrl: `https://outlook.live.com/calendar/0/deeplink/compose?${outlookParams.toString()}`,
    icsPath,
    icsUrl: `${base}${icsPath}`,
  };
}
