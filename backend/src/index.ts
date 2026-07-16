import { SignJWT, jwtVerify, createRemoteJWKSet } from "jose";

export interface Env {
  DB: D1Database;
  SESSION_SECRET: string;
  APPLE_AUDIENCE: string;
}

const APPLE_JWKS = createRemoteJWKSet(new URL("https://appleid.apple.com/auth/keys"));

function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "content-type": "application/json" },
  });
}

function corsHeaders(): Record<string, string> {
  return {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
    "Access-Control-Allow-Headers": "Content-Type, Authorization",
  };
}

function sessionSecret(env: Env): Uint8Array {
  return new TextEncoder().encode(env.SESSION_SECRET);
}

async function verifySession(request: Request, env: Env): Promise<string | null> {
  const auth = request.headers.get("Authorization");
  if (!auth?.startsWith("Bearer ")) return null;
  const token = auth.slice(7);
  try {
    const { payload } = await jwtVerify(token, sessionSecret(env), { issuer: "hairpin-api" });
    return typeof payload.sub === "string" ? payload.sub : null;
  } catch {
    return null;
  }
}

async function handleAppleAuth(request: Request, env: Env): Promise<Response> {
  const body = await request.json<{ identityToken?: string; displayName?: string }>();
  if (!body.identityToken) return json({ error: "identityToken required" }, 400);

  let appleSub: string;
  try {
    const { payload } = await jwtVerify(body.identityToken, APPLE_JWKS, {
      issuer: "https://appleid.apple.com",
      audience: env.APPLE_AUDIENCE,
    });
    if (typeof payload.sub !== "string") throw new Error("missing sub");
    appleSub = payload.sub;
  } catch {
    return json({ error: "Invalid Apple identity token" }, 401);
  }

  const existing = await env.DB.prepare("SELECT id, display_name FROM users WHERE apple_sub = ?")
    .bind(appleSub)
    .first<{ id: string; display_name: string }>();

  let userId: string;
  let displayName: string;
  if (existing) {
    userId = existing.id;
    displayName = existing.display_name;
  } else {
    userId = crypto.randomUUID();
    displayName = (body.displayName?.trim() || "Driver").slice(0, 40);
    await env.DB.prepare(
      "INSERT INTO users (id, apple_sub, display_name, created_at) VALUES (?, ?, ?, ?)"
    )
      .bind(userId, appleSub, displayName, Date.now())
      .run();
  }

  const sessionToken = await new SignJWT({})
    .setProtectedHeader({ alg: "HS256" })
    .setSubject(userId)
    .setIssuer("hairpin-api")
    .setIssuedAt()
    .setExpirationTime("180d")
    .sign(sessionSecret(env));

  return json({ userId, displayName, sessionToken });
}

async function handleDriveSync(request: Request, env: Env): Promise<Response> {
  const userId = await verifySession(request, env);
  if (!userId) return json({ error: "Unauthorized" }, 401);

  const body = await request.json<{ driveId?: string; distanceMeters?: number; drivenAt?: number; title?: string }>();
  if (!body.driveId || typeof body.distanceMeters !== "number" || body.distanceMeters < 0) {
    return json({ error: "driveId and distanceMeters required" }, 400);
  }

  await env.DB.prepare(
    `INSERT INTO drive_submissions (id, user_id, drive_id, distance_meters, driven_at, submitted_at, title)
     VALUES (?, ?, ?, ?, ?, ?, ?)
     ON CONFLICT(drive_id) DO NOTHING`
  )
    .bind(
      crypto.randomUUID(),
      userId,
      body.driveId,
      body.distanceMeters,
      body.drivenAt ?? Date.now(),
      Date.now(),
      body.title?.slice(0, 80) ?? null
    )
    .run();

  return json({ ok: true });
}

async function handleLeaderboard(request: Request, env: Env): Promise<Response> {
  const url = new URL(request.url);
  const limit = Math.min(100, Math.max(1, Number(url.searchParams.get("limit") ?? 50)));

  const { results } = await env.DB.prepare(
    `SELECT u.id as userId, u.display_name as displayName,
            COALESCE(SUM(d.distance_meters), 0) as totalDistanceMeters,
            COUNT(d.id) as driveCount
     FROM users u
     LEFT JOIN drive_submissions d ON d.user_id = u.id
     GROUP BY u.id
     ORDER BY totalDistanceMeters DESC
     LIMIT ?`
  )
    .bind(limit)
    .all();

  return json({ leaderboard: results });
}

async function handleFeed(request: Request, env: Env): Promise<Response> {
  const url = new URL(request.url);
  const limit = Math.min(50, Math.max(1, Number(url.searchParams.get("limit") ?? 20)));

  const { results } = await env.DB.prepare(
    `SELECT d.id as id, u.id as userId, u.display_name as displayName,
            d.title as title, d.distance_meters as distanceMeters, d.driven_at as drivenAt
     FROM drive_submissions d
     JOIN users u ON u.id = d.user_id
     ORDER BY d.submitted_at DESC
     LIMIT ?`
  )
    .bind(limit)
    .all();

  return json({ feed: results });
}

async function handleUserProfile(userId: string, env: Env): Promise<Response> {
  const user = await env.DB.prepare("SELECT id, display_name, created_at FROM users WHERE id = ?")
    .bind(userId)
    .first<{ id: string; display_name: string; created_at: number }>();
  if (!user) return json({ error: "Not found" }, 404);

  const stats = await env.DB.prepare(
    `SELECT COALESCE(SUM(distance_meters), 0) as totalDistanceMeters, COUNT(*) as driveCount
     FROM drive_submissions WHERE user_id = ?`
  )
    .bind(userId)
    .first<{ totalDistanceMeters: number; driveCount: number }>();

  return json({
    userId: user.id,
    displayName: user.display_name,
    memberSince: user.created_at,
    totalDistanceMeters: stats?.totalDistanceMeters ?? 0,
    driveCount: stats?.driveCount ?? 0,
  });
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    if (request.method === "OPTIONS") {
      return new Response(null, { headers: corsHeaders() });
    }

    const url = new URL(request.url);
    let response: Response;

    try {
      if (request.method === "POST" && url.pathname === "/auth/apple") {
        response = await handleAppleAuth(request, env);
      } else if (request.method === "POST" && url.pathname === "/drives/sync") {
        response = await handleDriveSync(request, env);
      } else if (request.method === "GET" && url.pathname === "/leaderboard") {
        response = await handleLeaderboard(request, env);
      } else if (request.method === "GET" && url.pathname === "/feed") {
        response = await handleFeed(request, env);
      } else if (request.method === "GET" && url.pathname.startsWith("/users/")) {
        response = await handleUserProfile(url.pathname.slice("/users/".length), env);
      } else {
        response = json({ error: "Not found" }, 404);
      }
    } catch {
      response = json({ error: "Internal error" }, 500);
    }

    const headers = new Headers(response.headers);
    for (const [k, v] of Object.entries(corsHeaders())) headers.set(k, v);
    return new Response(response.body, { status: response.status, headers });
  },
};
