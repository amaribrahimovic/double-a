import 'dotenv/config';

const nodeEnv = process.env.NODE_ENV ?? 'development';

/**
 * Centralized, validated-at-read config. Everything has a default so the server
 * boots without a .env file. See .env.example for the full list.
 */
export const config = {
  nodeEnv,
  isDev: nodeEnv === 'development',
  host: process.env.HOST ?? '0.0.0.0',
  port: Number(process.env.PORT ?? 3000),
  logLevel: process.env.LOG_LEVEL ?? 'info',

  /**
   * Backend AI placeholders. The transcript analysis and emotion pass are stubbed
   * in this scaffold — nothing here is used to make a real API call yet.
   * See docs/04-voice-analysis.md for why Claude needs extracted acoustic features
   * (it accepts text/images/PDF, not raw audio).
   */
  ai: {
    apiKey: process.env.AI_API_KEY ?? '',
    model: process.env.AI_MODEL ?? 'claude-opus-4-8',
  },

  /**
   * ElevenLabs text-to-speech — powers the delivery demo (POST /api/v1/demo) via the reusable
   * service in src/services/elevenlabs.ts. Without ELEVENLABS_API_KEY the endpoint returns 503
   * (there's no meaningful audio stub). voiceId defaults to a "premade" voice (Liam — energetic
   * social-media creator); premade voices work on every tier, whereas shared Voice-Library voices
   * require a paid plan to use via the API.
   */
  elevenlabs: {
    apiKey: process.env.ELEVENLABS_API_KEY ?? '',
    voiceId: process.env.ELEVENLABS_VOICE_ID ?? 'TX3LPaxmHKxFdv7VOQHJ',
    modelId: process.env.ELEVENLABS_MODEL_ID ?? 'eleven_multilingual_v2',
  },
} as const;
