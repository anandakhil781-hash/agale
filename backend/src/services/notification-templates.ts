export type TemplateAudience = 'CUSTOMER' | 'INTERNAL';
export type TemplateChannel = 'WHATSAPP' | 'EMAIL';

export interface NotificationTemplateDef {
  key: string;
  title: string;
  audience: TemplateAudience;
  defaultChannel: TemplateChannel;
  whatsappTemplateName: string;
  whatsappBody: string;
  emailSubject: string;
  emailBody: string;
  requiredVars: string[];
}

export interface RenderedTemplate {
  templateKey: string;
  audience: TemplateAudience;
  whatsappTemplateName: string;
  subject: string;
  body: string;
  htmlBody: string;
  templateParams: string[];
}

const TEMPLATES: Record<string, NotificationTemplateDef> = {
  // ── Customer Notifications (8) ─────────────────────────────────────────────
  booking_confirmation: {
    key: 'booking_confirmation',
    title: 'Booking Confirmation',
    audience: 'CUSTOMER',
    defaultChannel: 'WHATSAPP',
    whatsappTemplateName: 'nikkoo_booking_confirmation',
    whatsappBody:
      'Namaste {{customerName}}! Your free Nikkoo Curtains home consultation request ({{bookingReference}}) for {{preferredDate}} ({{preferredTimeSlot}}) is received. Our team will confirm slot availability shortly.',
    emailSubject: 'Nikkoo Curtains — Consultation Request Received ({{bookingReference}})',
    emailBody:
      'Namaste {{customerName}},\n\nThank you for booking a free home consultation with Nikkoo Curtains.\nBooking Reference: {{bookingReference}}\nPreferred Date: {{preferredDate}}\nTime Slot: {{preferredTimeSlot}}\nLocation: {{propertyLocation}}\n\nOur team will verify availability and confirm your appointment shortly.\n\nWarm regards,\nNikkoo Curtains',
    requiredVars: ['customerName', 'bookingReference', 'preferredDate', 'preferredTimeSlot'],
  },
  appointment_confirmation: {
    key: 'appointment_confirmation',
    title: 'Appointment Confirmation',
    audience: 'CUSTOMER',
    defaultChannel: 'WHATSAPP',
    whatsappTemplateName: 'nikkoo_appointment_confirmed',
    whatsappBody:
      'Hello {{customerName}}, your Nikkoo Curtains home consultation ({{bookingReference}}) is confirmed for {{scheduledDate}} during {{timeSlot}}.',
    emailSubject: 'Confirmed: Home Consultation on {{scheduledDate}} ({{bookingReference}})',
    emailBody:
      'Hello {{customerName}},\n\nYour Nikkoo Curtains consultation is confirmed.\nReference: {{bookingReference}}\nDate: {{scheduledDate}}\nTime Slot: {{timeSlot}}\nAddress: {{address}}\n\nWarm regards,\nNikkoo Curtains',
    requiredVars: ['customerName', 'bookingReference', 'scheduledDate', 'timeSlot'],
  },
  appointment_reminder: {
    key: 'appointment_reminder',
    title: 'Appointment Reminder',
    audience: 'CUSTOMER',
    defaultChannel: 'WHATSAPP',
    whatsappTemplateName: 'nikkoo_appointment_reminder',
    whatsappBody:
      'Reminder from Nikkoo Curtains: Your home measurement visit ({{bookingReference}}) is scheduled for {{scheduledDate}} ({{timeSlot}}). Reply if you need to reschedule.',
    emailSubject: 'Reminder: Nikkoo Curtains Visit Tomorrow ({{bookingReference}})',
    emailBody:
      'Hello {{customerName}},\n\nThis is a friendly reminder for your upcoming Nikkoo Curtains visit.\nReference: {{bookingReference}}\nDate: {{scheduledDate}}\nTime Slot: {{timeSlot}}\n\nWarm regards,\nNikkoo Curtains',
    requiredVars: ['customerName', 'bookingReference', 'scheduledDate', 'timeSlot'],
  },
  appointment_rescheduling: {
    key: 'appointment_rescheduling',
    title: 'Appointment Rescheduling',
    audience: 'CUSTOMER',
    defaultChannel: 'WHATSAPP',
    whatsappTemplateName: 'nikkoo_appointment_rescheduled',
    whatsappBody:
      'Hello {{customerName}}, your Nikkoo Curtains appointment ({{bookingReference}}) has been rescheduled to {{scheduledDate}} ({{timeSlot}}).',
    emailSubject: 'Appointment Rescheduled ({{bookingReference}}) — {{scheduledDate}}',
    emailBody:
      'Hello {{customerName}},\n\nYour consultation appointment has been updated.\nReference: {{bookingReference}}\nNew Date: {{scheduledDate}}\nNew Time Slot: {{timeSlot}}\n\nWarm regards,\nNikkoo Curtains',
    requiredVars: ['customerName', 'bookingReference', 'scheduledDate', 'timeSlot'],
  },
  quotation_shared: {
    key: 'quotation_shared',
    title: 'Quotation Shared',
    audience: 'CUSTOMER',
    defaultChannel: 'WHATSAPP',
    whatsappTemplateName: 'nikkoo_quotation_shared',
    whatsappBody:
      'Hello {{customerName}}, your Nikkoo Curtains quotation {{quoteNumber}} (v{{version}}) for INR {{totalInr}} (incl. GST) is ready. Valid until {{validUntil}}.',
    emailSubject: 'Your Nikkoo Curtains Quotation {{quoteNumber}} (v{{version}})',
    emailBody:
      'Hello {{customerName}},\n\nPlease find your bespoke quotation details below:\nQuotation: {{quoteNumber}} (v{{version}})\nTotal Amount (incl. GST): INR {{totalInr}}\nValid Until: {{validUntil}}\n\nPlease reply to approve or request a revision.\n\nWarm regards,\nNikkoo Curtains',
    requiredVars: ['quoteNumber', 'version', 'totalInr'],
  },
  order_confirmation: {
    key: 'order_confirmation',
    title: 'Order Confirmation',
    audience: 'CUSTOMER',
    defaultChannel: 'WHATSAPP',
    whatsappTemplateName: 'nikkoo_order_confirmed',
    whatsappBody:
      'Thank you {{customerName}}! Your Nikkoo Curtains order {{orderNumber}} (INR {{totalInr}}) is confirmed and queued for tailoring & procurement.',
    emailSubject: 'Order Confirmed: {{orderNumber}} — Nikkoo Curtains',
    emailBody:
      'Hello {{customerName}},\n\nYour Nikkoo Curtains order {{orderNumber}} is confirmed!\nOrder Total: INR {{totalInr}}\n\nWe will notify you once tailoring is complete to schedule installation.\n\nWarm regards,\nNikkoo Curtains',
    requiredVars: ['orderNumber'],
  },
  installation_scheduling: {
    key: 'installation_scheduling',
    title: 'Installation Scheduling',
    audience: 'CUSTOMER',
    defaultChannel: 'WHATSAPP',
    whatsappTemplateName: 'nikkoo_installation_scheduled',
    whatsappBody:
      'Hello {{customerName}}, installation for your order {{orderNumber}} is scheduled for {{installationDate}}. Our fitting team will coordinate arrival.',
    emailSubject: 'Installation Scheduled for {{installationDate}} — {{orderNumber}}',
    emailBody:
      'Hello {{customerName}},\n\nYour installation is scheduled.\nOrder Number: {{orderNumber}}\nInstallation Date: {{installationDate}}\n\nPlease ensure window areas are accessible.\n\nWarm regards,\nNikkoo Curtains',
    requiredVars: ['orderNumber', 'installationDate'],
  },
  installation_completion: {
    key: 'installation_completion',
    title: 'Installation Completion',
    audience: 'CUSTOMER',
    defaultChannel: 'WHATSAPP',
    whatsappTemplateName: 'nikkoo_installation_completed',
    whatsappBody:
      'Installation for Nikkoo Curtains order {{orderNumber}} is complete! Thank you for choosing Nikkoo Curtains. Share your feedback anytime.',
    emailSubject: 'Installation Completed — {{orderNumber}} | Nikkoo Curtains',
    emailBody:
      'Hello {{customerName}},\n\nYour installation for order {{orderNumber}} has been completed.\nThank you for letting Nikkoo Curtains dress your windows!\n\nWarm regards,\nNikkoo Curtains',
    requiredVars: ['orderNumber'],
  },

  // ── Internal Operations & Sales Notifications (8) ─────────────────────────
  internal_new_lead: {
    key: 'internal_new_lead',
    title: 'Internal: New Lead',
    audience: 'INTERNAL',
    defaultChannel: 'WHATSAPP',
    whatsappTemplateName: 'nikkoo_internal_new_lead',
    whatsappBody:
      '[Lead Alert] New {{source}} lead from {{customerName}} ({{propertyLocation}}) — Interests: {{productInterests}}.',
    emailSubject: '[Nikkoo Ops] New Lead: {{customerName}} ({{propertyLocation}})',
    emailBody:
      'A new customer lead has entered the pipeline.\nCustomer: {{customerName}}\nLocation: {{propertyLocation}}\nSource: {{source}}\nInterests: {{productInterests}}',
    requiredVars: ['customerName'],
  },
  internal_new_appointment: {
    key: 'internal_new_appointment',
    title: 'Internal: New Appointment',
    audience: 'INTERNAL',
    defaultChannel: 'WHATSAPP',
    whatsappTemplateName: 'nikkoo_internal_new_appointment',
    whatsappBody:
      '[Booking Alert] New appointment request {{bookingReference}} for {{preferredDate}} ({{preferredTimeSlot}}) at {{propertyLocation}}.',
    emailSubject: '[Nikkoo Ops] New Appointment Request {{bookingReference}}',
    emailBody:
      'New consultation request awaiting verification and assignment.\nReference: {{bookingReference}}\nDate: {{preferredDate}}\nSlot: {{preferredTimeSlot}}\nLocation: {{propertyLocation}}',
    requiredVars: ['bookingReference', 'preferredDate'],
  },
  internal_team_assignment: {
    key: 'internal_team_assignment',
    title: 'Internal: Team Assignment',
    audience: 'INTERNAL',
    defaultChannel: 'WHATSAPP',
    whatsappTemplateName: 'nikkoo_internal_team_assignment',
    whatsappBody:
      '[Assignment] {{specialistName}}, you have been assigned consultation {{bookingReference}} on {{scheduledDate}} ({{timeSlot}}) at {{address}}.',
    emailSubject: '[Nikkoo Team] Assigned: {{bookingReference}} on {{scheduledDate}}',
    emailBody:
      'Hello {{specialistName}},\n\nYou have been assigned to a home consultation.\nReference: {{bookingReference}}\nDate: {{scheduledDate}} ({{timeSlot}})\nAddress: {{address}}\nMap Directions: {{mapDirectionsUrl}}',
    requiredVars: ['specialistName', 'bookingReference', 'scheduledDate'],
  },
  internal_upcoming_site_visit: {
    key: 'internal_upcoming_site_visit',
    title: 'Internal: Upcoming Site Visit',
    audience: 'INTERNAL',
    defaultChannel: 'WHATSAPP',
    whatsappTemplateName: 'nikkoo_internal_upcoming_visit',
    whatsappBody:
      '[Visit Reminder] Upcoming site visit {{bookingReference}} scheduled for {{scheduledDate}} ({{timeSlot}}) at {{address}}.',
    emailSubject: '[Nikkoo Field] Upcoming Site Visit: {{bookingReference}}',
    emailBody:
      'Reminder of upcoming field visit.\nReference: {{bookingReference}}\nDate: {{scheduledDate}} ({{timeSlot}})\nAddress: {{address}}',
    requiredVars: ['bookingReference', 'scheduledDate'],
  },
  internal_site_visit_pending: {
    key: 'internal_site_visit_pending',
    title: 'Internal: Site Visit Pending Update',
    audience: 'INTERNAL',
    defaultChannel: 'WHATSAPP',
    whatsappTemplateName: 'nikkoo_internal_visit_pending',
    whatsappBody:
      '[Pending Visit] Site visit for appointment {{appointmentId}} is still IN_PROGRESS and awaits measurement submission.',
    emailSubject: '[Nikkoo Ops] Pending Site Visit Submission ({{appointmentId}})',
    emailBody:
      'A started site visit has not yet been submitted.\nAppointment ID: {{appointmentId}}\nSurveyor: {{surveyorId}}',
    requiredVars: ['appointmentId'],
  },
  internal_quotation_pending: {
    key: 'internal_quotation_pending',
    title: 'Internal: Quotation Pending',
    audience: 'INTERNAL',
    defaultChannel: 'WHATSAPP',
    whatsappTemplateName: 'nikkoo_internal_quote_pending',
    whatsappBody:
      '[Quote Pending] Quotation {{quoteNumber}} (v{{version}}, INR {{totalInr}}) requires follow-up/approval.',
    emailSubject: '[Nikkoo Sales] Quotation Pending Follow-Up: {{quoteNumber}}',
    emailBody:
      'Quotation {{quoteNumber}} (v{{version}}) for INR {{totalInr}} is currently {{status}} and pending customer approval.',
    requiredVars: ['quoteNumber', 'version', 'totalInr'],
  },
  internal_order_approval: {
    key: 'internal_order_approval',
    title: 'Internal: Order Approval',
    audience: 'INTERNAL',
    defaultChannel: 'WHATSAPP',
    whatsappTemplateName: 'nikkoo_internal_order_approved',
    whatsappBody:
      '[Order Approved] Order {{orderNumber}} (INR {{totalInr}}) approved from quotation {{quoteNumber}}. Proceed to production.',
    emailSubject: '[Nikkoo Production] Order Ready for Production: {{orderNumber}}',
    emailBody:
      'Quotation {{quoteNumber}} was approved and converted to order {{orderNumber}} (INR {{totalInr}}). Begin material procurement and tailoring.',
    requiredVars: ['orderNumber'],
  },
  internal_installation_pending: {
    key: 'internal_installation_pending',
    title: 'Internal: Installation Pending',
    audience: 'INTERNAL',
    defaultChannel: 'WHATSAPP',
    whatsappTemplateName: 'nikkoo_internal_install_pending',
    whatsappBody:
      '[Install Pending] Order {{orderNumber}} is {{status}} and needs installation scheduling / completion.',
    emailSubject: '[Nikkoo Ops] Installation Pending: {{orderNumber}}',
    emailBody:
      'Order {{orderNumber}} is at stage {{status}} and awaiting installation scheduling or completion.',
    requiredVars: ['orderNumber', 'status'],
  },
};

