/**
 * Postgres (Neon) connection string.
 *
 * Intentionally hardcoded here — NOT in .env — and exported so it's easy to find and share:
 * the mobile-side dev can grab it straight from this file.
 *
 * ⚠️ Security note: this is a live database credential. Because it lives in source, it is
 * committed to git history and cannot be fully "un-shared" later. If this repo is ever made
 * public or shared beyond the team, rotate the password in the Neon dashboard. And prefer not
 * to connect to Postgres directly from the mobile app — that ships the credential inside the
 * app binary; route mobile through the backend API instead.
 */
export const DATABASE_URL =
  'postgresql://neondb_owner:npg_MEiRdr8LA4QS@ep-divine-shape-as1dhpk8-pooler.c-4.eu-central-1.aws.neon.tech/neondb?sslmode=require&channel_binding=require';
