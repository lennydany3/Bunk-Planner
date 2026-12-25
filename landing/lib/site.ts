/** Set NEXT_PUBLIC_SITE_URL when the page moves to its own domain. */
export const siteUrl = (
  process.env.NEXT_PUBLIC_SITE_URL ?? 'https://bunk-app.ascendry-apps.workers.dev'
).replace(/\/$/, '');

/** The store page. While it is empty, the page says the app is not out yet. */
export const downloadUrl = process.env.NEXT_PUBLIC_DOWNLOAD_URL ?? '';

export const sourceUrl = 'https://github.com/lennydany3/Bunk-Planner';

export const title = 'Bunk: can I skip this class? Attendance app for college';
export const description =
  'Bunk tells you if you can skip a class, how many skips you have left in each subject, and how many classes bring you back to 75%. For Android, works offline.';
