import { createRemoteJWKSet, jwtVerify } from "npm:jose@5.9.6";

/**
 * HY Academy - Bunny Stream administrative proxy.
 *
 * Security model:
 * - Bunny Stream API key is read only from Supabase Edge Function Secrets.
 * - The Flutter client sends a Firebase ID token in Authorization: Bearer.
 * - This function verifies the Firebase token and reads the caller's own
 *   HY Academy user profile and, for moderators, the linked sub_admins record.
 * - Video bytes are uploaded directly from the client to Bunny using a short-
 *   lived TUS signature returned by createUpload. They do not pass through
 *   Supabase Storage or this function.
 *
 * Required Supabase secrets:
 *   BUNNY_STREAM_API_KEY
 *   BUNNY_CDN_TOKEN_AUTH_KEY
 *
 * Optional Supabase secrets:
 *   BUNNY_STREAM_LIBRARY_ID (preferred) or BUNNY_LIBRARY_ID
 */

const FIREBASE_PROJECT_ID = "hy-aqar";

// This is the reserved primary-admin phone configured in HY Academy's login.
// It is an identifier, not a password or API secret.
const PRIMARY_ADMIN_PHONE_DIGITS = "963967834966";

const BUNNY_LIBRARY_ID =
  Deno.env.get("BUNNY_STREAM_LIBRARY_ID")?.trim() ||
  Deno.env.get("BUNNY_LIBRARY_ID")?.trim() ||
  "828001";

const BUNNY_API_KEY = Deno.env.get("BUNNY_STREAM_API_KEY")?.trim() ?? "";
const BUNNY_CDN_TOKEN_AUTH_KEY =
  Deno.env.get("BUNNY_CDN_TOKEN_AUTH_KEY")?.trim() ?? "";
const BUNNY_CDN_HOST = "vz-24a7540d-e3b.b-cdn.net";

const FIREBASE_JWKS = createRemoteJWKSet(
  new URL(
    "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com",
  ),
);

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, apikey, x-client-info, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Max-Age": "86400",
  "Content-Type": "application/json; charset=utf-8",
  "Cache-Control": "no-store",
};

class HttpError extends Error {
  readonly status: number;

  constructor(status: number, message: string) {
    super(message);
    this.name = "HttpError";
    this.status = status;
  }
}

type FirestoreDocument = {
  name?: string;
  fields?: Record<string, any>;
};

type AdminContext = {
  uid: string;
  isPrimaryAdmin: boolean;
  subAdminDocument?: FirestoreDocument;
};

function respond(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: CORS_HEADERS,
  });
}

function stringField(
  doc: FirestoreDocument | null,
  fieldName: string,
): string {
  const value = doc?.fields?.[fieldName]?.stringValue;
  return typeof value === "string" ? value.trim() : "";
}

function boolField(
  doc: FirestoreDocument | null,
  fieldName: string,
): boolean {
  return doc?.fields?.[fieldName]?.booleanValue === true;
}

function normalizePhone(value: string): string {
  return value.replace(/\D/g, "");
}

function getFirebaseToken(request: Request): string {
  const header = request.headers.get("Authorization") ?? "";
  const match = header.match(/^Bearer\s+(.+)$/i);

  if (!match) {
    throw new HttpError(401, "يجب تسجيل الدخول إلى HY Academy أولاً.");
  }

  const token = match[1].trim();
  if (token.length < 100 || token.length > 10_000) {
    throw new HttpError(401, "رمز تسجيل الدخول غير صالح.");
  }

  return token;
}

function firestoreReadError(status: number): HttpError {
  if (status === 401) {
    return new HttpError(401, "انتهت جلسة Firebase. سجّل الدخول مجدداً.");
  }

  if (status === 403) {
    return new HttpError(
      503,
      "تعذرت قراءة ملف الصلاحيات من Firestore. راجع قواعد Firestore للسماح للمستخدم بقراءة ملفه وسجل المشرف المرتبط به فقط.",
    );
  }

  return new HttpError(
    503,
    `تعذر الاتصال بـ Firestore للتحقق من الصلاحيات (HTTP ${status}).`,
  );
}

