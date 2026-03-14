# BilsoftSmartAjanda 🚀

**BilsoftSmartAjanda** is a high-performance productivity ecosystem engineered with **Flutter & Dart**. It integrates advanced features such as an LLM-powered assistant, a synchronized calendar engine, a Pomodoro focus module with real-time audio processing, and a sophisticated gamification engine to optimize professional workflows.

---

## 🛠 Technical Architecture

The application is built on a robust, service-oriented architecture designed for scalability and maintainability.

### 1. **Intelligence & Interaction (AI Assistant)**
- **LLM Integration:** Seamlessly integrated with **Groq Cloud API (Llama 3)** for context-aware assistance.
- **Natural Language Processing:** Handles complex queries regarding task management and scheduling.
- **Asynchronous Communication:** Implements non-blocking IO for smooth chat interactions.

### 2. **Calendar & Event Engine**
- **Engine:** Built using `syncfusion_flutter_calendar` for high-performance rendering of scheduling data.
- **Views:** Supports dynamic transitions between Daily, Weekly, and Monthly views.
- **Data Consistency:** Utilizes a centralized data source for real-time updates across multiple UI layers.

### 3. **Focus & Workflow Optimization (Pomodoro)**
- **Real-time Audio Processing:** Integrated with `audioplayers` for ambient sound streaming (Rain, Fire, Nature) with dynamic volume scaling.
- **Timer Logic:** Precision-based countdown logic with background execution support via system notifications.
- **UI Interaction:** State-isolated dialogs using `StatefulBuilder` to ensure high FPS during interaction.

### 4. **Gamification Module (User Engagement)**
- **Algorithm:** A custom-built XP (Experience Points) and Rank-up algorithm.
- **Visual Feedback:** High-frequency event triggers with `confetti` bursts and role-based progression (Stajyer -> Junior Dev -> Senior Mühendis).
- **Engagement Hooks:** Real-time feedback loops based on task completion metrics.

---

## 🏗 Key Implementation Details

- **Design Pattern:** Heavily utilizes the **Singleton Pattern** for service layers (e.g., `ApiService`) and **Repository Pattern** for data handling.
- **Theming:** Full **Material 3** compliance with high-fidelity Dark and Light mode support.
- **Local Persistence:** Secure state persistence using `shared_preferences`.
- **Notifications:** Low-level system integration with `flutter_local_notifications` for precise alerting.

---

## 📦 Dependencies

```yaml
  syncfusion_flutter_calendar: ^20.x.x
  flutter_local_notifications: ^17.x.x
  audioplayers: ^5.x.x
  confetti: ^0.7.x
  fl_chart: ^0.6x.x
  shared_preferences: ^2.x.x
  dio: ^5.x.x
```

---

## 🚀 Getting Started

1. **Clone the repository:**
   ```bash
   git clone https://github.com/CanberkSezgin/BilsoftSmartAjanda.git
   ```
2. **Install dependencies:**
   ```bash
   flutter pub get
   ```
3. **Run the application:**
   ```bash
   flutter run
   ```

---

Generated with ❤️ by Antigravity AI.
