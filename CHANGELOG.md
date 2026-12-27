# Change log

What changed in Bunk, newest first, in words a tester understands.
"Next build" becomes the version number when a build goes to testers.

## 1.3.0 (build 6)

### Added
- **QR code from a friend:** "Upload timetable photo" now also reads a Bunk QR code, from the camera or the gallery. The timetable opens for you to check before it is saved. The code is read on your phone, so it doesn't use up the daily photo reading. (Tester feedback)

### Changed
- **Shared timetable:** the web page and the image now show when each class time ends, below when it starts. Old links and QR codes show it too. (Tester feedback)

### Please test
- Open Share on one phone and take a photo of its QR code with "Upload timetable photo" on another. Try a screenshot of the code from the gallery too.
- Check the classes that were found, above all labs.
- Open a shared link and send the image, and check the end times.

## 1.2.0 (build 5)

### Added
- **Percentages on Today:** a small line under the answer shows your attendance now and what it becomes if you skip, for example "79.6% now, 78.0% if you skip." (Tester feedback)

### Changed
- **Timetable grid:** each class time now shows when it ends, below when it starts. A lab over two periods ends at the lower time. (Tester feedback)
- **Days off:** if your days off put more than one subject below your minimum, all of them are now listed, not only the lowest. (Tester feedback)
- Today and Week now say "attend" instead of "go" for a class you can't skip. (Tester feedback)

### Fixed
- **Hours attended and hours held:** typing now replaces the number that is there. Before, typing 86 could give 860. (Tester feedback)

### Please test
- Tap each class on Today and check its percentage. Skip one and see that it lands on the number it promised.
- Edit a subject, tap "Hours attended" and type a number. Do the same for "Hours held".
- Upload a timetable photo with a lab and check the end times.
- Pick several days off until it says no, and check the list of subjects.

## 1.1.0 (build 4)

### Added
- **Did you go?** When a class is over, Today now asks, with two buttons: "Went" and "Skipped". Pick one, then slide to save it. "Undo" takes the answer back. (Tester feedback)
- If you don't answer, the class still counts as went. The list says "went?" until you answer, then "went".
- **Notifications:** the intro now has a page that asks to allow them. If you allow them, "Ask after class" and "Warn when low" both turn on. "Not now" is fine too, and you can change it later in Profile.
- **Opening Bunk:** the logo now shows right away and comes to life, instead of a black screen.

### Fixed
- A class that was over still said "go" on Today, as if nothing had been counted. (Tester feedback)
- A class that ended before you added your timetable now says "not counted". Pick "Went" or "Skipped" and slide to count it.

### Please test
- After a class ends, answer on Today and check that its notification goes away.
- Press "Went" on a notification, open Bunk, and check that Today says "went".
- Close Bunk fully and open it again. The logo should show right away, without a black screen or a jump.
- Go through the intro on a fresh install, tap "Allow notifications", and check that both switches in Profile are on.

## 1.0.2 (build 3)

### Fixed
- **Timetable photo:** "Upload timetable photo" is back. It was missing in 1.0.1 by mistake. (Tester feedback)
- If photo reading is ever off, the button stays and tells you so.

### Please test
- Upload a photo of your timetable, then check that the classes are right. You need to sign in with Google first.

## 1.0.1 (build 2)

### Changed
- **Semester end date:** "Last month" and "Last day" are now one row, "Semester ends". Tap it and pick the day from a calendar, instead of pressing - and +. (Tester feedback)
- The screen now says what the date is for: "Bunk stops counting classes after this."
- "No end date" is now "Not sure yet". You find it under the calendar.

### Please test
- Set your semester end date while setting up the app, and again from Profile, More, Semester ends.
- Close the app, open it again, and check that the date is still there.

## 1.0.0 (build 1)

The starting point of this log. Earlier changes are in the git history.