/** Read one Firestore document using the caller's Firebase ID token.
 * Firestore Security Rules remain enforced; this function does not use an
 * Admin SDK or a service-account key to bypass those rules.
 */
async function getFirestoreDocument(
  collection: string,
  documentId: string,
  firebaseToken: string,
): Promise<FirestoreDocument | null> {
  const url =
    `https://firestore.googleapis.com/v1/projects/${FIREBASE_PROJECT_ID}` +
    `/databases/(default)/documents/${collection}/${encodeURIComponent(documentId)}`;

  const response = await fetch(url, {
    method: "GET",
    headers: {
      Authorization: `Bearer ${firebaseToken}`,
    },
  });

  if (response.status === 404) return null;
  if (!response.ok) throw firestoreReadError(response.status);

  return await response.json();
}

/**
 * Verify Firebase ID token and resolve HY Academy's existing admin model.
 *
 * In the current HY Academy Flutter code:
 * - primary admin signs in through Firebase Auth and gets users/{authUid}
 *   with isAdmin=true, role=admin, phone=+963967834966, and no subAdminId;
 * - each moderator gets users/{authUid} with isAdmin=true, role=admin,
 *   subAdminId=<sub_admins document ID>;
 * - sub_admins/{id} contains authUid, isActive and permissions.
 */
async function verifyFirebaseAdmin(
  firebaseToken: string,
): Promise<AdminContext> {
  let payload: Record<string, unknown>;

  try {
    const verified = await jwtVerify(firebaseToken, FIREBASE_JWKS, {
      algorithms: ["RS256"],
      issuer: `https://securetoken.google.com/${FIREBASE_PROJECT_ID}`,
      audience: FIREBASE_PROJECT_ID,
      clockTolerance: 10,
    });
    payload = verified.payload as Record<string, unknown>;
  } catch {
    throw new HttpError(401, "جلسة Firebase غير صحيحة أو انتهت صلاحيتها.");
  }

  const uid = String(payload.sub ?? "").trim();
  if (!uid) {
    throw new HttpError(401, "معرّف مستخدم Firebase غير موجود.");
  }

  // HY Academy writes the authenticated profile under the Firebase Auth UID.
  const userDoc = await getFirestoreDocument("users", uid, firebaseToken);
  if (!userDoc) {
    throw new HttpError(403, "لا يوجد ملف HY Academy مرتبط بحساب Firebase هذا.");
  }

  const profileIsAdmin =
    boolField(userDoc, "isAdmin") ||
    stringField(userDoc, "role").toLowerCase() === "admin";

  if (!profileIsAdmin) {
    throw new HttpError(403, "هذه العملية متاحة للأدمن والمشرفين المخولين فقط.");
  }

  // Moderators are linked explicitly from users/{uid}.subAdminId.
  // Never infer that a moderator is the primary admin just because the
  // profile has isAdmin=true: the link must be checked first.
  const subAdminId = stringField(userDoc, "subAdminId");
  if (subAdminId) {
    const subAdminDoc = await getFirestoreDocument(
      "sub_admins",
      subAdminId,
      firebaseToken,
    );

    if (!subAdminDoc) {
      throw new HttpError(403, "سجل المشرف الفرعي المرتبط بالحساب غير موجود.");
    }

    if (stringField(subAdminDoc, "authUid") !== uid) {
      throw new HttpError(403, "معرّف Firebase لا يطابق حساب المشرف.");
    }

    if (!boolField(subAdminDoc, "isActive")) {
      throw new HttpError(403, "حساب المشرف الفرعي غير مفعّل.");
    }

    return {
      uid,
      isPrimaryAdmin: false,
      subAdminDocument: subAdminDoc,
    };
  }

  // The app's primary admin is reserved by phone number. This extra check
  // prevents another profile with a loose isAdmin flag from becoming primary.
  const profilePhone = normalizePhone(stringField(userDoc, "phone"));
  if (profilePhone !== PRIMARY_ADMIN_PHONE_DIGITS) {
    throw new HttpError(403, "هذا الحساب ليس الأدمن الأساسي.");
  }

  return { uid, isPrimaryAdmin: true };
}

