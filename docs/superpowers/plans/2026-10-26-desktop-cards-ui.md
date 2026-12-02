# Desktop Cards UI Refinement Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Refine the existing Quickshell desktop cards toward the supplied dark translucent reference while preserving current layout and behavior.

**Architecture:** Keep the current right-side card stack and left profile card. Adjust only QML geometry, typography, colors, borders, and spacing; leave metrics collection unchanged. Lock and power controls are out of scope because they were cancelled.

**Tech Stack:** Quickshell, QtQuick QML, Canvas.

**Spec:** Existing conversation design direction and supplied reference image.

## Global Constraints

- Preserve the HDMI-A-1 placement and current data bindings.
- Preserve the existing avatar and session-status presentation; do not reintroduce cancelled lock or power controls.
- Do not add new dependencies or new desktop services.

## Review Focus

- Long media titles remain elided within the compact horizontal card.
- Missing battery and missing media continue to render graceful fallback text.
- The cards remain legible on a dark wallpaper with translucent backgrounds.
- The two cards do not overlap at their current margins.
- QML remains statically valid with `qmllint`.

### Task 1: Refine desktop card composition

**Files:**
- Modify: `desktop-cards/cards/DesktopStack.qml`

- [x] Keep the existing clock, media, TokenGarden, and system stack geometry compatible with the current layout.
- [x] Preserve the time hierarchy and border contrast while keeping the existing data text.
- [x] Keep the system meter row compact with readable values and graceful battery fallback.
- [x] Run `qmllint` over all QML directories and verify no diagnostics.

### Task 2: Refine profile card composition

**Files:**
- Modify: `desktop-cards/cards/ProfileCard.qml`

- [x] Reduce excess whitespace and align avatar, identity, and status into a flatter reference-like card.
- [x] Preserve the existing image and session status; cancelled lock/power controls remain absent.
- [x] Run `qmllint` over all QML directories and verify no diagnostics.
