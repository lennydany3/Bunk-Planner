import { Calculator } from '@/components/calculator';
import { DaysOff } from '@/components/days_off';
import { DotStage } from '@/components/dot_stage';
import { Hero } from '@/components/hero';
import { MotionToggle } from '@/components/motion_toggle';
import { LegalLinks } from '@/components/legal_links';
import { PageNav } from '@/components/page_nav';
import { Screens } from '@/components/screens';
import { faq } from '@/lib/faq';
import { description, downloadUrl, siteUrl, sourceUrl } from '@/lib/site';

const promises = [
  ['Works with no internet', 'In the basement lab too.'],
  ['No account needed', 'Sign in only if you want a backup copy online.'],
  ['No portal password', "Bunk never asks for it."],
  ['Shared timetables stay clean', 'Your attendance is never in the link.'],
];

const jsonLd = {
  '@context': 'https://schema.org',
  '@graph': [
    { '@type': 'WebSite', name: 'Bunk', url: `${siteUrl}/` },
    {
      '@type': 'MobileApplication',
      name: 'Bunk',
      url: `${siteUrl}/`,
      description,
      operatingSystem: 'Android',
      applicationCategory: 'EducationalApplication',
      image: `${siteUrl}/icon-512.png`,
      ...(downloadUrl && { downloadUrl }),
    },
    {
      '@type': 'FAQPage',
      mainEntity: faq.map(({ q, a }) => ({
        '@type': 'Question', name: q, acceptedAnswer: { '@type': 'Answer', text: a },
      })),
    },
  ],
};

export default function Page() {
  return (
    <>
      <a className="skip-link" href="#main">Skip to content</a>
      <header>
        <a href="#main" className="brand">
          <img src="/icon-192.png" width={44} height={44} alt="" />
          Bunk
        </a>
        <PageNav />
      </header>

      <main id="main">
        <Hero />

        <section className="fields" aria-label="What the colours mean">
          <div className="yellow">
            <h2>Skip.</h2>
            <p>Yellow means you can. You also see how many skips you have left in each subject.</p>
          </div>
          <div className="blue">
            <h2>Go.</h2>
            <p>Blue means go to class. You also see how many classes bring you back to safe.</p>
          </div>
        </section>

        <Calculator />
        <DaysOff />

        <Screens />

        <section className="yours">
          <h2>Your attendance <span>stays on your phone.</span></h2>
          <DotStage view={{ grid: [179, 223, 320], on: true }} className="semester" label="A sample semester: one square for each class hour, 179 attended and 44 missed" />
          <ul>
            {promises.map(([a, b]) => (
              <li key={a}><h3>{a}</h3><p>{b}</p></li>
            ))}
          </ul>
        </section>

        <section className="questions" id="questions">
          <h2>Fair questions. <span>Plain answers.</span></h2>
          <div>
            {faq.map(({ q, a }) => (
              <details key={q} name="faq">
                <summary>{q}</summary>
                <p>{a}</p>
              </details>
            ))}
          </div>
        </section>

        <section className="get" id="get">
          <div className="get-copy">
            {downloadUrl ? (
              <>
                <h2>Next class in ten minutes? <span>That&apos;s enough time.</span></h2>
                <div>
                  <a className="button main" href={downloadUrl}>Get Bunk for Android</a>
                </div>
              </>
            ) : (
              <>
                <h2>Coming to Android. <span>Almost ready.</span></h2>
                <div>
                  <p>Bunk isn&apos;t in the store yet. Until then, the calculator is all yours and the code is open to read.</p>
                  <p className="actions">
                    <a className="button main" href="#calculator">Use the calculator</a>
                    <a className="button second" href={sourceUrl}>See it on GitHub</a>
                  </p>
                </div>
              </>
            )}
          </div>
          <DotStage view={{ text: 'Bunk', on: true }} className="wordmark" />
        </section>
      </main>

      <footer>
        <p>Yellow, skip. Blue, go.</p>
        <MotionToggle />
        <LegalLinks />
        <a href={sourceUrl}>GitHub</a>
      </footer>
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(jsonLd).replace(/</g, '\\u003c') }} />
    </>
  );
}
