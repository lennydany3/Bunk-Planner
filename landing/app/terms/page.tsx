import type { Metadata } from 'next';
import { LegalPage, Mail } from '@/components/legal_page';
import { owner } from '@/lib/site';

export const metadata: Metadata = {
  title: 'Terms for Bunk',
  description: 'The rules for using the Bunk attendance app, in plain words.',
  alternates: { canonical: '/terms' },
};

export default function Terms() {
  return (
    <LegalPage title="Terms." second="Short, and in plain words." changed="25 December 2026">
      <p>These terms are between you and {owner}, who runs Bunk. By using Bunk you agree to them. If you don&apos;t agree, please don&apos;t use it.</p>

      <h2>Your college has the official number</h2>
      <p>Bunk counts from what you enter. A missed entry, a wrong start number or a college rule that Bunk doesn&apos;t know can make its answer wrong. Check your official attendance before you rely on it. Whether you skip a class is your own decision.</p>

      <h2>What you can do</h2>
      <p>Bunk is free to use for your own attendance. You need no account, except for the backup and for reading photos.</p>

      <h2>What you can&apos;t do</h2>
      <ul>
        <li>Break, overload or get around the limits of Bunk or its servers.</li>
        <li>Try to open other people&apos;s accounts or backups.</li>
        <li>Send photos that are illegal, or that you have no right to use.</li>
      </ul>

      <h2>Your data</h2>
      <p>What you enter stays yours. You allow us to store and handle it only so that Bunk works. The <a href="/privacy">privacy policy</a> says how.</p>

      <h2>Photo reading</h2>
      <p>An AI model reads your photo and can get things wrong. Check the timetable before you save it. Everyone shares a small number of photos a day, so it may not always be available.</p>

      <h2>No guarantee</h2>
      <p>Bunk is offered as it is. It may have mistakes, change or stop, and a backup may fail. As far as the law allows, we are not responsible for losses from using Bunk, such as low attendance, a missed exam or lost data. Rights that the law gives you and that can&apos;t be taken away stay yours.</p>

      <h2>Ending it</h2>
      <p>You can stop at any time and <a href="/delete-account">delete your account</a>. We may block an account that breaks these terms.</p>

      <h2>Changes and questions</h2>
      <p>If these terms change, the new version will be on this page with a new date. Questions go to <Mail />.</p>
    </LegalPage>
  );
}
