# StreamBox

![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-FFCA28?logo=firebase&logoColor=black)
![AWS](https://img.shields.io/badge/AWS-S3%20%2B%20Lambda-FF9900?logo=amazonaws&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-green)

A Netflix-inspired streaming app built with **Flutter**, **Firebase** and **AWS**.
Free films play for any signed-in user. A VIP film plays only after an administrator approves the user. Videos live in a **private Amazon S3 bucket** and are delivered through a **Lambda function that checks login and VIP status on the server**, so protection does not depend on the app screen.

> Academic project and working prototype. It is not a commercial streaming service.

## Contents

1. [Screenshots](#screenshots)
2. [How to read the app (lights, badges, buttons)](#how-to-read-the-app)
3. [How it works, step by step](#how-it-works-step-by-step)
4. [Integrations at a glance](#integrations-at-a-glance)
5. [Tech stack and architecture](#tech-stack-and-architecture)
6. [Getting started](#getting-started)
7. [Security design](#security-design)
8. [What was tested](#what-was-tested)
9. [Limitations and roadmap](#limitations-and-roadmap)
10. [Conclusion](#conclusion)
11. [Credits and licensing](#credits-and-licensing)

## Screenshots

**Sign in.** Email and password, handled by Firebase Authentication. New users register from the link below the button.

<img src="docs/screenshots/login.png" width="720" alt="Login screen">

**Home.** A featured banner with Play and More Info, then rows of posters. The gold VIP chip in the top bar shows this account is VIP. The magnifier opens search.

<img src="docs/screenshots/home.png" width="720" alt="Home screen with banner and Trending row">

**Details and recommendations.** Poster or backdrop, rating, year, genres, description, a Play button that reflects the title state, and a "More like this" row.

<img src="docs/screenshots/details.png" width="720" alt="Details page with More like this row">

**Search and genres.** Before typing, the screen recommends titles. Genre chips filter the catalogue, and typing searches TMDB and my own films.

<img src="docs/screenshots/search.png" width="720" alt="Search screen with genre chips">

**VIP required.** A non-VIP user tapping a VIP film sees this dialog. Continuing creates a pending request and opens the payment screen.

<img src="docs/screenshots/vip-dialog.png" width="720" alt="VIP required dialog">

**Administration in Firebase Console.** The movie catalogue, the pending VIP request, and the user profile after approval.

<img src="docs/screenshots/firestore-movies.png" width="720" alt="Firestore movies collection">

<img src="docs/screenshots/vip-request.png" width="720" alt="Pending VIP request document">

<img src="docs/screenshots/admin-approval.png" width="720" alt="User document with isVip set to true">

*(Email addresses and user IDs are hidden in the console screenshots.)*

## How to read the app

Every poster carries small signals. They are the quickest way to understand what you can do with a title.

| Signal | Where | Meaning |
|---|---|---|
| **Green dot** | Top-left of a poster, and on the details page | **Playable.** The video file for this title is uploaded to my own private AWS S3 bucket and registered in Firestore with `isAvailable = true`. Pressing Play streams it. |
| **Red dot** | Top-left of a poster, and on the details page | **Not available to stream.** The title comes only from TMDB (poster, description, rating, genres). I do not host a video file for it, so the details page shows a disabled **Not available** button. |
| **Gold VIP badge with a closed lock** | Top-right of a poster | Premium title. The signed-in user is not VIP yet. |
| **Gold VIP badge with an open lock** | Top-right of a poster | Premium title, and this user has been approved. |
| **Gold VIP chip** | Top bar | The signed-in account is VIP. |
| **Yellow "VIP request pending" banner** | Top of Home | A request was created and is waiting for administrator approval. |
| **Button label** | Details page | **Play** (free or unlocked), **Unlock with VIP** (premium and locked), **Not available** (red dot). |

Why mix green and red titles? A catalogue with only a few films looks unfinished, and I cannot legally host commercial movies. TMDB metadata makes the app feel like a real service, while the lights make it clear which titles are actually streamable.

## How it works, step by step

### 1. Account and session

1. The user registers or signs in with email and password through **Firebase Authentication**. Passwords are never stored by the app.
2. On registration the app creates `users/{uid}` in Firestore with `isVip = false` and `paymentPending = false`.
3. A login gate listens to the authentication state, so the right screen opens after every restart and the session persists.
4. Wrong passwords, duplicate emails, weak passwords and network failures show friendly messages.

### 2. Building the home screen

1. Firestore streams my own films from the `movies` collection (title, description, poster, `videoKey`, `isAvailable`, `isVipRequired`).
2. At the same time the app asks **TMDB** for Trending, Popular, Top Rated and 14 genre rows (Action, Comedy, Animation, Sci-Fi, Horror, Drama, Thriller, Romance, Fantasy, Adventure, Family, Crime, Mystery, Documentary). Rows appear one after another as data arrives.
3. If a Firestore film has a `tmdbId`, the app fetches its real poster, backdrop, genres and rating from TMDB. If a TMDB title is also one of my films, my version replaces it, so it keeps its green dot.
4. My playable films are placed first in the rows they belong to.
5. If TMDB cannot be reached, the app still shows my own catalogue, with a small message and a **Retry** button.

### 3. Search and genres

- Opening search shows **Recommended for you** and a row of genre chips.
- A genre chip loads the most popular titles of that genre with a **Load more** button.
- Typing (after a short pause) searches TMDB and my own films. My films that match appear first.

### 4. Details page and recommendations

- Tapping a poster opens the details page. It never starts the video directly.
- On a phone the full poster fills the top. On a wide screen the wide backdrop is used, with the information on top.
- **More like this** is a simple content-based recommendation: each other title gets a score equal to the number of genres it shares with the current title, plus a small bonus for playable titles. The highest scores are shown first.

### 5. The VIP workflow (manual payment approval)

**User side**

1. The user taps a VIP film. The app checks their current profile.
2. If they are not VIP, a **VIP required** dialog appears. On **Continue** the app writes `vipRequests/{uid}` with `status = pending` and sets `paymentPending = true`.
3. The static payment QR screen opens. **Going back never grants access.**
4. The user sees the pending banner on Home.

**Administrator side (Firebase Console, no custom admin site)**

1. Open `vipRequests` and find the pending request.
2. Verify the payment outside the app.
3. In `users/{uid}` set `isVip = true` (and clear `paymentPending`). Set the request `status` to `approved`.

**Back in the app, without a restart:** the app listens to the user's Firestore profile. When `isVip` changes, the lock opens, the VIP chip appears, and the film plays.

### 6. Secure playback

1. The user presses Play. The app does quick checks for a good experience only (red dot, locked VIP).
2. The app gets the user's Firebase ID token and sends the movie id to the Lambda Function URL.
3. The Lambda reads the user and movie from Firestore **using the user's own token**, so Firestore validates the login and applies the security rules.
4. It checks `isAvailable`, `isVipRequired` and `isVip`, and validates the file name.
5. If allowed, it returns an **S3 link that expires after 30 minutes**. Otherwise it returns a clear error such as "VIP access required".
6. The player streams the video from S3. Because the bucket is private, the file cannot be opened without that link.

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

### 7. Reliability details

| Detail | What it does |
|---|---|
| Loading, empty, error, retry states | Every data screen has all four, so the app never shows a blank page |
| TMDB requests | 20 second timeout and one automatic retry |
| Poster images | Fade in, and retry up to five times on a weak network |
| Responsive layout | Card size and banner style change with screen width (phone, tablet, browser) |
| Pull to refresh | Reloads the catalogue and TMDB data |

## Integrations at a glance

| Service | What it provides in StreamBox | Used in |
|---|---|---|
| Firebase Authentication | Email and password accounts, persistent sessions, ID tokens | `auth_repository.dart`, `auth_gate.dart` |
| Cloud Firestore | Profiles, movie catalogue, VIP requests, live entitlement updates | repositories and view models |
| Firebase Console | Manual administration: approve VIP, add movies | no code, used by the administrator |
| TMDB API | Posters, backdrops, descriptions, ratings, genres, search | `tmdb_service.dart` |
| Amazon S3 | Private storage for the playable video files | bucket with Block Public Access on |
| AWS Lambda and Function URL | Checks login and VIP, issues the 30 minute link | `backend/lambda/index.mjs` |
| AWS IAM | Lets the Lambda read only the `movies/` folder | inline policy |
| AWS CloudWatch and Budgets | Logs and a cost alert | AWS Console |
| video_player and Chewie | Playback and controls | `player_screen.dart` |
| cached_network_image | Poster download and caching | `poster_image.dart` |

## Tech stack and architecture

| Area | Technology |
|---|---|
| App | Flutter, Dart, MVVM, Provider |
| Auth and data | Firebase Authentication, Cloud Firestore |
| Video storage | Amazon S3 (private bucket) |
| Authorization | AWS Lambda (Node.js), Function URL, IAM |
| Playback | video_player, Chewie |
| Metadata | TMDB API |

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

### Project structure

```
lib/
  core/          configuration and theme
  models/        Movie, AppUser
  repositories/  Firebase access
  services/      TMDB and video link services
  viewmodels/    state and logic (Provider)
  views/         screens
  widgets/       reusable widgets (movie card, availability dot, poster image)
backend/
  firestore.rules   Firestore security rules
  lambda/index.mjs  Lambda that issues signed video links
docs/screenshots/   images used in this README
```

## Getting started

**Prerequisites:** Flutter SDK, a Firebase project, an AWS account (needed only for video), a free TMDB API key.

1. Clone and install packages:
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
4. Add documents to a `movies` collection with the fields `title`, `description`, `thumbnailUrl`, `videoKey`, `category`, `isVipRequired`, `isAvailable` and optionally `tmdbId`.
5. Run:
   ```
   flutter run --dart-define-from-file=env.json
   ```

Without a Lambda URL the app plays a public test video, and without a TMDB key it shows only your own catalogue.

### AWS setup (summary)

1. Create a **private** S3 bucket (Block Public Access on) and upload videos under `movies/`. A video must be H.264 with AAC audio to play reliably in browsers.
2. Create a Lambda function from `backend/lambda/index.mjs` with environment variables `BUCKET_NAME` and `FIREBASE_PROJECT_ID`, and a 15 second timeout.
3. Give its role an inline policy allowing `s3:GetObject` on `arn:aws:s3:::YOUR-BUCKET/movies/*`. Use your real bucket name.
4. Create a Function URL (auth type NONE, CORS allowing the `authorization` and `content-type` headers and POST).
5. Add a CORS rule to the bucket (GET and HEAD) so browsers can stream and seek.
6. Set a monthly budget alert.

## Security design

| Threat | Mitigation |
|---|---|
| User edits their own `isVip` | Firestore rules allow only `paymentPending` to change |
| Modified app skips the VIP check | The Lambda repeats the check on the server |
| Guessing or sharing public video URLs | Bucket blocks public access, links are signed and expire |
| Requesting files outside the movie folder | The Lambda accepts only `movies/` plus a safe file name, and IAM allows only that prefix |
| Secrets inside the app | None. Only the Lambda URL is used, and keys are supplied at run time and never committed |

## What was tested

Tested manually on an Android phone and in a browser:

- Register, sign in and session persistence
- Home rows, genre rows, search, details page and recommendations
- Green and red lights on playable and browse-only titles
- A non-VIP user tapping a VIP film creates a pending request and sees the payment screen
- After the administrator sets `isVip`, the app unlocks the film live and the film plays
- After `isVip` is set back to false, the Lambda refuses the request
- A call to the Lambda without a login token is rejected
- Playback errors, TMDB failures and missing images show messages with retry

## Limitations and roadmap

| Limitation | Planned improvement |
|---|---|
| Payment is verified manually | Payment gateway with server-side webhooks |
| A signed link can be shared for 30 minutes | CDN with signed cookies, shorter links, device binding |
| The Lambda does not verify the token signature itself | Verify Firebase tokens with Google's public keys in the function |
| The Function URL is public | Request throttling and Firebase App Check |
| Administration happens in the Firebase Console | Small admin dashboard with custom claims |
| Single-file progressive download | Adaptive streaming (HLS) |
| Manual testing only | Unit, widget and integration tests with CI |

## Conclusion

StreamBox delivers what the project set out to prove: a full streaming flow built from small, understandable parts. Users register and sign in, browse a realistic catalogue with genre rows, search and recommendations, and watch the films I host. A premium film leads to a pending request, a manual approval in the Firebase Console, and a live unlock in the app without a restart.

The most important design decision was to keep protection **on the server**. The bucket is private, the app holds no cloud secrets, and one Lambda function decides who gets a temporary link, so hiding a button in the interface is never the only barrier. The green and red lights make the catalogue honest: titles shown only for browsing are clearly separated from the films that can actually be played.

Building it also showed where real projects spend their time. Most problems were configuration details rather than code: a placeholder left in a permission policy, cross-origin settings, and video files that were damaged or in the wrong format. Checking each link of the chain separately (login, Lambda, permissions, file, player) made every one of them easy to find.

The prototype's limits are deliberate and documented above: manual payment checks, shareable short-lived links and a manually administered back office. They define a clear path from this academic project to a production service: payment webhooks, token verification in the function, a CDN with signed cookies, adaptive streaming and automated tests.

## Credits and licensing

- Source code: MIT License (see `LICENSE`).
- Playable videos are openly licensed sample films by the Blender Foundation (Creative Commons Attribution) or short test clips. Video files are not included in this repository.
- Poster images, descriptions and ratings come from TMDB. This product uses the TMDB API but is not endorsed or certified by TMDB.
- No third-party logos or proprietary assets are used.

## Author

Kirtan Bhoi: [LinkedIn](www.linkedin.com/in/kirtanbhoi) | [Email]( bhoikirtan102@gmail.com)
