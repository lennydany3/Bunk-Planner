import { LegalLinks } from '@/components/legal_links';
import { contactEmail } from '@/lib/site';

/** Around the text of the privacy, terms and deletion pages. */
export function LegalPage({ title, second, changed, children }: {
  title: string;
  second: string;
  changed: string;
  children: React.ReactNode;
}) {
  return (
    <>
      <a className="skip-link" href="#main">Skip to content</a>
      <header>
        <a href="/" className="brand">
          <img src="/icon-192.png" width={44} height={44} alt="" />
          Bunk
        </a>
      </header>
      <main id="main" className="legal">
        <h1>{title} <span>{second}</span></h1>
        <p className="mono">Last changed: {changed}</p>
        {children}
      </main>
      <footer>
        <p>Yellow, skip. Blue, go.</p>
        <LegalLinks />
      </footer>
    </>
  );
}

export function Mail({ subject }: { subject?: string }) {
  const query = subject ? `?subject=${encodeURIComponent(subject)}` : '';
  return <a href={`mailto:${contactEmail}${query}`}>{contactEmail}</a>;
}
