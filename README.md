# StreamBox

![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-FFCA28?logo=firebase&logoColor=black)
![AWS](https://img.shields.io/badge/AWS-S3%20%2B%20Lambda-FF9900?logo=amazonaws&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-green)

A Netflix-inspired video streaming app built with **Flutter**, **Firebase** and **AWS**. Free films play for any signed-in user, and a VIP film plays only for users approved by an administrator. Video is served from a **private S3 bucket** through a **Lambda function that checks login and VIP status on the server**, so protection does not depend on the app UI.

> Academic project and prototype. Not a commercial service.

## Screenshots

| Login | Home | Details |
|---|---|---|
| <img src="docs/screenshots/login.png" width="200"> | <img src="docs/screenshots/home.png" width="200"> | <img src="docs/screenshots/details.png" width="200"> |

| Search | VIP request | Player |
|---|---|---|
| <img src="docs/screenshots/search.png" width="200"> | <img src="docs/screenshots/vip.png" width="200"> | <img src="docs/screenshots/player.png" width="200"> |

## Features

- Email and password authentication with persistent sessions (Firebase Auth)
- Dark, responsive UI: featured banner, category rows, 14 genre rows, details page, search
- Movie catalogue in Cloud Firestore, enriched with posters and descriptions from the TMDB API
- Green and red availability light: playable cloud films against browse-only titles
- Genre-based recommendations ("More like this")
- VIP workflow: pending request, payment QR screen, manual approval, live unlock without restart
- Secure video delivery with 30 minute signed S3 links
- Loading, empty, error and retry states; automatic image retry on weak networks

## Tech Stack

| Area | Technology |
|---|---|
| App | Flutter, Dart, MVVM, Provider |
| Auth and data | Firebase Authentication, Cloud Firestore |
| Video storage | Amazon S3 (private bucket) |
| Authorization | AWS Lambda (Node.js) with a Function URL, IAM |
| Playback | video_player, Chewie |
| Metadata | TMDB API |

## Architecture

```mermaid
flowchart LR
  A[Flutter app] --> B[Firebase Auth]
  A --> C[(Cloud Firestore)]
  A --> D[AWS Lambda]
  D --> C
  D --> E[(Amazon S3 - private)]
  A -->|signed link| E
  A --> F[TMDB API]
```

### Secure playback flow

```mermaid
sequenceDiagram
  participant App as Flutter app
  participant L as AWS Lambda
  participant F as Firestore
  participant S as Amazon S3
  App->>L: POST movie id with Firebase ID token
  L->>F: Read user and movie as the user
  F-->>L: isVip, isVipRequired, videoKey
  L->>L: Check entitlement and validate key
  L-->>App: Presigned S3 link (30 min)
  App->>S: Stream video
```

## Project Structure

```
lib/
  core/        configuration and theme
  models/      Movie, AppUser
  repositories/  Firebase access
  services/    TMDB and video link services
  viewmodels/  state and logic (Provider)
  views/       screens
  widgets/     reusable widgets
backend/
  firestore.rules   Firestore security rules
  lambda/index.mjs  Lambda that issues signed video links
```

## Getting Started

**Prerequisites:** Flutter SDK, a Firebase project, an AWS account (optional for video), a free TMDB API key.

1. Clone the repository and install packages:
   ```
   git clone https://github.com/YOUR-USERNAME/streambox.git
   cd streambox
   flutter pub get
   ```
2. Connect your own Firebase project (generates `lib/firebase_options.dart`):
   ```
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   Enable Email/Password sign-in and Firestore, then publish `backend/firestore.rules`.
3. Copy `env.example.json` to `env.json` and add your TMDB key and Lambda URL. This file is git-ignored.
4. Add movie documents to a `movies` collection (fields: title, description, thumbnailUrl, videoKey, category, isVipRequired, isAvailable, optional tmdbId).
5. Run:
   ```
   flutter run --dart-define-from-file=env.json
   ```

Without a Lambda URL the app plays a public test video, and without a TMDB key it shows only your own catalogue.

### AWS setup (summary)

1. Create a **private** S3 bucket (Block Public Access on) and upload videos under `movies/`.
2. Create a Lambda function from `backend/lambda/index.mjs` with environment variables `BUCKET_NAME` and `FIREBASE_PROJECT_ID`, and a 15 second timeout.
3. Give its role an inline policy allowing `s3:GetObject` on `arn:aws:s3:::YOUR-BUCKET/movies/*`.
4. Create a Function URL (auth type NONE, CORS allowing the `authorization` and `content-type` headers and POST).
5. Set a monthly budget alert.

## Security Design

| Threat | Mitigation |
|---|---|
| User edits own `isVip` | Firestore rules allow only `paymentPending` to change |
| Modified app skips VIP check | Lambda repeats the check on the server |
| Public video URLs | Bucket blocks public access, links are signed and expire |
| Secrets in the app | None: only the Lambda URL; keys supplied at build time |

Known limitations: links can be shared for 30 minutes, the Lambda does not verify the token signature itself (Firestore rejects invalid tokens), and payment is verified manually.

## Roadmap

- Payment gateway with webhooks
- Token signature verification in the Lambda
- CloudFront signed cookies and adaptive streaming (HLS)
- Admin dashboard, tests and CI

## Credits and Licensing

- Source code: MIT License (see `LICENSE`).
- Sample films by the Blender Foundation (Creative Commons Attribution). Video files are not included in this repository.
- This product uses the TMDB API but is not endorsed or certified by TMDB.

## Author

**[Your Name]**: [LinkedIn](https://www.linkedin.com/in/your-profile) | [Email](mailto:you@example.com)
