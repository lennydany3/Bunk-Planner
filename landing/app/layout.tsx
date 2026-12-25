import type { Metadata, Viewport } from 'next';
import { DM_Mono, Hanken_Grotesk } from 'next/font/google';
import { description, siteUrl, title } from '@/lib/site';
import './globals.css';

const sans = Hanken_Grotesk({ subsets: ['latin'], variable: '--sans' });
const mono = DM_Mono({ subsets: ['latin'], weight: '500', variable: '--mono' });

export const metadata: Metadata = {
  metadataBase: new URL(siteUrl),
  title,
  description,
  applicationName: 'Bunk',
  alternates: { canonical: '/' },
  openGraph: { type: 'website', url: '/', siteName: 'Bunk', title: 'Can you skip it? Know in a second.', description, locale: 'en_IN' },
  twitter: { card: 'summary_large_image' },
};
export const viewport: Viewport = { themeColor: '#000000', colorScheme: 'dark' };

export default function Layout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en" className={`${sans.variable} ${mono.variable}`}>
      <body>{children}</body>
    </html>
  );
}
