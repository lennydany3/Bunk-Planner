export const faq: { q: string; a: string }[] = [
  {
    q: 'How many classes can I skip with 75% attendance?',
    a: 'At exactly 75%, none. Above it, multiply the hours you attended by 100, subtract 75 times the hours held, and divide by 75. Drop the decimals and that is how many you can miss. With 39 of 49 attended, you can skip 3.',
  },
  {
    q: 'I am already below 75%. How many classes do I need?',
    a: 'Take 75 times the hours held, subtract 100 times the hours attended, and divide by 25. Round up. With 35 of 48 attended, you need the next 4 classes. Bunk shows this number in blue for every subject.',
  },
  {
    q: 'My college wants 80% or 85%, not 75%.',
    a: 'Set your own minimum, from 50% to 95% in steps of 5. Every answer in the app uses that number.',
  },
  {
    q: 'What about cancelled classes, holidays and on duty?',
    a: "Cancelled classes and holidays don't count at all. On duty counts as present.",
  },
  {
    q: 'Does it work without internet or an account?',
    a: 'Yes. Everything is saved on your phone first. An account is only for backup, if you want one.',
  },
  {
    q: 'Who can see my attendance?',
    a: 'Without an account, it never leaves your phone. If you sign in with Google for backup, the person who runs Bunk can see that copy. A timetable you share never has your attendance in it.',
  },
  {
    q: 'Does Bunk connect to my college portal?',
    a: 'No, and it will never ask for your portal password. You enter your hours so far once, and Bunk counts from there. Your college has the official number, so check it now and then.',
  },
];
