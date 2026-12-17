const corsHeaders: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const ALLOWED_CATEGORIES = [
  "road_damage",
  "sidewalk_hazard",
  "safety_facility",
] as const;

const ALLOWED_SEVERITIES = ["Ringan", "Sedang", "Bahaya"] as const;

const ALLOWED_MIME_TYPES = new Set([
  "image/jpeg",
  "image/jpg",
  "image/png",
  "image/webp",
]);

const GEMINI_MODELS = ["gemini-3.5-flash-lite", "gemini-3.5-flash"] as const;

interface AnalyzeRoadRequest {
  imageBase64?: string;
  image_base64?: string;
  mimeType?: string;
  mime_type?: string;
}

interface AnalyzeRoadResponse {
  category: (typeof ALLOWED_CATEGORIES)[number];
  severity: (typeof ALLOWED_SEVERITIES)[number];
  confidence: number;
  suggested_title: string;
  description: string;
}

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders,
      "Content-Type": "application/json",
    },
  });
}

function stripBase64Prefix(raw: string): {
  base64: string;
  detectedMimeType?: string;
} {
  const trimmed = raw.trim();
  const dataUrlMatch = /^data:([^;]+);base64,(.+)$/s.exec(trimmed);
  if (dataUrlMatch) {
    return {
      detectedMimeType: dataUrlMatch[1].toLowerCase(),
      base64: dataUrlMatch[2].replace(/\s+/g, ""),
    };
  }
  return { base64: trimmed.replace(/\s+/g, "") };
}

function extractJsonText(rawText: string): string {
  const trimmed = rawText.trim();
  const fencedMatch = /^```(?:json)?\s*([\s\S]*?)\s*```$/i.exec(trimmed);
  if (fencedMatch) {
    return fencedMatch[1].trim();
  }
  return trimmed;
}

function summarizeGeminiError(rawBody: string): string {
  const trimmed = rawBody.trim();
  if (!trimmed) {
    return "Tidak ada detail error dari Gemini API.";
  }

  let message = trimmed;
  try {
    const parsed = JSON.parse(trimmed) as {
      error?: { message?: unknown; status?: unknown };
      message?: unknown;
    };
    const apiMessage = parsed?.error?.message ?? parsed?.message;
    if (typeof apiMessage === "string" && apiMessage.trim().length > 0) {
      const apiStatus =
        typeof parsed?.error?.status === "string" &&
        parsed.error.status.trim().length > 0
          ? `[${parsed.error.status.trim()}] `
          : "";
      message = `${apiStatus}${apiMessage.trim()}`;
    }
  } catch {
    // Gunakan teks mentah bila bukan JSON.
  }

  const singleLine = message.replace(/\s+/g, " ").trim();
  return singleLine.length > 240
    ? `${singleLine.slice(0, 237)}...`
    : singleLine;
}

