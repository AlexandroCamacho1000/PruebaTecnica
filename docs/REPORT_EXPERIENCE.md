# Project Experience Report

## 1. Introduction

When I got this project, I was really interested in the chance to work with Firebase and Flutter. I have development experience, but this specific combination was new for me. Because of family commitments during the holidays and some work that had piled up, I used the holiday break to focus completely on the development.

## 2. Learning Process

**Flutter:** It took me some time to get comfortable with the widget system, but after practicing I got the hang of it. Hot reload was really helpful.

**Firebase:** I learned how to use Firestore, Storage, and Authentication together. I had to figure out how to structure data in a NoSQL database and set up the security rules properly.

**Clean Architecture:** This was the most challenging part. I had to study how to separate code into layers correctly. At first I made mistakes mixing logic from different layers, but I fixed it later.

**BLoC:** For handling app state, I learned BLoC. It helped me keep the code organized, especially as the app grew.

## 3. Challenges Faced

**Firebase Setup:** The initial setup gave me some trouble. I had to make sure all the configuration files were in the right place.

**Firestore Data Structure:** Deciding how to organize collections and documents was important. I had to think about how the app would scale.

**Security Rules:** Setting up Firestore rules to be secure but functional needed several revisions.

**Authentication:** Implementing both email/password and Google Sign-In had its complications, especially handling different authentication states.

**Time Management:** With family commitments during the holidays, I had to organize my time well to make progress on the project.

## 4. Reflection and Future Improvements

This project taught me a lot about Firebase and clean architecture. I now see the value of having a clear structure in the code.

If I could continue with the project, I'd like to add:

1. **More login methods:** Apple Sign-In, GitHub login
2. **Comment system:** So users can comment on articles
3. **Real-time notifications:** For new articles or comments
4. **Better search:** With filters and suggestions
5. **User profiles:** Where journalists can show their work
6. **Better offline mode:** Even though we use Firebase, we could cache more content

I'd also add more tests and improve error handling.

## 5. Project Evidence

The application includes:

- Complete authentication system (email and Google)
- Full article CRUD using Firestore
- Image upload to Firebase Storage
- Responsive UI following the Figma design
- Complete navigation between screens
- State management with BLoC
- Clean architecture implemented

## 6. Extra Features Implemented

**Google Sign-In:** I implemented Google authentication in addition to basic login, improving user experience.

**Image system:** Article images get uploaded to Firebase Storage with compression and display efficiently.

**Error handling:** I implemented a basic system to show errors to users in a friendly way.

**Improved UI:** I added some small visual improvements over the original design.

## 7. Symmetry Values

**Truth is King:** I made technical decisions based on what I learned worked, not what was most popular. For example, I chose BLoC after evaluating different options.

**Total Accountability:** Despite the time challenges, I made sure to complete the project with the best quality possible.

**Maximally Overdeliver:** I added extra features like Google Sign-In and UI improvements, and made sure the architecture was solid for future expansion.

## 8. Conclusion

It was a valuable experience working on this project. I learned a lot about Firebase and Flutter, and even though there were challenges, I'm happy with the result. The app works, has good architecture, and meets all requirements.

I especially enjoyed working with Firebase because it's powerful and relatively easy to use once you understand how it works.

I appreciate the opportunity to work on this project and demonstrate my ability to learn and apply new technologies.