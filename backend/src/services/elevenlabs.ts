import { ElevenLabsClient, type ElevenLabs } from '@elevenlabs/elevenlabs-js';
import { config } from '../config.js';

/**
 * Reusable ElevenLabs (text-to-speech) service.
 *
 * A thin wrapper around the official SDK, mirroring src/services/claude.ts. The delivery demo
 * (POST /api/v1/demo) uses it today; any future endpoint that needs speech can `import { elevenlabs }`
 * and reuse the same client. Config comes from src/config.ts (ELEVENLABS_* — see .env.example).
 * Without a key, isConfigured() is false and callers should surface a 503 (there is no audio stub).
 */

type OutputFormat = ElevenLabs.TextToSpeechConvertRequestOutputFormat;

// Single lazily-created client, reused across requests.
let client: ElevenLabsClient | undefined;

function getClient(): ElevenLabsClient {
  if (!config.elevenlabs.apiKey) {
    throw new Error('ELEVENLABS_API_KEY is not set — add it to backend/.env (see .env.example).');
  }
  client ??= new ElevenLabsClient({ apiKey: config.elevenlabs.apiKey });
  return client;
}

/** Per-request voice tuning (camelCase, as the SDK expects). */
export interface VoiceSettings {
  stability?: number;
  similarityBoost?: number;
  style?: number;
  useSpeakerBoost?: boolean;
  speed?: number;
}

export interface SynthesizeOptions {
  /** The text to speak (may include v2 markup: `<break time="0.5s"/>`, CAPS, ellipses). */
  text: string;
  /** Voice id; defaults to ELEVENLABS_VOICE_ID. */
  voiceId?: string;
  /** Model id; defaults to ELEVENLABS_MODEL_ID (eleven_multilingual_v2). */
  modelId?: string;
  voiceSettings?: VoiceSettings;
  /** Audio format; defaults to mp3_44100_128. */
  outputFormat?: OutputFormat;
}

export const elevenlabs = {
  /** True when an API key is configured. */
  isConfigured(): boolean {
    return config.elevenlabs.apiKey.length > 0;
  },

  get voiceId(): string {
    return config.elevenlabs.voiceId;
  },

  get modelId(): string {
    return config.elevenlabs.modelId;
  },

  /** Synthesize speech and return the full audio as a Buffer (the SDK returns a stream). */
  async synthesize({ text, voiceId, modelId, voiceSettings, outputFormat }: SynthesizeOptions): Promise<Buffer> {
    const stream = await getClient().textToSpeech.convert(voiceId ?? config.elevenlabs.voiceId, {
      text,
      modelId: modelId ?? config.elevenlabs.modelId,
      outputFormat: outputFormat ?? 'mp3_44100_128',
      voiceSettings,
    });
    return collectStream(stream);
  },
};

/** Drain a web ReadableStream of audio chunks into one Buffer. */
async function collectStream(stream: ReadableStream<Uint8Array>): Promise<Buffer> {
  const reader = stream.getReader();
  const chunks: Uint8Array[] = [];
  for (;;) {
    const { done, value } = await reader.read();
    if (done) break;
    if (value) chunks.push(value);
  }
  return Buffer.concat(chunks);
}