function normalizeResult(raw: Record<string, unknown>): AnalyzeRoadResponse {
  const rawCategory = String(raw.category ?? "").trim();
  const category = (ALLOWED_CATEGORIES as readonly string[]).includes(
    rawCategory,
  )
    ? (rawCategory as AnalyzeRoadResponse["category"])
    : "road_damage";

  const rawSeverity = String(raw.severity ?? "").trim();
  const severity = (ALLOWED_SEVERITIES as readonly string[]).includes(
    rawSeverity,
  )
    ? (rawSeverity as AnalyzeRoadResponse["severity"])
    : "Sedang";

  const parsedConfidence = Number(raw.confidence);
  const confidence = Number.isFinite(parsedConfidence)
    ? Math.min(1, Math.max(0, Number(parsedConfidence.toFixed(2))))
    : 0.5;

  const suggestedTitle =
    String(raw.suggested_title ?? "").trim() ||
    "Laporan Kerusakan Infrastruktur Jalan";

  const description =
    String(raw.description ?? "").trim() ||
    "Terdeteksi potensi gangguan infrastruktur jalan yang memerlukan pemeriksaan petugas.";

  return {
    category,
    severity,
    confidence,
    suggested_title: suggestedTitle,
    description,
  };
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { status: 200, headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return jsonResponse(
      { error: "Metode tidak diizinkan. Gunakan POST." },
      405,
    );
  }

  const geminiApiKey = Deno.env.get("GEMINI_API_KEY")?.trim();
  if (!geminiApiKey) {
    return jsonResponse(
      { error: "GEMINI_API_KEY belum dikonfigurasi pada Supabase Secrets." },
      500,
    );
  }

  let payload: AnalyzeRoadRequest;
  try {
    payload = (await req.json()) as AnalyzeRoadRequest;
  } catch {
    return jsonResponse(
      { error: "Body request harus berupa JSON yang valid." },
      400,
    );
  }

  const rawImage = payload.imageBase64 ?? payload.image_base64 ?? "";
  if (typeof rawImage !== "string" || rawImage.trim().length === 0) {
    return jsonResponse(
      { error: "Field imageBase64 wajib diisi dan tidak boleh kosong." },
      400,
    );
  }

  const { base64: cleanBase64, detectedMimeType } = stripBase64Prefix(rawImage);
  if (cleanBase64.length === 0) {
    return jsonResponse({ error: "Data gambar base64 tidak valid." }, 400);
  }

  const requestedMimeType = (
    payload.mimeType ??
    payload.mime_type ??
    detectedMimeType ??
    "image/jpeg"
  )
    .trim()
    .toLowerCase();
  const mimeType = ALLOWED_MIME_TYPES.has(requestedMimeType)
    ? requestedMimeType === "image/jpg"
      ? "image/jpeg"
      : requestedMimeType
    : "image/jpeg";

  const prompt = `Anda adalah asisten audit keselamatan infrastruktur jalan untuk aplikasi CekJalan di Bali.
Analisis foto yang dikirim dan kembalikan HANYA JSON murni (tanpa markdown, tanpa teks tambahan) dengan struktur persis berikut:
{
  "category": "road_damage" | "sidewalk_hazard" | "safety_facility",
  "severity": "Ringan" | "Sedang" | "Bahaya",
  "confidence": 0.0 sampai 1.0,
  "suggested_title": "judul singkat kerusakan dalam Bahasa Indonesia (maksimal 80 karakter)",
  "description": "deskripsi objektif kondisi kerusakan dalam Bahasa Indonesia (1-3 kalimat)"
}

Panduan kategori wajib:
- "road_damage": lubang aspal, jalan retak/pecah, genangan akibat kerusakan badan jalan, bahu jalan amblas.
- "sidewalk_hazard": trotoar pecah/berlubang, guiding block tertutup parkir/lapak, hambatan pejalan kaki, kabel menjuntai rendah.
- "safety_facility": lampu PJU mati/roboh, cermin tikungan pecah/hilang, rambu lalu lintas/APILL rusak atau mati, pembatas jalan rusak.

Panduan severity wajib:
- "Ringan": kerusakan minor, belum membahayakan pengguna jalan secara langsung.
- "Sedang": kerusakan cukup mengganggu kenyamanan/kelancaran dan berisiko bila dibiarkan.
- "Bahaya": kerusakan parah yang berisiko tinggi menyebabkan kecelakaan atau cedera.`;

  const requestPayload = JSON.stringify({
    contents: [
      {
        parts: [
          { text: prompt },
          {
            inline_data: {
              mime_type: mimeType,
              data: cleanBase64,
            },
          },
        ],
      },
    ],
    generationConfig: {
      temperature: 0.2,
      responseMimeType: "application/json",
      responseSchema: {
        type: "OBJECT",
        properties: {
          category: {
            type: "STRING",
            enum: [...ALLOWED_CATEGORIES],
          },
          severity: {
            type: "STRING",
            enum: [...ALLOWED_SEVERITIES],
          },
          confidence: {
            type: "NUMBER",
          },
          suggested_title: {
            type: "STRING",
          },
          description: {
            type: "STRING",
          },
        },
        required: [
          "category",
          "severity",
          "confidence",
          "suggested_title",
          "description",
        ],
      },
    },
  });

  const controller = new AbortController();
  const timeoutId = setTimeout(() => controller.abort(), 25_000);

  try {
    let geminiJson: {
      candidates?: Array<{
        content?: {
          parts?: Array<{ text?: string }>;
        };
      }>;
    } | null = null;
    let lastErrorStatus = 502;
    let lastErrorSummary = "Tidak ada respons yang berhasil dari Gemini API.";

    for (let index = 0; index < GEMINI_MODELS.length; index++) {
      const model = GEMINI_MODELS[index];
      const geminiEndpoint = `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`;

      const geminiResponse = await fetch(geminiEndpoint, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "x-goog-api-key": geminiApiKey,
        },
        body: requestPayload,
        signal: controller.signal,
      });

      if (geminiResponse.ok) {
        geminiJson = await geminiResponse.json();
        break;
      }

      const rawErrorText = await geminiResponse.text();
      const errorSummary = summarizeGeminiError(rawErrorText);
      console.error(
        `[analyze-road] Gemini API error (${model}, HTTP ${geminiResponse.status}): ${errorSummary}`,
        rawErrorText,
      );

      lastErrorStatus = geminiResponse.status;
      lastErrorSummary = errorSummary;

      const hasNextModel = index < GEMINI_MODELS.length - 1;
      const shouldFallback =
        geminiResponse.status === 404 ||
        geminiResponse.status === 429 ||
        geminiResponse.status === 503;

      if (shouldFallback && hasNextModel) {
        console.warn(
          `[analyze-road] Model ${model} mengembalikan HTTP ${geminiResponse.status}, mencoba fallback ke ${GEMINI_MODELS[index + 1]}.`,
        );
        continue;
      }

      const responseStatus = geminiResponse.status === 429 ? 429 : 502;
      return jsonResponse(
        {
          error: `Layanan Gemini Vision gagal merespons (HTTP ${geminiResponse.status}): ${errorSummary}`,
        },
        responseStatus,
      );
    }

    if (!geminiJson) {
      const responseStatus = lastErrorStatus === 429 ? 429 : 502;
      return jsonResponse(
        {
          error: `Layanan Gemini Vision gagal merespons (HTTP ${lastErrorStatus}): ${lastErrorSummary}`,
        },
        responseStatus,
      );
    }

    const rawText = geminiJson?.candidates?.[0]?.content?.parts?.[0]?.text;

    if (typeof rawText !== "string" || rawText.trim().length === 0) {
      return jsonResponse(
        { error: "Respons AI tidak berisi hasil analisis yang valid." },
        502,
      );
    }

    const parsedJson = JSON.parse(extractJsonText(rawText)) as Record<
      string,
      unknown
    >;
    const normalized = normalizeResult(parsedJson);
    return jsonResponse(normalized, 200);
  } catch (error) {
    if (error instanceof DOMException && error.name === "AbortError") {
      return jsonResponse(
        { error: "Permintaan ke Gemini Vision API melebihi batas waktu." },
        504,
      );
    }
    if (error instanceof SyntaxError) {
      return jsonResponse(
        { error: "Gagal mem-parsing output JSON dari Gemini Vision API." },
        502,
      );
    }
    return jsonResponse(
      { error: "Terjadi kesalahan internal saat memproses analisis gambar." },
      500,
    );
  } finally {
    clearTimeout(timeoutId);
  }
});