function permissionForSection(section: string): string {
  // Verified against HY Academy's sub-admin form and saved permissions map.
  if (section === "university") return "courses";
  if (section === "training") return "trainingCourses";
  throw new HttpError(400, "قسم الفيديو غير معروف.");
}

function assertSectionPermission(
  admin: AdminContext,
  section: string | undefined,
): void {
  if (admin.isPrimaryAdmin) return;

  if (!section) {
    throw new HttpError(
      403,
      "لا يمكن تحديد قسم الفيديو للتحقق من صلاحية هذا المشرف.",
    );
  }

  const requiredPermission = permissionForSection(section);
  const permissionFields =
    admin.subAdminDocument?.fields?.permissions?.mapValue?.fields ?? {};

  if (permissionFields[requiredPermission]?.booleanValue !== true) {
    throw new HttpError(
      403,
      requiredPermission === "courses"
        ? "لا يملك هذا المشرف صلاحية إدارة الكورسات والمواد الجامعية."
        : "لا يملك هذا المشرف صلاحية إدارة الدورات التدريبية لسوق العمل.",
    );
  }
}

function assertBunnyConfigured(): void {
  if (!BUNNY_API_KEY) {
    throw new HttpError(
      500,
      "مفتاح BUNNY_STREAM_API_KEY غير محفوظ في Supabase Edge Function Secrets.",
    );
  }

  if (!/^\d+$/.test(BUNNY_LIBRARY_ID)) {
    throw new HttpError(500, "Bunny Library ID غير صالح.");
  }
}

async function readBunnyError(response: Response): Promise<string> {
  const body = await response.text().catch(() => "");
  return body.slice(0, 600);
}

/** Create a Bunny video record and return a short-lived TUS authorization.
 * The video bytes are uploaded directly by Flutter to Bunny, not through
 * this Edge Function and not through Supabase Storage.
 */
async function createUpload(
  body: any,
  token: string,
): Promise<Record<string, unknown>> {
  const section = String(body?.section ?? "").trim();
  const title = String(body?.title ?? "").trim();

  if (section !== "university" && section !== "training") {
    throw new HttpError(400, "قسم الكورس غير صحيح.");
  }
  if (!title || title.length > 240) {
    throw new HttpError(400, "عنوان الفيديو غير صحيح.");
  }

  const admin = await verifyFirebaseAdmin(token);
  assertSectionPermission(admin, section);
  assertBunnyConfigured();

  const createResponse = await fetch(
    `https://video.bunnycdn.com/library/${BUNNY_LIBRARY_ID}/videos`,
    {
      method: "POST",
      headers: {
        AccessKey: BUNNY_API_KEY,
        Accept: "application/json",
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ title }),
    },
  );

  const createText = await createResponse.text();
  let video: Record<string, unknown> = {};
  try {
    video = createText ? JSON.parse(createText) : {};
  } catch {
    video = {};
  }

  if (!createResponse.ok) {
    throw new HttpError(
      502,
      `رفض Bunny إنشاء الفيديو (HTTP ${createResponse.status}): ${createText.slice(0, 600)}`,
    );
  }

  const videoId = String(video.guid ?? "").trim();
  if (!videoId) {
    throw new HttpError(502, "لم يُرجع Bunny معرّف الفيديو.");
  }

  // Bunny Stream TUS signature: SHA256(libraryId + apiKey + expiry + videoId).
  const expirationTime = Math.floor(Date.now() / 1000) + 24 * 60 * 60;
  const signatureSource =
    `${BUNNY_LIBRARY_ID}${BUNNY_API_KEY}${expirationTime}${videoId}`;
  const digest = await crypto.subtle.digest(
    "SHA-256",
    new TextEncoder().encode(signatureSource),
  );
  const signature = Array.from(new Uint8Array(digest))
    .map((byte) => byte.toString(16).padStart(2, "0"))
    .join("");

  return {
    success: true,
    videoId,
    libraryId: BUNNY_LIBRARY_ID,
    expirationTime,
    signature,
    tusEndpoint: "https://video.bunnycdn.com/tusupload",
    embedUrl:
      `https://player.mediadelivery.net/embed/${BUNNY_LIBRARY_ID}/${videoId}`,
  };
}

