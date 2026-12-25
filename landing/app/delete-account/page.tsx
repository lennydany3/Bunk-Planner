import type { Metadata } from 'next';
import { LegalPage, Mail } from '@/components/legal_page';
import { owner } from '@/lib/site';

export const metadata: Metadata = {
  title: 'Delete your Bunk account',
  description: 'How to delete your Bunk account and backup, in the app or by email.',
  alternates: { canonical: '/delete-account' },
};

export default function DeleteAccount() {
  return (
    <LegalPage title="Delete your account." second="And everything in it." changed="25 December 2026">
      <p>This page is for the Bunk Android app by {owner}.</p>

      <h2>In the app</h2>
      <ol>
        <li>Open <b>Profile</b>, then <b>More</b>.</li>
        <li>Tap <b>Delete data</b> at the bottom.</li>
        <li>Choose <b>Phone and account</b>. Google may ask you to sign in again.</li>
      </ol>
      <p>This works right away. You need internet for it.</p>

      <h2>Without the app</h2>
      <p>Write to <Mail subject="Delete my Bunk account" /> from the Google address you signed in with, and ask us to delete your Bunk account. We delete it within 30 days and write back when it is done.</p>
      <p>You can also ask us to delete only the backup and keep the account.</p>

      <h2>What is deleted</h2>
      <ul>
        <li>Your account: name, email address, profile picture address and account ID.</li>
        <li>Your backup: name, class, subjects, timetable, attendance and settings.</li>
        <li>In the app, also everything on that phone. By email, the copy on your phone stays until you delete the app.</li>
      </ul>

      <h2>What stays for a while</h2>
      <ul>
        <li>Google may need up to 180 days to remove the last copies of account data from its systems.</li>
        <li>If you used a timetable photo, the timetable that was read is deleted after 30 days at most. It is not linked to you. The count of your photos is deleted after 2 days.</li>
      </ul>

      <p>Never signed in? Then there is no account. Deleting the app deletes everything.</p>
    </LegalPage>
  );
}
