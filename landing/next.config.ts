import type { NextConfig } from 'next';

// Plain files in out/, so it can sit on Cloudflare next to the other sites.
const config: NextConfig = {
  output: 'export',
  images: { unoptimized: true },
  poweredByHeader: false,
  turbopack: { root: import.meta.dirname },
};

export default config;