/** Delete an asset from Bunny. Flutter cleans Firestore course references
 * and local/offline caches after this endpoint confirms deletion.
 */
async function deleteVideo(
  body: any,
  token: string,
): Promise<Record<string, unknown>> {
  const videoId = String(body?.videoId ?? "").trim();
  if (!/^[a-f0-9-]{20,80}$/i.test(videoId)) {
    throw new HttpError(400, "معرّف الفيديو غير صحيح.");
  }

  const admin = await verifyFirebaseAdmin(token);
  assertBunnyConfigured();

  const asset = await getFirestoreDocument("video_assets", videoId, token);
  const section = stringField(asset, "section");

  if (!admin.isPrimaryAdmin && !asset) {
    throw new HttpError(
      403,
      "لا يمكن التحقق من قسم الفيديو؛ لا يملك هذا المشرف صلاحية الحذف.",
    );
  }
  if (!admin.isPrimaryAdmin) {
    assertSectionPermission(admin, section);
  }

  const response = await fetch(
    `https://video.bunnycdn.com/library/${BUNNY_LIBRARY_ID}/videos/${encodeURIComponent(videoId)}`,
    {
      method: "DELETE",
      headers: {
        AccessKey: BUNNY_API_KEY,
        Accept: "application/json",
      },
    },
  );

  // Treat an already-deleted Bunny asset as a successful idempotent delete.
  if (!response.ok && response.status !== 404) {
    const details = await readBunnyError(response);
    throw new HttpError(
      502,
      `تعذر حذف الفيديو من Bunny (HTTP ${response.status}): ${details}`,
    );
  }

  return { success: true, videoId, deleted: true };
}

/** Check a registered video asset in Bunny. This is an admin operation. */
async function checkVideo(
  body: any,
  token: string,
): Promise<Record<string, unknown>> {
  const videoId = String(body?.videoId ?? "").trim();
  if (!/^[a-f0-9-]{20,80}$/i.test(videoId)) {
    throw new HttpError(400, "معرّف الفيديو غير صحيح.");
  }

  const admin = await verifyFirebaseAdmin(token);
  assertBunnyConfigured();

  const asset = await getFirestoreDocument("video_assets", videoId, token);
  if (!asset) {
    throw new HttpError(404, "الفيديو غير مسجل في HY Academy.");
  }

  if (!admin.isPrimaryAdmin) {
    assertSectionPermission(admin, stringField(asset, "section"));
  }

  const response = await fetch(
    `https://video.bunnycdn.com/library/${BUNNY_LIBRARY_ID}/videos/${encodeURIComponent(videoId)}`,
    {
      method: "GET",
      headers: {
        AccessKey: BUNNY_API_KEY,
        Accept: "application/json",
      },
    },
  );

  if (response.status === 404) {
    return { success: true, exists: false, videoId };
  }

  const responseText = await response.text();
  if (!response.ok) {
    throw new HttpError(
      502,
      `تعذر فحص الفيديو في Bunny (HTTP ${response.status}): ${responseText.slice(0, 400)}`,
    );
  }

  let video: Record<string, unknown> = {};
  try {
    video = responseText ? JSON.parse(responseText) : {};
  } catch {
    video = {};
  }

  return {
    success: true,
    exists: true,
    videoId,
    status: video.status ?? null,
    length: video.length ?? null,
    width: video.width ?? null,
    height: video.height ?? null,
  };
}


