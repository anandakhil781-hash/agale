# Nikkoo Curtains — Admin & Team User Guide

## 1. Staff Roles & Access Control
| Role | Access Scope |
| :--- | :--- |
| **Super Admin** | Full access across Dashboard, Leads, Appointments, Quotations, Orders, Team Management, Notifications, and Analytics. |
| **Sales / Support** | Leads, Customer Consent Preferences, Appointments, Quotations, Notifications, and Analytics. |
| **Operations** | Appointments (view), Orders, Production/Installation Scheduling, Handover, Notifications, and Analytics. |
| **Team Member / Surveyor** | Assigned Appointments & Field Site Visit Workspace (arrival, room measurements, fabrics, photos, completion) + personal `.ics` Calendar Feed. |
| **Installer** | Assigned Orders and marking `INSTALLATION_COMPLETED`. |

## 2. Managing Leads & Appointments
1. Sign in at `/admin/login`.
2. **Overview (`/admin`)**: View the 8 operational KPIs plus **Website Traffic & Booking Conversion** metrics (Website Visits, Category Views, WhatsApp Clicks, Booking Starts, Submissions, Conversion Rate %).
3. **Leads (`/admin/leads`)**: Search by customer/phone, filter by status (`NEW` → `WON` / `LOST`), open Lead Detail to add notes, view history, open **Map Directions**, and toggle **WhatsApp Opt-In / Email Opt-In / Preferred Channel**.
4. **Appointments (`/admin/appointments`)**: Switch between Calendar and List views, open any booking to confirm, reschedule, cancel, assign a team member, launch **Map Directions**, or **Add to Calendar** (`.ics` / Google Calendar).

## 3. Field Visits & Measurements
1. Field specialists see **Today's Appointments**, **Upcoming**, **Completed**, and **Pending Visit Updates**.
2. Click **Open Site Visit**, tap **Mark Arrival**, record room/window dimensions (`MM`, `CM`, `IN`, or `FT`), add fabric/lining/track selections, upload site photos, enter customer preferences/budget, and tap **Complete Site Visit**.

## 4. Quotations & PDF Sharing
1. Open **Quotations (`/admin/quotations`)** → **New Quotation**.
2. Select customer and optionally link a Site Visit → click **Import Measurements** to pre-fill rooms, dimensions, and fabrics.
3. Enter unit rates, installation/additional charges, discounts, GST %, validity date, and terms, verify the separated **Taxable Value**, **GST**, and **Grand Total**, then click **Create Draft Quotation**.
4. On Quotation Detail: **Download PDF**, **Share WhatsApp**, or **Share Email**. Once issued (`SENT`/`APPROVED`), editing is locked — click **Create Revision** with a reason to issue `v2` while preserving `v1` history.
5. Once marked **APPROVED**, click **Convert to Order**.

## 5. Order Lifecycle, Payments & Notifications
- **Orders (`/admin/orders`)**: Record advance and balance payments (`Record Payment`), inspect **Remaining Balance**, schedule installation (`Schedule Install`), mark `INSTALLATION_COMPLETED`, and record customer **Handover & Close** (`handoverReceivedBy`, notes).
- **Notifications (`/admin/notifications`)**: Inspect provider status, view all 16 templates, monitor delivery/opt-out logs, trigger **Run Reminders** or **Retry Due**, and generate your authorised `.ics` team calendar subscription feed URL.