const TEMPLATE_ALIASES: Record<string, string> = {
  consultation_requested: 'booking_confirmation',
  consultation_confirmed: 'appointment_confirmation',
  quotation_ready: 'quotation_shared',
  order_confirmed: 'order_confirmation',
  surveyor_assigned: 'internal_team_assignment',
};

export function resolveTemplateKey(rawKey: string): string {
  return TEMPLATE_ALIASES[rawKey] ?? rawKey;
}

export function getNotificationTemplate(rawKey: string): NotificationTemplateDef | undefined {
  return TEMPLATES[resolveTemplateKey(rawKey)];
}

export function listNotificationTemplates(): NotificationTemplateDef[] {
  return Object.values(TEMPLATES);
}

function interpolate(text: string, payload: Record<string, unknown>): string {
  return text.replace(/\{\{(\w+)\}\}/g, (_match, varName: string) => {
    const val = payload[varName];
    if (val === undefined || val === null || val === '') {
      return '-';
    }
    if (Array.isArray(val)) return val.join(', ');
    return String(val);
  });
}

function escapeHtml(text: string): string {
  return text
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

export function renderNotificationTemplate(
  rawKey: string,
  channel: TemplateChannel,
  payload: Record<string, unknown> = {},
): RenderedTemplate {
  const def = getNotificationTemplate(rawKey);
  if (!def) {
    const fallbackBody = `Nikkoo Curtains notification (${rawKey})`;
    return {
      templateKey: rawKey,
      audience: 'CUSTOMER',
      whatsappTemplateName: rawKey,
      subject: 'Nikkoo Curtains Update',
      body: fallbackBody,
      htmlBody: `<p>${escapeHtml(fallbackBody)}</p>`,
      templateParams: [],
    };
  }

  const subject = interpolate(def.emailSubject, payload);
  const body =
    channel === 'WHATSAPP'
      ? interpolate(def.whatsappBody, payload)
      : interpolate(def.emailBody, payload);
  const htmlBody = `<div style="font-family:sans-serif;color:#23211E;line-height:1.5">${body
    .split('\n')
    .map((line) => `<p style="margin:6px 0">${escapeHtml(line)}</p>`)
    .join('')}</div>`;
  const templateParams = def.requiredVars.map((v) => {
    const val = payload[v];
    return val === undefined || val === null || val === '' ? '-' : String(val);
  });

  return {
    templateKey: def.key,
    audience: def.audience,
    whatsappTemplateName: def.whatsappTemplateName,
    subject,
    body,
    htmlBody,
    templateParams,
  };
}
