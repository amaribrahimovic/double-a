import Anthropic from '@anthropic-ai/sdk';
import { config } from '../config.js';

/**
 * Reusable Claude (Anthropic) service.
 *
 * A thin, provider-agnostic-from-the-caller's-view wrapper around the Anthropic SDK.
 * The delivery-plan endpoint uses it today; any future endpoint (e.g. the emotion /
 * coaching pass in docs/04-voice-analysis.md) can `import { claude }` and reuse the
 * same client and structured-generation helper instead of standing up its own.
 *
 * Config comes from src/config.ts (AI_API_KEY / AI_MODEL — see .env.example). The key
 * is read from the environment and never hard-coded; without it, isConfigured() is false
 * and callers should fall back to their non-AI path.
 */

// Single lazily-created client, reused across requests (the SDK is safe to share).
let client: Anthropic | undefined;

function getClient(): Anthropic {
  if (!config.ai.apiKey) {
    throw new Error(
      'AI_API_KEY is not set — add it to backend/.env (see .env.example) before calling the Claude API.',
    );
  }
  client ??= new Anthropic({ apiKey: config.ai.apiKey });
  return client;
}

export interface GenerateJSONOptions {
  /** System prompt: who Claude is and the rules it must follow. */
  system: string;
  /** The user turn — the concrete content/instruction for this call. */
  prompt: string;
  /**
   * JSON Schema the response is constrained to (structured outputs). Objects must set
   * `additionalProperties: false` and list `required`; numeric/length bounds are not
   * enforced by the API. See the schema notes in docs/03-ai-response-schema.md.
   */
  schema: Record<string, unknown>;
  /** Hard cap on output tokens (thinking + response). Defaults to 8192. */
  maxTokens?: number;
  /** Optional abort signal (e.g. to hang a request timeout off). */
  signal?: AbortSignal;
}

export const claude = {
  /** True when an API key is configured, so callers can decide to fall back gracefully. */
  isConfigured(): boolean {
    return config.ai.apiKey.length > 0;
  },

  /** The model these calls target (from AI_MODEL; defaults to claude-opus-4-8). */
  get model(): string {
    return config.ai.model;
  },

  /**
   * One-shot structured generation. Sends `system` + `prompt`, constrains the response to
   * `schema` (structured outputs), and returns the parsed JSON typed as T. Adaptive thinking
   * is on so Claude can reason about nuanced prompts. Reusable across endpoints — the caller
   * owns the prompt and schema.
   */
  async generateJSON<T>({ system, prompt, schema, maxTokens = 8192, signal }: GenerateJSONOptions): Promise<T> {
    const message = await getClient().messages.create(
      {
        model: config.ai.model,
        max_tokens: maxTokens,
        thinking: { type: 'adaptive' },
        system,
        output_config: { format: { type: 'json_schema', schema } },
        messages: [{ role: 'user', content: prompt }],
      },
      signal ? { signal } : undefined,
    );

    if (message.stop_reason === 'refusal') {
      throw new Error('Claude declined to answer (stop_reason: refusal).');
    }
    if (message.stop_reason === 'max_tokens') {
      throw new Error(`Claude response was truncated at max_tokens (${maxTokens}); raise maxTokens and retry.`);
    }

    // With structured outputs the first text block is guaranteed-valid JSON for `schema`.
    const textBlock = message.content.find((block) => block.type === 'text');
    if (!textBlock || textBlock.type !== 'text') {
      throw new Error('Claude returned no text content to parse.');
    }

    return JSON.parse(textBlock.text) as T;
  },
};