function firestoreValueString(value: any): string {
  if (!value || typeof value !== "object") return "";
  if (typeof value.stringValue === "string") return value.stringValue.trim();
  if (typeof value.timestampValue === "string") return value.timestampValue;
  if (typeof value.integerValue === "string") return value.integerValue;
  if (typeof value.doubleValue === "number") return String(value.doubleValue);
  return "";
}

function firestoreMapFields(value: any): Record<string, any> {
  return value?.mapValue?.fields ?? {};
}

function isFirestoreUnlockActive(unlockValue: any): boolean {
  if (!unlockValue || typeof unlockValue !== "object") return false;
  const fields = firestoreMapFields(unlockValue);
  if (fields.disabled?.booleanValue === true) return false;

  const activatedRaw = firestoreValueString(fields.activatedAt);
  if (!activatedRaw) {
    // HY Academy treats older unlock records without an activation date as
    // active until explicitly disabled. Keep that compatibility on the server.
    return true;
  }

  const activatedAt = Date.parse(activatedRaw);
  if (!Number.isFinite(activatedAt)) return false;

  const parsedDays = Number.parseInt(firestoreValueString(fields.durationDays), 10);
  const durationDays = Number.isFinite(parsedDays) && parsedDays > 0
    ? parsedDays
    : 120;
  const expiresAt = activatedAt + durationDays * 24 * 60 * 60 * 1000;
  return Date.now() < expiresAt;
}

function toBase64Url(bytes: Uint8Array): string {
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary)
    .replace(/\+/g, "-")
    .replace(/\//g, "_")
    .replace(/=+$/g, "");
}

async function signBunnyDirectoryUrl(
  videoGuid: string,
  relativePath: string,
  expires: number,
): Promise<string> {
  if (!BUNNY_CDN_TOKEN_AUTH_KEY) {
    throw new HttpError(
      500,
      "مفتاح BUNNY_CDN_TOKEN_AUTH_KEY غير محفوظ في Supabase Edge Function Secrets.",
    );
  }

  // Bunny CDN Token Authentication (directory/path token, V2):
  // HMAC-SHA256(key, signaturePath + expires + sorted signingData).
  // The token_path limits access to this video's folder. token_ignore_params
  // permits player/cache-busting query parameters without invalidating HLS.
  // No IP is bound because students may move between Wi-Fi and mobile networks.
  const pathPrefix = `/${videoGuid}/`;
  const signingParameters: Array<[string, string]> = [
    ["token_ignore_params", "true"],
    ["token_path", pathPrefix],
  ];
  signingParameters.sort(([left], [right]) => left.localeCompare(right));

  // Bunny signs raw parameter values, but URL-encodes values in the URL.
  const signingData = signingParameters
    .map(([key, value]) => `${key}=${value}`)
    .join("&");
  const urlData = signingParameters
    .map(([key, value]) => `${key}=${encodeURIComponent(value)}`)
    .join("&");
  const signingMessage = `${pathPrefix}${expires}${signingData}`;

  const hmacKey = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(BUNNY_CDN_TOKEN_AUTH_KEY),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const digest = new Uint8Array(
    await crypto.subtle.sign(
      "HMAC",
      hmacKey,
      new TextEncoder().encode(signingMessage),
    ),
  );
  const token = `HS256-${toBase64Url(digest)}`;

  // Directory-style path token: all relative HLS manifests and segments under
  // /{videoGuid}/ inherit the same token until expires.
  return `https://${BUNNY_CDN_HOST}/bcdn_token=${token}&${urlData}&expires=${expires}${pathPrefix}${relativePath}`;
}

/**
 * Resolve the highest MP4 fallback rendition that actually exists for this
 * Bunny video. MP4 fallback is generated per-library/per-upload and is not
 * guaranteed to include play_720p.mp4 for every source resolution.
 */
