// Sends one notification, to one account, on every phone it is signed in on.
//
// Called by the database (0019_push_on_events.sql) when an order line, an
// order status or a message is written. It is not called by the apps: a phone
// that is asleep still gets the notification.
//
// Secrets it needs, set on the function:
//   FCM_SERVICE_ACCOUNT  the Firebase service-account JSON, as one string
// SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are provided by the platform.
import { serve } from "https://deno.land/std@0.208.0/http/server.ts";

const SA = JSON.parse(Deno.env.get("FCM_SERVICE_ACCOUNT") ?? "{}");
const SUPABASE_URL = Deno.env.get("SUPABASE_URL") ?? "";
const SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

const enc = new TextEncoder();

function b64url(bytes: Uint8Array): string {
  let s = "";
  for (const b of bytes) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function b64urlJson(value: unknown): string {
  return b64url(enc.encode(JSON.stringify(value)));
}

function pemToBytes(pem: string): Uint8Array {
  const body = pem
    .replace(/-----BEGIN PRIVATE KEY-----/, "")
    .replace(/-----END PRIVATE KEY-----/, "")
    .replace(/\s/g, "");
  const raw = atob(body);
  const out = new Uint8Array(raw.length);
  for (let i = 0; i < raw.length; i++) out[i] = raw.charCodeAt(i);
  return out;
}

/// An OAuth2 access token for FCM, minted from the service account.
async function googleAccessToken(): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const header = b64urlJson({ alg: "RS256", typ: "JWT" });
  const claims = b64urlJson({
    iss: SA.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: SA.token_uri ?? "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  });
  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemToBytes(SA.private_key ?? ""),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = new Uint8Array(
    await crypto.subtle.sign(
      "RSASSA-PKCS1-v1_5",
      key,
      enc.encode(`${header}.${claims}`),
    ),
  );
  const assertion = `${header}.${claims}.${b64url(signature)}`;
  const res = await fetch(SA.token_uri ?? "https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  const json = await res.json();
  if (!res.ok) throw new Error(`token: ${res.status} ${JSON.stringify(json)}`);
  return json.access_token as string;
}

async function tokensFor(userId: string): Promise<string[]> {
  const res = await fetch(
    `${SUPABASE_URL}/rest/v1/device_tokens?select=token&user_id=eq.${userId}`,
    {
      headers: {
        apikey: SERVICE_KEY,
        Authorization: `Bearer ${SERVICE_KEY}`,
      },
    },
  );
  if (!res.ok) return [];
  const rows = await res.json();
  return (rows as Array<{ token: string }>).map((r) => r.token);
}

async function dropToken(token: string): Promise<void> {
  await fetch(`${SUPABASE_URL}/rest/v1/device_tokens?token=eq.${token}`, {
    method: "DELETE",
    headers: { apikey: SERVICE_KEY, Authorization: `Bearer ${SERVICE_KEY}` },
  });
}

serve(async (req: Request) => {
  if (req.method !== "POST") return new Response("method", { status: 405 });
  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return new Response("bad json", { status: 400 });
  }

  const userId = String(body.to_id ?? "");
  const title = String(body.title ?? "Ordbek");
  const text = String(body.body ?? "");
  const type = String(body.type ?? "");
  const id = String(body.id ?? "");
  if (!userId) return new Response("no recipient", { status: 400 });

  try {
    const tokens = await tokensFor(userId);
    if (tokens.length === 0) return new Response("no devices", { status: 200 });

    const access = await googleAccessToken();
    const projectId = SA.project_id as string;
    let sent = 0;
    for (const token of tokens) {
      const res = await fetch(
        `https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`,
        {
          method: "POST",
          headers: {
            Authorization: `Bearer ${access}`,
            "Content-Type": "application/json",
          },
          body: JSON.stringify({
            message: {
              token,
              notification: { title, body: text },
              data: { type, id },
              android: {
                priority: "HIGH",
                notification: { channel_id: "ordbek" },
              },
            },
          }),
        },
      );
      if (res.ok) {
        sent++;
      } else if (res.status === 404 || res.status === 400) {
        // The phone is gone or the address is stale: stop keeping it.
        await dropToken(token);
      }
    }
    return new Response(JSON.stringify({ sent, devices: tokens.length }), {
      headers: { "Content-Type": "application/json" },
    });
  } catch (error) {
    return new Response(JSON.stringify({ error: `${error}` }), {
      status: 500,
      headers: { "Content-Type": "application/json" },
    });
  }
});
