import type { MetadataRoute } from 'next';
import { description } from '@/lib/site';

export const dynamic = 'force-static';

export default function manifest(): MetadataRoute.Manifest {
  return {
    name: 'Bunk', short_name: 'Bunk', description, start_url: '/', display: 'browser',
    background_color: '#000000', theme_color: '#000000',
    icons: [192, 512].map((n) => ({ src: `/icon-${n}.png`, sizes: `${n}x${n}`, type: 'image/png' })),
  };
}
