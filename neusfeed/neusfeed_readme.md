# NEUsFeed — CICS Announcement Portal

**NEUsFeed** is a centralized, real-time web and mobile bulletin application built exclusively for the **College of Informatics and Computing Studies (CICS)** at **New Era University**. It streamlines academic and department communications by enabling authorized CICS administrators to publish, manage, and target notices in real time while allowing students to filter, bookmark, and acknowledge important advisories.

🌐 **Live Web Deployment:** [https://neusfeed-appdev.netlify.app/](https://neusfeed-appdev.netlify.app/)

---

## 📋 Table of Contents
- [Features](#-features)
- [System Architecture](#-system-architecture)
- [Tech Stack](#-tech-stack)
- [Project Structure](#-project-structure)
- [Getting Started](#-getting-started)
- [Deployment (Netlify)](#-deployment-netlify)
- [Contributors](#-contributors)

---

## ✨ Features

### 1. Institutional Role-Based Authentication
- **Strict `@neu.edu.ph` Domain Validation:** Enforces institutional email regex validation (`^[a-zA-Z0-9._%+-]+@neu\.edu\.ph$`) and restricts Google OAuth (`hostedDomain: 'neu.edu.ph'`) exclusively to New Era University accounts.
- **Role-Based Access Control (RBAC):** Separates **Student** and **Administrator** sessions via Cloud Firestore (`users` collection). Public self-registration is enabled for Students and disabled on the Administrator portal.
- **Multiple Auth Methods:** Supports institutional Email/Password sign-in, password reset via email, and one-click **Sign in with NEU Google Account**.

### 2. Administrator Content Management (CRUD)
- **Create, Edit & Delete Announcements:** Dedicated form with validation (`GlobalKey<FormState>`) to draft, publish, or update notices.
- **Drafts & Instant Publishing:** Save notices as `DRAFT` for review before publishing live (`PUBLISHED`) to all students.
- **Urgency & Program Tagging:** Mark critical notices as **Urgent** and target specific CICS tracks (`ALL_CICS`, `BSIT`, `BSCS`, `BSIS`, `BSEMC`).
- **Delete with Undo Recovery:** Provides a timed `UNDO` SnackBar action that immediately restores deleted records back to Cloud Firestore.

### 3. Student Dashboard & Engagement
- **Real-Time Live Feed:** Powered by Cloud Firestore `.snapshots()` streams—newly published or updated announcements appear immediately without manual page reloads.
- **Search & Program Filtering:** Filter notices by CICS degree program, urgency status, or keyword/reference code (e.g., `CICS-2026-001`).
- **Accessibility & Personalization:**
  - Adjustable reading font sizes (`A-` / `A+`) inside the announcement reader modal.
  - Per-student **Bookmarking** and **Confirm Receipt of Notice** acknowledgment synced to Firestore (`user_preferences`).

### 4. Responsive Cross-Platform UI
- Built with **Flutter Material 3** using New Era University's official Navy Blue (`#081E3F`) and Gold (`#B5892E`) palette.
- Adaptive layout using `LayoutBuilder`: renders a persistent desktop navigation sidebar on wide viewports ($\ge 850\text{px}$) and a mobile bottom `NavigationBar` with floating action controls on smaller screens.

---

## 🏗 System Architecture

```text
┌──────────────────────────────────────────────────────────────┐
│                 Flutter Client (Web / Mobile)                │
│  ┌────────────────┐  ┌──────────────────┐  ┌──────────────┐  │
│  │   Screens &    │  │ ChangeNotifier / │  │   SQLite     │  │
│  │ Material 3 UI  │◄─┤ ListenableBuilder│  │ Local Schema │  │
│  └────────────────┘  └────────┬─────────┘  └──────────────┘  │
└───────────────────────────────┼──────────────────────────────┘
                                │
                 ┌──────────────┴──────────────┐
                 ▼                             ▼
   ┌───────────────────────────┐ ┌───────────────────────────┐
   │  Firebase Authentication  │ │      Cloud Firestore      │
   │  • @neu.edu.ph Email/Pass │ │  • users/                 │
   │  • NEU Google OAuth SSO   │ │  • announcements/         │
   └───────────────────────────┘ │  • user_preferences/      │
                                 └───────────────────────────┘
```

---

## 🛠 Tech Stack

- **Frontend Framework:** Flutter (Dart, Material 3)
- **State Management:** Built-in `ChangeNotifier` & `ListenableBuilder`
- **Authentication:** Firebase Authentication & Google Sign-In (`google_sign_in`)
- **Cloud Database:** Cloud Firestore (Real-time NoSQL streams)
- **Local Database Schema:** SQLite (`sqflite` / `sqflite_common_ffi_web`)
- **Web Hosting:** Netlify

---

## 📂 Project Structure

```text
neusfeed/
├── lib/
│   ├── data/
│   │   ├── announcement_repository.dart   # Cloud Firestore real-time stream & CRUD logic
│   │   └── database_helper.dart           # Local SQLite relational table helper
│   ├── models/
│   │   ├── announcement.dart              # Immutable Announcement data model
│   │   ├── cics_program_category.dart     # CICS degree program enums & metadata
│   │   └── user_session.dart              # Active user session & role model
│   ├── screens/
│   │   ├── announcement_detail_screen.dart# Reader modal with A-/A+, Bookmark & Receipt Ack
│   │   ├── announcement_form_screen.dart  # Admin Create/Edit notice form
│   │   ├── announcements_list_screen.dart # Full bulletin list, search & status tabs
│   │   ├── app_session_controller.dart    # Auth state & session routing controller
│   │   ├── home_dashboard_screen.dart     # KPI Bento cards, hero notice & quick filters
│   │   ├── login_portal_screen.dart       # @neu.edu.ph Sign-In, Sign-Up & Google SSO
│   │   ├── main_navigation_shell.dart     # Responsive sidebar / bottom navigation shell
│   │   └── saved_and_account_screen.dart  # Bookmarked notices & user profile settings
│   ├── widgets/
│   │   ├── announcement_card.dart         # Reusable announcement list/grid card
│   │   ├── google_logo_painter.dart       # Custom Canvas Google logo painter
│   │   ├── meta_row.dart                  # Metadata display helper widget
│   │   └── neu_emblem_badge.dart          # NEU / CICS emblem widget
│   ├── app.dart                           # Root MaterialApp & NEU theme configuration
│   ├── firebase_options.dart              # Firebase project configuration
│   └── main.dart                          # Application entry point
└── pubspec.yaml
```

---

## 🚀 Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (`>=3.x`)
- A configured Firebase project with **Email/Password** and **Google** sign-in providers enabled, plus **Cloud Firestore**.

### Local Installation & Run
1. **Clone the repository:**
   ```bash
   git clone https://github.com/<your-username>/NEUsFeed.git
   cd NEUsFeed/neusfeed
   ```
2. **Install dependencies:**
   ```bash
   flutter pub get
   ```
3. **Run on Chrome (Web) or a connected mobile device:**
   ```bash
   flutter run -d chrome
   ```

---

## 🌍 Deployment (Netlify)

To build and deploy the production Flutter Web bundle:

```bash
cd neusfeed
flutter build web
```

Upload or drag-and-drop the generated `neusfeed/build/web` directory into **Netlify Deploys**. Ensure your Netlify domain is added under **Firebase Console > Authentication > Settings > Authorized domains** for Google SSO to work in production.

---

## 👥 Contributors

- **Rayah Jenine Paje** — *UI/UX & Frontend Developer* (Wireframes, Material 3 theming, responsive layouts, custom Flutter widgets, navigation, and UI integration)
- **Luis Fajardo** — *Application Logic & Data Developer* (Firebase Authentication, `@neu.edu.ph` validation, Role-Based Access Control, Cloud Firestore real-time sync, CRUD operations, and SQLite schema)

---

*Developed for Application Development — College of Informatics and Computing Studies, New Era University.*