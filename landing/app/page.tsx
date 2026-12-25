import Image from 'next/image';
import { Calculator } from '@/components/calculator';
import { DaysOff } from '@/components/days_off';
import { DotStage } from '@/components/dot_stage';
import { Hero } from '@/components/hero';
import { MotionToggle } from '@/components/motion_toggle';
import { faq } from '@/lib/faq';
import { description, downloadUrl, siteUrl, sourceUrl } from '@/lib/site';

const screens = [
  { src: '/screens/week.webp', name: 'See the whole week', text: 'Every class in yellow or blue, and how many you could skip.', alt: 'Bunk week view: a timetable grid with classes marked can skip or go' },
  { src: '/screens/subjects.webp', name: 'Know every subject', text: 'Skips left in each one. Labs count for as many hours as they run.', alt: 'Bunk subjects list with skips left in each subject' },
  { src: '/screens/share.webp', name: 'Set up the whole class', text: 'One person adds the timetable. It opens for everyone who scans the code.', alt: 'Bunk share screen with a QR code that holds the timetable' },
  { src: '/screens/profile.webp', name: 'Watch the semester', text: 'One square for every hour. It asks after class and warns you early.', alt: 'Bunk profile: 179 hours in, 44 missed, with one square for each class hour' },
];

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
        <nav aria-label="Page">
          <a href="#calculator">Calculator</a>
          <a href="#days-off">Days off</a>
          <a href="#questions">Questions</a>
          <a href="#get" className="button main">Get Bunk</a>
        </nav>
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

        <section className="screens">
          <h2>Add your classes once. <span>Bunk does the counting.</span></h2>
          <ul tabIndex={0} aria-label="App screens">
            {screens.map((s) => (
              <li key={s.src}>
                <Image src={s.src} width={780} height={1688} alt={s.alt} loading="lazy" />
                <h3>{s.name}</h3>
                <p>{s.text}</p>
              </li>
            ))}
          </ul>
        </section>

        <section className="yours">
          <DotStage view={{ grid: [179, 223, 320], on: true }} className="semester" label="A sample semester: one square for each class hour, 179 attended and 44 missed" />
          <div className="yours-copy">
            <h2>Your attendance <span>stays on your phone.</span></h2>
            <ul>
              {promises.map(([a, b]) => (
                <li key={a}><h3>{a}</h3><p>{b}</p></li>
              ))}
            </ul>
          </div>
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
          <DotStage view={{ text: 'Bunk', on: true }} className="wordmark" />
          <div>
            {downloadUrl ? (
              <>
                <h2>Next class in ten minutes? <span>That&apos;s enough time.</span></h2>
                <a className="button main" href={downloadUrl}>Get Bunk for Android</a>
              </>
            ) : (
              <>
                <h2>Coming to Android. <span>Almost ready.</span></h2>
                <p>Bunk isn&apos;t in the store yet. Until then, the calculator is all yours and the code is open to read.</p>
                <p className="actions">
                  <a className="button main" href="#calculator">Use the calculator</a>
                  <a className="button second" href={sourceUrl}>See it on GitHub</a>
                </p>
              </>
            )}
          </div>
        </section>
      </main>

      <footer>
        <p>Yellow, skip. Blue, go.</p>
        <MotionToggle />
        <a href={sourceUrl}>GitHub</a>
      </footer>
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(jsonLd).replace(/</g, '\\u003c') }} />
    </>
  );
}
