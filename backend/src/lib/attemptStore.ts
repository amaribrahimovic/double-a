import type { DeliveryPlan } from '../schemas/analyze.js';

/**
 * Ties the analysis output (which holds the `intendedDelivery` target) to the later
 * scoring call, keyed by attemptId. See docs/02-architecture-and-flow.md §1.
 *
 * In-memory Map for the boilerplate. For production, swap for Redis or a DB with a TTL —
 * attempts are short-lived. The interface below is deliberately narrow so that swap is easy.
 */
const store = new Map<string, DeliveryPlan>();

export const attemptStore = {
  save(plan: DeliveryPlan): void {
    store.set(plan.attemptId, plan);
  },
  get(attemptId: string): DeliveryPlan | undefined {
    return store.get(attemptId);
  },
  delete(attemptId: string): void {
    store.delete(attemptId);
  },
};
