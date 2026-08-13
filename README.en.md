# WigPlay

> Bring mini-games onto the iPhone home-screen widget: play Gomoku, Texas Hold'em, and a calculator right on the desktop.

WigPlay is an iOS app built with **WidgetKit + App Intents + SwiftUI**. Game state is persisted and shared between the widget and the main app via an App Group.

## Documentation

| Doc | Perspective |
| --- | --- |
| [产品文档.md](产品文档.md) | Product (definitions, users, features, journey, roadmap) |
| [工作文档.md](工作文档.md) | Engineering (architecture, data flow, protocol, build, pitfalls) |
| [README.md](README.md) | Quick start (Chinese) |

## Built-in games

- **Gomoku (`gomoku`)** — 15×15 vs AI, with undo / reset.
- **Texas Hold'em (`poker`)** — 1 human vs 5 AI; fold / check / call / raise / all-in / deal.
- **Calculator (`calculator`)** — four-operation expression calculator with two-line display.

## Quick start

Open `WigPlay.xcodeproj`, run the `WigPlay` scheme, then add the **WigPlay** widget from the home-screen edit mode and pick a game.

> ⚠️ Do not modify or regenerate `project.pbxproj` (it carries the real-device signing). See [工作文档.md](工作文档.md) §9.
