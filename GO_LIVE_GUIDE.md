# BrokerDeck: go-live guide

Everything you need to do yourself, in order, to take BrokerDeck from "built" to "the team is using it".
Parts A and B make it usable. Part C puts it on the internet. Parts D to F switch on the automations.

Supabase project: `tnqcxwkvmclvgfumdofg` · API URL: `https://tnqcxwkvmclvgfumdofg.supabase.co`

| Part | What | Time | Needed for |
|---|---|---|---|
| A | Admin login and security basics | 10 min | Everything |
| B | First-time setup inside the app | 30 min | Daily use |
| C | Host the app on a live address | 20 min | Team access from anywhere |
| D | WhatsApp sending | 45 min | Welcome messages, login details to staff |
| E | Meta lead ads | 45 min + Meta review | Leads arriving automatically |
| F | Dialing service | Later | Calls placed by the CRM itself |

Already done for you: the database (63 tables, access rules, background jobs), the app's connection to
it, and three server functions (`create-employee-account`, `manage-employee-account`, `meta-lead-webhook`).

---

## Part A: admin login and security basics

### A1. Create your admin login

1. Open https://supabase.com/dashboard/project/tnqcxwkvmclvgfumdofg
2. **Authentication → Users → Add user → Create new user**.
3. Enter your email and a strong password. Tick **Auto Confirm User**. Click **Create user**.
4. Go to **SQL Editor → New query**. Paste this, replace `YOUR_EMAIL_HERE` with the same email, click **Run**:

```sql
with u as (select id, email from auth.users where email = 'YOUR_EMAIL_HERE')
, r as (insert into public.user_roles (user_id, role_id)
        select u.id, ro.id from u, public.roles ro where ro.name = 'super_admin'
        on conflict do nothing returning 1)
insert into public.employees (user_id, employee_code, employee_id, first_name, official_email, designation)
select id, 'EMP-001', 'EMP-001', split_part(email, '@', 1), email, 'Owner' from u
on conflict (user_id) do nothing;
```

5. Check it worked: run `select count(*) from public.user_roles;` and confirm the answer is `1`.

### A2. Sign in on your computer

In the project folder:

```
npm install
npm run dev
```

