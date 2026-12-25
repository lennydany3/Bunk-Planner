import type { Metadata } from 'next';
import { LegalPage, Mail } from '@/components/legal_page';
import { owner } from '@/lib/site';

export const metadata: Metadata = {
  title: 'Privacy policy for Bunk',
  description: 'What the Bunk attendance app keeps, where it goes, who can see it and how to delete it.',
  alternates: { canonical: '/privacy' },
};

export default function Privacy() {
  return (
    <LegalPage title="Privacy policy." second="What leaves your phone, and what doesn't." changed="25 December 2026">
      <p>This policy is for the Bunk Android app and its websites. {owner} runs Bunk and is responsible for your data. Questions go to <Mail />.</p>

      <h2>The short version</h2>
      <ul>
        <li>Without an account, your timetable and attendance stay on your phone.</li>
        <li>With an account, a backup copy is saved online. The person who runs Bunk can see it.</li>
        <li>Bunk has no ads and no tracking. Your data is never sold.</li>
        <li>Bunk never asks for your college portal password.</li>
      </ul>

      <h2>Without an account</h2>
      <p>Your name, class, subjects, timetable, attendance and settings are saved on your phone only. Reminders are made on your phone too. Deleting the app deletes all of it.</p>

      <h2>If you sign in with Google</h2>
      <p>Signing in is optional. It is used for the backup and for reading timetable photos. This is then saved online:</p>
      <ul>
        <li><b>Your account:</b> the name, email address and profile picture address of your Google account, an account ID, and when you signed up and last signed in. We never get your Google password.</li>
        <li><b>Your backup:</b> the name and class you typed in, your subjects, timetable, attendance, days off, semester end and settings, with the time of the backup and a random ID for the phone that made it.</li>
        <li><b>Technical data:</b> Google also handles your IP address and basic details about your phone, to run sign-in and keep it safe.</li>
      </ul>

      <h2>If you use a timetable photo</h2>
      <ul>
        <li>The photo is made smaller and sent through our server at Cloudflare to Groq, a company whose AI model reads it. Only send a photo that shows your timetable, and leave out other people&apos;s details.</li>
        <li>We don&apos;t save the photo. Groq says that it does not keep such requests by default, but may keep them for up to 30 days to look into errors or abuse.</li>
        <li>The timetable that was read is kept for up to 30 days, so the same photo doesn&apos;t have to be read twice. It is saved without your name or account.</li>
        <li>How many photos you sent that day is counted with your account ID. The count is deleted after 2 days.</li>
      </ul>

      <h2>If you share your timetable</h2>
      <p>The link or QR code holds your class name, subjects and class times, but never your attendance. The timetable is inside the link itself and we don&apos;t save it. Anyone who has the link can read it, and we can&apos;t take it back.</p>

      <h2>Our websites</h2>
      <p>They have no cookies for ads and no analytics. What you type into the calculator stays in your browser. Cloudflare hosts the sites and handles your IP address to deliver them and block attacks.</p>

      <h2>Who gets data</h2>
      <p>Only the companies that make Bunk work, and only for that. They may handle data outside your country.</p>
      <ul>
        <li><a href="https://firebase.google.com/support/privacy">Google Firebase</a>: sign-in and backup</li>
        <li><a href="https://www.cloudflare.com/privacypolicy/">Cloudflare</a>: photo reading and websites</li>
        <li><a href="https://groq.com/privacy-policy">Groq</a>: photo reading</li>
      </ul>
      <p>{owner} can see accounts and backups, to run Bunk, fix problems and help you. We may also have to share data if the law requires it.</p>

      <h2>How it is protected</h2>
      <p>Data is encrypted on its way over the internet. Other users can&apos;t open your backup. No system is perfectly safe, so don&apos;t put anything secret in Bunk.</p>

      <h2>How long it is kept, and how to delete it</h2>
      <p>Your account and backup are kept until you delete them. You can do that in the app or by email: <a href="/delete-account">how to delete your account</a>. Google may need up to 180 days to remove the last copies of account data from its systems.</p>
      <p>You can also write to <Mail /> to ask for a copy of your data, to correct it, or to stop using the backup.</p>

      <h2>Children</h2>
      <p>Bunk is made for college students. It is not meant for children under 13, and we don&apos;t knowingly collect their data. If a child has signed in, write to us and we will delete the account.</p>

      <h2>Changes</h2>
      <p>If this policy changes, the new version will be on this page with a new date.</p>
    </LegalPage>
  );
}