async function resolveMp4PlaybackPath(
  videoGuid: string,
  expires: number,
): Promise<{ path: string; resolution: string }> {
  assertBunnyConfigured();

  const metadataResponse = await fetch(
    `https://video.bunnycdn.com/library/${BUNNY_LIBRARY_ID}/videos/${encodeURIComponent(videoGuid)}`,
    {
      method: "GET",
      headers: { AccessKey: BUNNY_API_KEY, Accept: "application/json" },
      signal: AbortSignal.timeout(10_000),
    },
  );

  if (metadataResponse.status === 404) {
    throw new HttpError(404, "الفيديو غير موجود في مكتبة Bunny.");
  }
  if (!metadataResponse.ok) {
    const details = await readBunnyError(metadataResponse);
    throw new HttpError(502, `تعذر قراءة دقة الفيديو من Bunny (HTTP ${metadataResponse.status}): ${details}`);
  }

  let video: Record<string, unknown> = {};
  try {
    video = await metadataResponse.json();
  } catch {
    throw new HttpError(502, "أعاد Bunny بيانات فيديو غير قابلة للقراءة.");
  }

  const rawResolutions = video.availableResolutions;
  const resolutionValues: string[] = Array.isArray(rawResolutions)
    ? rawResolutions.map((value: unknown) => String(value))
    : typeof rawResolutions === "string"
    ? rawResolutions.split(",")
    : [];

  const candidates = new Set<number>();
  for (const value of resolutionValues) {
    const match = value.match(/(\d{3,4})\s*p?/i);
    const height = match ? Number.parseInt(match[1], 10) : 0;
    if (height >= 144 && height <= 4320) candidates.add(height);
  }

  // Some Bunny API responses omit availableResolutions until encoding is
  // complete. The shorter video dimension is the portrait/landscape-safe
  // source resolution (e.g. 854x480 and 480x854 are both 480p).
  if (candidates.size === 0) {
    const width = Number(video.width ?? 0);
    const height = Number(video.height ?? 0);
    if (width <= 0 || height <= 0) {
      throw new HttpError(409,
        "لا تزال معالجة الفيديو جارية على Bunny أو لم تُحدّد دقته بعد. انتظر اكتمال المعالجة ثم أعد تنزيله.");
    }
    const sourceResolution = Math.min(width, height);
    for (const quality of [2160, 1440, 1080, 720, 480, 360, 240]) {
      if (sourceResolution >= quality) candidates.add(quality);
    }
  }
  if (candidates.size === 0) {
    for (const quality of [1080, 720, 480, 360, 240]) candidates.add(quality);
  }

  const ordered = [...candidates].sort((a, b) => b - a);
  for (const quality of ordered) {
    const resolution = `${quality}p`;
    const path = `play_${resolution}.mp4`;
    const url = await signBunnyDirectoryUrl(videoGuid, path, expires);
    let response: Response;
    try {
      response = await fetch(url, {
        method: "HEAD",
        signal: AbortSignal.timeout(8_000),
      });
    } catch (error) {
      throw new HttpError(502, `تعذر التحقق من ملف MP4 على Bunny: ${String(error)}`);
    }

    // A few CDN configurations do not implement HEAD. In that case, request
    // only the first byte and cancel the response immediately.
    if (response.status === 405 || response.status === 501) {
      try {
        response = await fetch(url, {
          method: "GET",
          headers: { Range: "bytes=0-0" },
          signal: AbortSignal.timeout(8_000),
        });
      } catch (error) {
        throw new HttpError(502, `تعذر التحقق من ملف MP4 على Bunny: ${String(error)}`);
      }
      const status = response.status;
      try { await response.body?.cancel(); } catch { /* no-op */ }
      if (status === 200 || status === 206) return { path, resolution };
      if (status === 404) continue;
      throw new HttpError(502, `تعذر التحقق من ملف MP4 على Bunny (HTTP ${status}).`);
    }

    if (response.status === 200 || response.status === 206) {
      return { path, resolution };
    }
    if (response.status === 404) continue;
    throw new HttpError(502, `تعذر التحقق من ملف MP4 على Bunny (HTTP ${response.status}).`);
  }

  throw new HttpError(409,
    "لا يوجد ملف MP4 جاهز لهذا الفيديو. تأكد من تفعيل MP4 Fallback في إعدادات مكتبة Bunny قبل رفع الفيديو، وانتظر انتهاء المعالجة. الفيديوهات التي رُفعت قبل تفعيل الخيار قد تحتاج إلى إعادة رفعها بعد تفعيله. تشغيل HLS قد يعمل، لكن التنزيل الكامل دون اتصال يحتاج ملف MP4 موجوداً.");
}