Open the address it prints (normally http://localhost:5173) and sign in with the email and password from A1.

### A3. Turn off public sign-ups

Dashboard → **Authentication → Sign In / Providers → Email** → switch off **Allow new users to sign up** → Save.

Your team is created from inside the app, so nobody needs to register themselves. With this left on,
anyone who finds the site could create an account. Such an account has no role and sees no business
data, but there is no reason to allow it.

### A4. Keep these two keys straight

| Key | Where it goes | Safe to share? |
|---|---|---|
| Publishable key (`sb_publishable_…`) | Frontend `.env` and your hosting provider | Yes, it is public |
| Service role key (`sb_secret_…` / `service_role`) | Only the WhatsApp gateway server in Part D | **No. Never put it in the frontend, in git or in chat.** |

---

## Part B: first-time setup inside the app

Open **Start Here** in the menu. It lists these steps and ticks each one when it is done. The
**Guide me** button at the top explains whichever screen you are on.

1. **Team → Add employee** for each of your 7–8 people. Pick a role from the table below. Note the
   temporary password it shows you: until WhatsApp (Part D) is connected you must pass it on yourself.
2. **Brokerage Desk → Developers → Add developer** for each builder you work with, with your brokerage %.
3. **Developer Projects → Add project**, then in Brokerage Desk edit the developer and tick its projects.
4. **Developer Projects → open the project → assign team members** so they can work its leads.
5. **Lead Capture → Share leads in turn → Add rule**: name it, choose the people, save.
6. **Buyer Leads → Add lead**, or **Lead Imports** to upload an Excel sheet.
7. **Power Dialer → New call list**: choose the project, statuses and callers, then **Build list**.
8. Ask everyone to use **Punch In / Out** each day.

### Which role to give whom

| Person | Role | Sees |
|---|---|---|
| Owner / partner | Super Admin | Everything, including Team and money |
| Office manager | Site Head | Everything except creating logins |
| Team lead | Closing Manager TL / Presales TL | All leads |
| Sales closer | Closing Manager | Own leads and deals |
| Caller | Presales | Own leads and call lists |
| Field sourcing | Sourcing Manager | Own leads, partner meets |
| Front desk | Receptionist | All leads, no money screens |
| Accounts | CRM | Deals, collections, brokerage |

---

## Part C: host the app on a live address

The app is a static site. Any of these works; pick one.

### Option 1: Vercel (simplest)

1. Push this code to GitHub (already set up if you are reading this on GitHub).
2. https://vercel.com → **Add New → Project** → import the repository.
3. Framework preset: **Vite**. Build command `npm run build`. Output directory `dist`.
4. **Environment Variables**, add both for Production and Preview:
   - `VITE_SUPABASE_URL` = `https://tnqcxwkvmclvgfumdofg.supabase.co`
   - `VITE_SUPABASE_PUBLISHABLE_KEY` = your publishable key (Dashboard → Project Settings → API keys)
5. **Deploy**. The included `vercel.json` makes page refreshes and direct links work.
6. Optional: **Settings → Domains** to attach your own domain.

### Option 2: Hostinger or any Apache hosting

1. On your computer, make sure `.env` has the two values above, then run `npm run build`.
2. Upload everything **inside** the `dist` folder to `public_html` (File Manager or FTP).
3. The `.htaccess` file is included in the build and makes page refreshes work. Confirm it uploaded
   (it is a hidden file).

### After hosting, either option

Dashboard → **Authentication → URL Configuration**:

- **Site URL**: your live address, for example `https://crm.yourfirm.com`
- **Redirect URLs**: add `https://crm.yourfirm.com/reset-password`

Without this, "Forgot password" emails send people to the wrong place.

Then open the live address on a phone and a computer and sign in on both.

---

## Part D: WhatsApp sending

How it works: the app puts each message in a queue in the database. A small always-on service
(`whatsapp-gateway/` in this repository) is linked to your WhatsApp number by QR code and sends them.
Until you do this part, messages wait in **WhatsApp Log** as "queued" and nothing else is affected.

1. **Host the gateway.** Create a Node web service on Render, Railway or a VPS:
   - Root directory `whatsapp-gateway`, build `npm install`, start `npm start`.
   - Environment variables: copy the names from `whatsapp-gateway/.env.example`. It needs
     `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY` and a `GATEWAY_API_KEY` you make up (long and random).
   - It must stay awake. On a free plan that sleeps, add an uptime ping to its `/status` address every 10 minutes.
2. **Deploy the remaining two server functions** (once, from the project folder):

```
npx supabase login
npx supabase functions deploy send-whatsapp manage-cp-account --project-ref tnqcxwkvmclvgfumdofg
```

3. **Link the number.** In the app → **Preferences → WhatsApp connection** → scan the QR with the firm's
   phone (WhatsApp → Linked devices → Link a device). It should show **Connected**.
4. **Switch on the welcome message.** **Lead Capture → Automatic WhatsApp messages** → edit the text →
   tick **On** → **Save message**.
5. **Test.** Add a lead with your own mobile number. You should get the message within a minute.

Be aware: this uses an ordinary WhatsApp number linked by QR, which is not an official business
integration. WhatsApp can restrict numbers that send in bulk. Keep it to welcome messages and
one-to-one follow-ups, or move to the official Meta WhatsApp Cloud API later.

---

## Part E: Meta (Facebook / Instagram) lead ads

You need: a Facebook Page that runs your lead ads, and a Meta developer app (https://developers.facebook.com).

1. **Create the app** if you have none: My Apps → Create App → type **Business**. Add your Page's Business portfolio.
2. **Get a long-lived Page access token** with these permissions: `leads_retrieval`, `pages_show_list`,
   `pages_read_engagement`, `pages_manage_metadata`, `pages_manage_ads`.
   The simplest route is a **System User** in Business Settings: assign it the Page and the app, then
   **Generate token** with those permissions and "never expires".
3. **Add three secrets** in Supabase → **Edge Functions → Secrets**:

| Name | Value |
|---|---|
| `META_VERIFY_TOKEN` | Any random string you make up. Keep it; you type it again in step 4. |
| `META_APP_SECRET` | Meta app → App settings → Basic → App secret |
| `META_PAGE_ACCESS_TOKEN` | The token from step 2 |

4. **Subscribe the webhook.** Meta app → **Webhooks** → choose **Page** → **Subscribe to this object**:
   - Callback URL: `https://tnqcxwkvmclvgfumdofg.supabase.co/functions/v1/meta-lead-webhook`
   - Verify token: the same string as `META_VERIFY_TOKEN`
   - Then find **leadgen** in the field list and click **Subscribe**.
5. **Connect the Page to the app.** In Graph API Explorer, with the Page token selected, run:
   `POST /{your-page-id}/subscribed_apps?subscribed_fields=leadgen`
6. **Map forms to projects.** In the app → **Lead Capture → Meta lead forms**: enter the Page ID, the
   lead form ID (Ads Manager → Forms library) and the project its leads belong to.
7. **Make sure a sharing rule exists** for source "Meta Ads" (Part B step 5).
8. **Test.** Open https://developers.facebook.com/tools/lead-ads-testing, pick the Page and form, click
   **Create lead**. Within a few seconds it appears in **Buyer Leads** and under "Recent deliveries
   from Meta" in Lead Capture. A delivery marked `unmapped` means step 6 is missing for that form;
   `failed` shows the reason next to it.

Important: while the Meta app is in Development mode, only leads submitted by the app's own admins and
testers arrive. For real customers' leads, submit the app for review and request **Advanced Access**
for `leads_retrieval`, then switch the app to Live.

---

## Part F: dialing service (later)

The Power Dialer works today: **Call** opens the phone's own dialer, and outcomes, callbacks and call
history are saved. To have the CRM place the call, connect both sides and record it, you need a cloud
telephony provider with a click-to-call API (for example Exotel, MyOperator, Knowlarity or TeleCMI).
Choose one, get its API key and a virtual number, and the integration can then be built.

---

## Final checklist before you tell the team

- [ ] You can sign in on the live address from a phone
- [ ] Public sign-ups are off
- [ ] Site URL and reset-password redirect are set
- [ ] Every team member has a login and has signed in once
- [ ] At least one developer, one project and one sharing rule exist
- [ ] A test lead appears and is assigned to someone
- [ ] (If Part D done) the test lead received a WhatsApp message
- [ ] (If Part E done) Meta's testing tool creates a lead in the app
- [ ] The firm's name replaces "BrokerDeck" in `src/config/brand.tsx` and on the privacy policy page

## If something goes wrong

| What you see | Likely cause | Fix |
|---|---|---|
| "The database is not connected yet" on the login page | Hosting has no environment variables | Add both `VITE_…` values and redeploy |
| Sign-in works but screens say "Access Denied" or are empty | The account has no role | Run the SQL in A1, or assign a role in Team |
| Page refresh gives 404 on the live site | Rewrite rule missing | Vercel: keep `vercel.json`. Apache: upload `.htaccess` |
| "Add employee" fails | Function not reachable or you are not Super Admin | Check Edge Functions shows `create-employee-account` as active |
| WhatsApp messages stay "queued" | Gateway asleep or not linked | Open Preferences → WhatsApp, re-scan; check the gateway host is running |
| Meta test lead does not arrive | Verify token mismatch, or Page not subscribed | Redo E4 and E5; check Edge Functions → meta-lead-webhook → Logs |
