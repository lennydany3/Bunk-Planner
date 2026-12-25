import type { MetadataRoute } from 'next';
import { legalPages, siteUrl } from '@/lib/site';

export const dynamic = 'force-static';

export default function sitemap(): MetadataRoute.Sitemap {
  return [{ url: `${siteUrl}/` }, ...legalPages.map(({ path }) => ({ url: siteUrl + path }))];
}
