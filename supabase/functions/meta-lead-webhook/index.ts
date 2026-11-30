// @ts-nocheck — Deno edge function; type-checked by Deno toolchain, not tsc.
// Receives Meta (Facebook / Instagram) lead-ad webhooks and turns each one into a lead.
//
// Secrets (Supabase → Edge Functions → Secrets):
//   META_VERIFY_TOKEN        any string you choose; the same one typed into Meta's webhook form
//   META_APP_SECRET          the Meta app's secret, used to verify each delivery really came from Meta
//   META_PAGE_ACCESS_TOKEN   long-lived Page token with leads_retrieval permission
// Deploy with JWT verification OFF: Meta cannot send a Supabase JWT. The
// signature check below is what authenticates the caller.
import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

const GRAPH = "https://graph.facebook.com/v21.0";

const hex = (buf: ArrayBuffer) => [...new Uint8Array(buf)].map((b) => b.toString(16).padStart(2, "0")).join("");

async function validSignature(raw: string, header: string | null, secret: string) {
  if (!header?.startsWith("sha256=")) return false;
  const key = await crypto.subtle.importKey("raw", new TextEncoder().encode(secret), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  const expected = hex(await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(raw)));
  const got = header.slice(7);
  if (got.length !== expected.length) return false;
  let diff = 0;
  for (let i = 0; i < got.length; i++) diff |= got.charCodeAt(i) ^ expected.charCodeAt(i);
  return diff === 0;
}

const pick = (fields: Record<string, string>, names: string[]) => {
  for (const n of names) if (fields[n]) return fields[n];
  return "";
};

Deno.serve(async (req) => {
  const url = new URL(req.url);

  // Meta's one-time handshake when the webhook is saved
  if (req.method === "GET") {
    const ok = url.searchParams.get("hub.mode") === "subscribe" &&
      !!Deno.env.get("META_VERIFY_TOKEN") &&
      url.searchParams.get("hub.verify_token") === Deno.env.get("META_VERIFY_TOKEN");
    return new Response(ok ? url.searchParams.get("hub.challenge") ?? "" : "forbidden", { status: ok ? 200 : 403 });
  }
  if (req.method !== "POST") return new Response("method not allowed", { status: 405 });

  const raw = await req.text();
  const secret = Deno.env.get("META_APP_SECRET");
  if (!secret || !(await validSignature(raw, req.headers.get("x-hub-signature-256"), secret))) {
    return new Response("invalid signature", { status: 401 });
  }

  const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const token = Deno.env.get("META_PAGE_ACCESS_TOKEN");
  let body: any;
  try { body = JSON.parse(raw); } catch { return new Response("bad json", { status: 400 }); }

  for (const entry of body?.entry ?? []) {
    for (const change of entry?.changes ?? []) {
      if (change?.field !== "leadgen") continue;
      const v = change.value ?? {};
      const leadgenId = String(v.leadgen_id ?? "");
      if (!leadgenId) continue;

      // Meta retries deliveries; the unique leadgen_id makes a repeat a no-op
      const { data: ev, error: evErr } = await db.from("meta_lead_events")
        .insert({ leadgen_id: leadgenId, form_id: String(v.form_id ?? ""), page_id: String(v.page_id ?? ""), payload: v })
        .select("id").single();
      if (evErr) continue;

      const fail = (error: string) => db.from("meta_lead_events").update({ status: "failed", error }).eq("id", ev.id);
      try {
        const { data: form } = await db.from("meta_lead_forms").select("project_id")
          .eq("form_id", String(v.form_id ?? "")).eq("is_active", true).maybeSingle();
        if (!form) { await db.from("meta_lead_events").update({ status: "unmapped", error: "Form is not mapped to a project in Lead Capture" }).eq("id", ev.id); continue; }
        if (!token) { await fail("META_PAGE_ACCESS_TOKEN secret is not set"); continue; }

        const res = await fetch(`${GRAPH}/${encodeURIComponent(leadgenId)}?fields=field_data,created_time,ad_name,campaign_name`, {
          headers: { Authorization: `Bearer ${token}` },
        });
        const lead = await res.json();
        if (!res.ok) { await fail(lead?.error?.message ?? `Graph API ${res.status}`); continue; }

        const fields: Record<string, string> = {};
        for (const f of lead.field_data ?? []) fields[String(f.name).toLowerCase()] = String(f.values?.[0] ?? "");
        const name = pick(fields, ["full_name", "name"]) || [fields["first_name"], fields["last_name"]].filter(Boolean).join(" ") || "Meta lead";
        const phone = pick(fields, ["phone_number", "phone", "mobile", "mobile_number", "whatsapp_number"]);
        if (!phone) { await fail("Lead has no phone number field"); continue; }

        const extras = Object.entries(fields)
          .filter(([k]) => !["full_name", "name", "first_name", "last_name", "phone_number", "phone", "email", "city"].includes(k))
          .map(([k, val]) => `${k.replace(/_/g, " ")}: ${val}`).join("; ");

        const { data: created, error: leadErr } = await db.from("leads").insert({
          customer_name: name.slice(0, 120),
          mobile: phone,
          email: fields["email"] || null,
          city: fields["city"] || null,
          project_id: form.project_id,
          source: "Meta Ads",
          status: "new",
          meta_leadgen_id: leadgenId,
          lead_number: "PENDING", // replaced by the assign_lead_number trigger
          notes: [lead.campaign_name && `Campaign: ${lead.campaign_name}`, lead.ad_name && `Ad: ${lead.ad_name}`, extras].filter(Boolean).join(" | ") || null,
        }).select("id").single();

        if (leadErr) { await fail(leadErr.message); continue; }
        await db.from("meta_lead_events").update({ status: "created", lead_id: created.id }).eq("id", ev.id);
      } catch (e) {
        await fail(String(e?.message ?? e));
      }
    }
  }
  // Always 200 once the signature is valid, so Meta does not disable the subscription
  return new Response("ok", { status: 200 });
});