async function signPlaybackUrl(
  body: any,
  firebaseToken: string,
): Promise<Record<string, unknown>> {
  const videoGuid = String(body?.videoGuid ?? body?.videoId ?? "").trim();
  if (!/^[a-f0-9-]{20,80}$/i.test(videoGuid)) {
    throw new HttpError(400, "معرّف الفيديو غير صحيح.");
  }

  const asset = await getFirestoreDocument("video_assets", videoGuid, firebaseToken);
  if (!asset) {
    throw new HttpError(404, "هذا الفيديو حُذف أو لم يعد مسجلاً في HY Academy.");
  }

  const assetStatus = stringField(asset, "status").toLowerCase();
  if (assetStatus === "deleted" || assetStatus === "upload_failed" || assetStatus === "uploading") {
    throw new HttpError(404, "هذا الفيديو غير جاهز للمشاهدة أو لم يعد متاحاً.");
  }

  const section = stringField(asset, "section");
  const courseId = stringField(asset, "courseId");
  if ((section !== "university" && section !== "training") ||
      !courseId || courseId === "draft") {
    throw new HttpError(409, "بيانات ربط الفيديو بالكورس غير مكتملة.");
  }

  const courseCollection = section === "training" ? "training_courses" : "courses";
  const course = await getFirestoreDocument(courseCollection, courseId, firebaseToken);
  if (!course) {
    throw new HttpError(404, "الكورس المرتبط بالفيديو غير موجود.");
  }

  const lectures = course.fields?.lectures?.arrayValue?.values ?? [];
  const stillLinked = lectures.some((lecture: any) => {
    const fields = lecture?.mapValue?.fields ?? {};
    return firestoreValueString(fields.videoGuid) === videoGuid;
  });
  if (!stillLinked) {
    throw new HttpError(404, "الفيديو لم يعد مرتبطاً بمحاضرة منشورة في هذا الكورس.");
  }

  // Verify the caller's Firebase ID token and their HY Academy profile.
  let uid = "";
  try {
    const verified = await jwtVerify(firebaseToken, FIREBASE_JWKS, {
      algorithms: ["RS256"],
      issuer: `https://securetoken.google.com/${FIREBASE_PROJECT_ID}`,
      audience: FIREBASE_PROJECT_ID,
      clockTolerance: 10,
    });
    uid = String(verified.payload.sub ?? "").trim();
  } catch {
    throw new HttpError(401, "جلسة Firebase غير صحيحة أو انتهت صلاحيتها.");
  }
  if (!uid) throw new HttpError(401, "معرّف مستخدم Firebase غير موجود.");

  const userProfile = await getFirestoreDocument("users", uid, firebaseToken);
  if (!userProfile) {
    throw new HttpError(403, "لا يوجد ملف HY Academy مرتبط بحساب Firebase هذا.");
  }

  const profileIsAdmin =
    boolField(userProfile, "isAdmin") ||
    stringField(userProfile, "role").toLowerCase() === "admin";
  const requestedUserUid = String(body?.userUid ?? "").trim();

  if (profileIsAdmin) {
    const admin = await verifyFirebaseAdmin(firebaseToken);
    assertSectionPermission(admin, section);
  } else {
    const phone = stringField(userProfile, "phone");
    const phoneDigits = normalizePhone(phone);
    if (!phoneDigits) {
      throw new HttpError(403, "رقم حساب الطالب غير موجود في ملف HY Academy.");
    }

    const studentAccount = await getFirestoreDocument(
      "student_accounts",
      phoneDigits,
      firebaseToken,
    );
    if (!studentAccount) {
      throw new HttpError(403, "حساب الطالب غير موجود أو غير مرتبط بتسجيل الدخول.");
    }

    const linkedStudentUid = stringField(studentAccount, "uid");
    if (!linkedStudentUid || linkedStudentUid !== uid) {
      throw new HttpError(403, "حساب الطالب لا يطابق جلسة Firebase الحالية.");
    }
    if (requestedUserUid && requestedUserUid !== uid && requestedUserUid !== linkedStudentUid) {
      throw new HttpError(403, "معرّف الطالب المرسل لا يطابق الحساب المسجل.");
    }

    const unlockFields = firestoreMapFields(course.fields?.unlockedUsers);
    const unlock = unlockFields[linkedStudentUid] ?? unlockFields[uid];
    if (!isFirestoreUnlockActive(unlock)) {
      throw new HttpError(403, "لا يوجد اشتراك فعال لهذا الطالب في الكورس.");
    }
  }

  const format = String(body?.format ?? "hls").toLowerCase() === "mp4" ? "mp4" : "hls";
  // Use two hours by default so normal long lessons do not reach token expiry
  // during playback. Cap at six hours to keep shared links short-lived.
  const requestedValidity = Number.parseInt(String(body?.validitySeconds ?? "7200"), 10);
  const validitySeconds = Number.isFinite(requestedValidity)
    ? Math.max(60, Math.min(21600, requestedValidity))
    : 7200;
  const expiresAt = Math.floor(Date.now() / 1000) + validitySeconds;

  const mp4 = format === "mp4"
    ? await resolveMp4PlaybackPath(videoGuid, expiresAt)
    : null;
  const playbackPath = mp4?.path ?? "playlist.m3u8";
  const [url, hlsCheckUrl] = await Promise.all([
    signBunnyDirectoryUrl(videoGuid, playbackPath, expiresAt),
    signBunnyDirectoryUrl(videoGuid, "playlist.m3u8", expiresAt),
  ]);

  const cacheVersion =
    stringField(asset, "cacheVersion") ||
    stringField(asset, "uploadedAt") ||
    stringField(asset, "createdAt") ||
    videoGuid;

  return {
    success: true,
    videoGuid,
    url,
    hlsCheckUrl,
    cacheVersion,
    mp4Resolution: mp4?.resolution ?? null,
    expiresAt,
    expiresIn: validitySeconds,
  };
}

