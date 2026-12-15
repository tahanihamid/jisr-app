# Jisr App

Jisr means "bridge" in Arabic. It's a web app I made to help university students get ready for work before they graduate. Students can meet each other, ask an AI advisor for career advice, take skill tests, and earn certificates that anyone can check with a QR code.

This is my graduation project for the Software Engineering Department at İstanbul Nişantaşı University (ESOF433).

**Try it here:** https://jisr-app-c6fb7.web.app

## What you can do in the app

- **Find peers and chat:** search for students by name, major or skill, send a request, and chat once the other student accepts. You can send small photos, see when your last message was seen, delete your own messages, and block someone if you need to. A red mark shows when you have a new message, and you can tap a student's name in the chat to see their profile.
- **Ask the AI advisor:** it uses Gemini and already knows your major, year and skills. You can send it photos (like a CV or notes), and your old chats are saved so you can continue them or start a new one.
- **Take tests:** each major has a 20-question test (the questions are picked randomly from my own question bank). For each skill you want to learn, Gemini writes a new 20-question test. There is also a career guidance assessment, and Gemini writes a short report for you at the end.
- **Get certificates:** every certificate has a QR code that opens a public page to check it, and you can download it as a PDF.
- **Apply for opportunities:** internships that match your major, and volunteering for everyone. You fill in a short form, attach your CV, and your application waits for review. The organizations there are made-up examples for the demo.
- **Keep your info private:** your email and phone stay hidden unless you choose to show them.
- **Make it yours:** English, Arabic or Turkish, light or dark mode.

## What I used

- Flutter and Dart for the app (it runs in the browser)
- Firebase for login (Authentication), the database (Firestore) and hosting, all on the free plan
- Gemini through Firebase AI Logic, so there is no API key inside the app
- Some packages: `qr_flutter`, `pdf`, `printing`, `image_picker`, `shared_preferences` and `web`

## Where things are

```
lib/
  data/       lists and test questions
  l10n/       the texts in English, Arabic and Turkish
  models/     data classes
  screens/    the app screens
  services/   the code that talks to Firebase and Gemini
  theme/      colors and theme
  widgets/    small widgets used in many screens
```

## Run it yourself

1. Install Flutter
2. `flutter pub get`
3. `flutter run -d chrome`
4. To publish: `flutter build web` and then `firebase deploy --only hosting`

The Firebase settings files aren't in this repo, so you need to connect your own Firebase project first (`flutterfire configure`).

## Things to know

- I tested the app with about 5 to 10 real students. The other students you see in the app are sample students that I added for the demo, so you can try the features. The app isn't connected to the real student system of the university.
- The certificates are made by the app itself, so they're not the same as certificates from an accredited institute.
- The AI can make mistakes, so use it as a helper only.
- The new message mark only shows while the website is open. Phone notifications, files and voice messages in the chat, changing the email inside the app, and volunteering hours are things I'd like to add later.

## About me

- **Student:** Tahani Yousif Abubakar Hamid (20222022784)
- **Advisor:** Dr. Sibel Boran
