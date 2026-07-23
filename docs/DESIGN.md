# Toman Design System

## Design Philosophy
* **Minimalist**: Focuses on high-contrast typography, large numbers, and clean layout space.
* **Modern (Glassmorphism)**: Uses translucent glass overlays, blur filters (`BackdropFilter`), and micro-animations to create a premium feel.
* **Trustworthy**: Communicates account status clearly, with native font scaling and high-contrast alert states.

---

## Typography

Toman imports and defaults to the custom **Peyda** (`PeydaFaNum`) font family across all Persian strings to ensure numerals are rendered in clean, proportional Persian glyphs.

* **Headline / Large Numbers**: Bold, high-contrast totals (34pt on Net Worth, 22pt on Bank Cards).
* **Body / Descriptions**: Semibold and Medium weights (14pt to 16pt) with high-contrast neutral colors.

---

## Layout Grid & Components

### 1. Multi-Tab Dashboard Container
Toman displays all key features using a single main screen ([HomeScreen](file:///Users/masoud/IdeaProjects/Toman/lib/features/home/home_screen.dart)) that coordinates three tab views (Profile, Dashboard, and Money) via an Apple-style floating bottom navigation bar.

### 2. Bank Card Carousel
Connected cards render in a horizontal list inside the Dashboard view:
* **Dimensions**: Cards maintain a **5:3 width-to-height aspect ratio** (based on `75%` of the device screen width) for a wider, modern profile.
* **Flat Design System**: Cards are styled flat with a clean outline border (`outlineVariant`) and semi-translucent fills, completely omitting shadows to keep a clean, premium dashboard environment.
* **Dashed Connector Cards**: Connect/Add Account cards render a custom dashed rounded border using a canvas painter, indicating an interactive slot.

### 3. Glassy Floating Navigation Bar
A pill-shaped floating bar sits at the bottom of the screen:
* **Stadium Profile**: Narrow layout (`56px` height, `28px` border radius) sitting floating above the content.
* **Icon-Only Layout**: Removed text labels and active underline indicator pills; active selection is informed solely by filled icon styles and dynamic scaling.
* **Selection Highlighting**: Selected icon lights up in a solid blue accent color (`#51A2FF`), contrasted against semi-translucent inactive icons.

### 4. Grid-Based Connection Sheet
The "Connect Bank" bottom sheet layout presents options inside a 2-column grid of rounded cards (`BorderRadius.circular(16)`), aligning bank icons and labels vertically to create an organized card dashboard.

---

## Theme System (Light & Dark Mode)

Adaptive coloring is handled dynamically through the user's selected Theme mode (supported by a dynamic settings toggle), completely removing any dynamic warm-cream color tints:

### Dark Theme Colors
- **Background**: Pure deep neutral charcoal (`#121212`).
- **Cards & Overlays**: Neutral semi-translucent white overlays (`Colors.white.withOpacity(0.04)` to `0.06`) over the dark backdrop.
- **Divider Lines**: Soft outline accents (`outlineVariant` with `0.3` opacity).

### Light Theme Colors
- **Background**: Crisp cool neutral Slate (`#F8FAFC`, Slate 50).
- **Cards & Overlays**: Neutral semi-translucent black overlays (`Colors.black.withOpacity(0.02)` to `0.03`) over the white backdrop.
- **Divider Lines**: Soft grey border outlines.

---

## Glassy Overlay Notifications

Notifications stack vertically from the top of the screen inside a blur overlay column. Each Toast is themed according to its state type:

| Type | Accent Color | Text Color | Glass Background | Status Icon |
|---|---|---|---|---|
| **Success** | `#4CAF50` (Green) | `#047857` (Dark Emerald) | Frosted Emerald-50 | `Icons.check_circle_outline` |
| **Error** | `#E53935` (Red) | `#B91C1C` (Dark Crimson) | Frosted Red-50 | `Icons.error_outline` |
| **Warning** | `#FF9800` (Orange) | `#B45309` (Dark Amber) | Frosted Amber-50 | `Icons.warning_amber_outlined` |
| **Info** | `#51A2FF` (Brand Blue) | `#0369A1` (Dark Blue) | Frosted Blue-50 | `Icons.info_outline` |