Deno.serve(async (request: Request): Promise<Response> => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { status: 200, headers: CORS_HEADERS });
  }

  if (request.method !== "POST") {
    return respond({ error: "Method not allowed" }, 405);
  }

  try {
    const firebaseToken = getFirebaseToken(request);

    let body: any;
    try {
      body = await request.json();
    } catch {
      throw new HttpError(400, "صيغة الطلب JSON غير صحيحة.");
    }

    const action = String(body?.action ?? "").trim();
    let result: Record<string, unknown>;

    switch (action) {
      case "createUpload":
        result = await createUpload(body, firebaseToken);
        break;
      case "deleteVideo":
        result = await deleteVideo(body, firebaseToken);
        break;
      case "checkVideo":
        result = await checkVideo(body, firebaseToken);
        break;
      case "signPlaybackUrl":
        result = await signPlaybackUrl(body, firebaseToken);
        break;
      default:
        throw new HttpError(400, "العملية المطلوبة غير معروفة.");
    }

    return respond(result, 200);
  } catch (error) {
    if (error instanceof HttpError) {
      return respond({ error: error.message }, error.status);
    }

    console.error("bunny-admin unexpected error:", error);
    return respond(
      { error: "حدث خطأ داخلي أثناء تنفيذ عملية Bunny." },
      500,
    );
  }
});
