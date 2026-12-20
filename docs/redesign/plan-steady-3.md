# STEADY — Design Discovery & Product Experience Redesign

**Project:** Steady  
**Phase:** Design Discovery (before Phase 1)  
**Platform:** Native iOS / SwiftUI  
**Preferred OS:** iOS 26+, with backward compatibility where practical  
**Languages:** Polish (default), English  
**Status:** Exploration and concept selection. No production UI implementation yet.

---

# 1. Mission

We are redesigning Steady from the ground up.

The current interface is rejected as a design direction. Do not attempt to improve it by simply changing colors, adjusting spacing, replacing icons, or polishing existing cards.

The goal is to create a distinctive, premium, interactive native iOS product with its own visual identity and recognizable interaction model.

Steady should not look like another generic wellness, meditation, mood-tracking, or mental-health application.

It should feel like a carefully designed digital instrument that helps users regain control during emotionally difficult moments.

The result must be visually memorable, intuitive, technologically sophisticated, and genuinely useful.

**Important:** Do not start implementation before the user has reviewed and selected a design concept.

# 2. Product context

Steady is an offline-first iOS application for adults with ADHD and/or BPD who want to manage intense emotional states and interrupt impulsive reactions.

Typical situations:
- Anger and frustration.
- Panic and emotional overload.
- Feeling rejected or hurt.
- Strong impulses to send an aggressive message.
- Difficulty calming down.
- Difficulty choosing a safe next action.

The application guides users through:
1. Recognizing the current state.
2. Checking immediate safety.
3. Understanding emotional intensity.
4. Regulating the nervous system through practical exercises.
5. Reconsidering the situation.
6. Choosing a safe next step.
7. Reflecting on the experience.

The app also contains:
- Exercise Library.
- Personal Toolkit.
- If-Then plans.
- Emotion Journal.
- Triggers.
- Statistics and insights.
- Safety Plan.
- Settings and privacy controls.

## Core product principle

The user should not need to understand the application before using it.

When someone opens Steady during an emotional crisis, the interface must immediately communicate what to do next.

# 3. Essential design principle: Minimalism and cognitive calm

This principle is mandatory across all three design concepts.

The current application suffers from excessive text, repetitive cards, insufficient spacing, weak visual hierarchy, and too many competing elements.

The new interface must solve these problems fundamentally.

The goal is not simply to display fewer elements.

The goal is to create an interface where every element has a clear purpose and enough visual space to be understood independently.

## 3.1 Visual breathing room

Use generous negative space.

- Separate unrelated content groups clearly.
- Avoid stacking multiple cards directly on top of each other.
- Give important elements room to stand out.
- Avoid filling empty space just because it exists.
- Use spacing to communicate hierarchy.
- Create clear visual pauses between major sections.

Whitespace is a deliberate design element, not wasted screen space.

## 3.2 Content density

Keep the initial screen visually calm.

- Avoid long explanatory paragraphs.
- Avoid displaying every available feature simultaneously.
- Avoid repeating information already communicated through visual elements.
- Do not display unnecessary subtitles beneath every heading.
- Do not make every feature compete for attention.
- Prefer short, meaningful labels.

A screen should not resemble a dense e-commerce dashboard, a crowded productivity application, or a collection of promotional cards.

## 3.3 Progressive disclosure

Show users only what they need at the current moment.

For example:
- Home displays the primary action and a few relevant shortcuts.
- Detailed exercise instructions appear after selecting an exercise.
- Advanced settings remain inside the relevant settings area.
- Journal statistics appear when requested, not alongside every journal entry.
- Additional controls become visible only when they are relevant.

Do not expose the entire feature set on the Home screen.

## 3.4 Visual hierarchy

Each screen must have an obvious visual starting point.

Establish:
1. Primary visual anchor.
2. Primary action.
3. Secondary information.
4. Optional or advanced functionality.

A user should be able to understand the screen within seconds.

Do not use the same visual weight for every element.

## 3.5 Component discipline

Do not solve every layout problem with another rounded rectangle.

Use a variety of visual structures:
- Open layouts.
- Floating controls where appropriate.
- Typography-led sections.
- Carefully composed visual objects.
- Subtle separators.
- Contextual overlays.
- Interactive visual elements.

Cards should be used only when grouping information genuinely improves comprehension.

## 3.6 Minimalism must not reduce usability

Do not remove essential information or make controls mysterious in the name of minimalism.

- Important actions must remain discoverable.
- Navigation must remain understandable.
- Gesture alternatives must exist.
- Accessibility labels must be provided.
- Safety access must remain obvious.

**The interface should feel simple, not incomplete.**

# 4. Design inspiration

Study the interaction principles behind these products.

## Candles

Reference principle:
- A memorable central visual element.
- Atmospheric visual identity.
- A simple interaction that becomes the focus of the experience.

## Shazam

Reference principle:
- One obvious primary action.
- Minimal cognitive load.
- Immediate understanding of what the application does.

## Tinder

Reference principle:
- Gesture-driven interaction.
- Direct manipulation of interface elements.
- Clear feedback after each action.

These are references for interaction design, not templates to copy.

Do not reproduce their branding, layouts, or exact visual elements.

Develop an original Steady identity.

# 5. Design philosophy

The new experience should combine:

- Premium native iOS craftsmanship.
- Distinctive visual identity.
- Interaction-first design.
- Strong minimalism.
- Generous negative space.
- Clear visual hierarchy.
- Organic and atmospheric visual elements.
- Subtle but meaningful motion.
- Excellent typography.
- Intuitive navigation.
- Accessibility without sacrificing visual quality.

The interface should feel alive, but never chaotic.

Avoid:
- Generic wellness templates.
- Medical or hospital aesthetics.
- Repetitive rounded rectangular cards.
- Conventional dashboards.
- Excessive text.
- Generic icon grids.
- Excessive visual density.
- Decorative gradients without purpose.
- Liquid Glass used merely because it is available in iOS 26.
- Gamification, streaks, points, and confetti.
- Animations that delay access to essential functionality.

Do not make every screen follow the same composition.

Different parts of the application should have their own interaction identity while sharing a coherent design language.

# 6. Signature interaction: Steady Core

Explore an original central interactive element provisionally named **Steady Core**.

This is a design direction, not a mandatory implementation decision.

The element could be:
- An organic animated object.
- A responsive light source.
- An abstract breathing form.
- A fluid geometric composition.
- A dynamic visual element that changes according to the user's interaction state.

The goal is to create an immediately recognizable visual anchor for Steady.

## Potential behavior

**Calm state**
- Slow, subtle movement.
- Inviting but not distracting.
- A clear primary action.

**Emotional distress**
- The visual element may become more focused and guide the user toward a short regulation exercise.
- Avoid simulating or intensifying distress.

**Breathing exercise**
- Expands and contracts according to the breathing rhythm.
- Provides clear timing and progress feedback.

**Grounding exercise**
- Can transform into a visual guide for the next action.

**Completed exercise**
- Provides quiet, satisfying feedback without gamification.

## Requirements

The element must be functional, not just decorative.

Explore:
- Tap interaction.
- Long press, if justified.
- Dragging or gesture-based interaction, if intuitive.
- Haptic feedback.
- Dynamic animation states.
- Reduced-motion alternatives.

Never make essential functionality dependent on a gesture, animation, or haptic feedback.

# 7. Three design concepts

Develop three materially different design concepts.

Do not create three versions of the same card-based layout with different colors.

Each concept must have a different visual identity and interaction philosophy.

All three concepts must follow the Minimalism and Cognitive Calm principles defined in Section 3.

## Concept A — Organic Core

Direction:
- A central organic visual object.
- Atmospheric backgrounds.
- Soft lighting and carefully controlled depth.
- The main action is built around the central element.
- Exercises use motion and visual feedback.

Explore whether the application can feel like an interactive calming instrument.

## Concept B — Spatial Interface

Direction:
- More experimental spatial composition.
- Interactive circular elements.
- Radial navigation or contextual controls.
- Gestures and direct manipulation.
- Dynamic transitions between functional areas.

Explore how to make the application feel interactive without becoming confusing.

Keep the number of visible controls low. Spatial interaction must not become visual clutter.

## Concept C — Editorial Minimalism

Direction:
- Strong typography.
- Carefully composed layouts.
- Distinctive visual hierarchy.
- Minimal but expressive visual elements.
- A highly refined primary interaction.
- Strong use of negative space.

Explore how to achieve a premium experience without relying on complex visual effects.

## Concept evaluation

For each concept, document:

| Criterion | Questions |
|---|---|
| Identity | Is it immediately recognizable? |
| Clarity | Does the user understand what to do? |
| Interaction | Does it offer meaningful interaction? |
| Minimalism | Does it avoid visual and informational overload? |
| Negative space | Does the composition give elements enough room? |
| Emotional suitability | Does it work during distress? |
| Accessibility | Does it work with VoiceOver and Reduce Motion? |
| Technical feasibility | Can it be implemented reliably in SwiftUI? |
| Performance | Will animations remain smooth? |
| Scalability | Can the visual language support all app sections? |

Recommend one concept, but do not select it on behalf of the user.

The user makes the final decision.

# 8. Home screen exploration

The Home screen is the most important design deliverable.

Create at least three different Home screen compositions, corresponding to the three concepts.

Explore the following information hierarchy:

1. Short personal greeting or contextual status.
2. Signature interactive element.
3. One obvious primary action.
4. A few contextual quick actions.
5. Safety Plan entry point.
6. Optional personal toolkit preview.

Do not force all these elements onto the first screen.

The Home screen should feel intentional and focused.

Use progressive disclosure and generous negative space.

The first viewport should communicate the application's purpose without requiring extensive scrolling.

The user must immediately understand:
- What Steady does.
- What the main action is.
- How to get help.
- Where to find personal tools.

The Home screen should not become a dashboard full of information.

# 9. Navigation architecture

Use exactly five primary tabs:

1. Home
2. Toolkit
3. Journal
4. Insights
5. Settings

### Home
- Main Steady experience.
- Steady Core exploration.
- Primary regulation action.
- Prominent Safety Plan entry point.

### Toolkit
- Exercise Library.
- Saved exercises.
- Personal tools.
- If-Then plans.

### Journal
- Emotion journal.
- Triggers.
- Previous entries.

### Insights
- Statistics.
- Patterns.
- Personal progress and trends.

### Settings
- Preferences.
- Accessibility.
- Privacy.
- Sensory overload settings.

### Safety access

Safety Plan must be accessible directly from Home.

The danger/emergency action must remain persistently accessible across all primary application screens.

Red must be reserved exclusively for danger-related actions.

Do not hide emergency access inside a tab, menu, or secondary screen.

# 10. Emergency Mode

Emergency Mode is a critical product feature.

Do not redesign it as a complicated interactive playground.

Its purpose is to reduce cognitive load and guide the user through a predictable sequence.

Requirements:
- Immediate access.
- Clear progress.
- One primary action at a time.
- Large, accessible controls.
- Short instructions.
- No unnecessary navigation.
- No long animations.
- No mandatory gestures.
- Clear danger escalation.
- Reliable offline operation.

Explore visual continuity between the Home signature element and Emergency Mode, but preserve the simplicity of the emergency workflow.

# 11. Visual identity exploration

Do not assume the current palette is final.

Explore at least three distinct color directions.

Potential directions:
- Warm, atmospheric, natural.
- Deep, sophisticated, luminous.
- Light, editorial, understated.

For each palette, define:
- Primary background.
- Secondary background.
- Primary surface.
- Secondary surface.
- Primary text.
- Secondary text.
- Main accent.
- Strong accent.
- Danger.
- Light theme.
- Dark theme.

Avoid selecting colors based only on aesthetics.

Test actual foreground/background combinations against WCAG AA.

Red is exclusively reserved for danger-related elements.

The design must support both light and dark themes.

# 12. Typography and composition

Explore:
- SF Pro and SF Rounded where appropriate.
- Expressive but readable typography.
- Clear information hierarchy.
- Large enough touch targets.
- Generous negative space.
- Controlled spacing and alignment.
- Dynamic Type support through accessibility sizes.

Polish is the default language.

Polish text can be substantially longer than English text. All layouts must accommodate localization without clipping or awkward wrapping.

Typography should help users navigate the interface, not create more visual noise.

# 13. Motion and interaction system

Motion must have a purpose.

Explore:
- Spring-based transitions.
- Breathing animations.
- Morphing visual elements.
- Gesture feedback.
- Haptic responses.
- State transitions.
- Subtle ambient motion.

Use motion to communicate state and cause-and-effect, not to decorate every component.

Respect:
- Reduce Motion.
- Sensory overload mode.
- Battery and performance constraints.
- VoiceOver.
- Accessibility settings.

Animations should never delay access to essential controls.

# 14. Technical constraints

The application is native SwiftUI.

Preferred target: iOS 26.

However:
- Inspect the existing deployment target.
- Do not silently increase the minimum supported iOS version.
- Use availability checks for newer APIs.
- Keep the implementation compatible with the lowest practical supported version.
- Avoid unnecessary third-party dependencies.
- Prefer native SwiftUI and system frameworks.

The application is offline-first and local-only.

Do not introduce:
- User accounts.
- Analytics.
- Cloud synchronization.
- External tracking.
- Unnecessary network dependencies.

Preserve the existing data and application logic unless a change is explicitly approved.

# 15. Accessibility and safety

Design for people who may be experiencing cognitive overload.

Requirements:
- VoiceOver support.
- Dynamic Type.
- Minimum 44pt touch targets.
- Sufficient contrast.
- Reduced-motion alternatives.
- Sensory overload mode.
- No color-only communication.
- Clear focus order.
- Predictable navigation.
- Accessible alternatives to gestures.

The application must remain usable without animations, sound, vibration, or complex interactions.

# 16. Required deliverables

Create the following documents and prototypes.

### 00 — Existing application audit

`docs/redesign/00-repository-audit.md`

Inspect:
- Existing architecture.
- Current screens.
- Navigation.
- Data models.
- Persistence.
- Localization.
- Deployment target.
- Existing tests.
- Widget infrastructure.
- Privacy and safety logic.

Do not modify production code.

### 01 — Design concepts

`docs/redesign/01-design-concepts.md`

Document all three concepts.

Include:
- Design philosophy.
- Visual identity.
- Interaction model.
- Minimalism strategy.
- Information density.
- Negative-space strategy.
- Strengths and weaknesses.
- Technical feasibility.
- Accessibility implications.

### 02 — Visual prototypes

`docs/redesign/02-visual-prototypes/`

Create visual prototypes or SwiftUI previews for all three Home concepts.

Each concept should include:
- Home screen.
- Primary interaction.
- Example exercise state.
- Navigation.
- Light and dark appearance.

Use realistic Polish text.

The prototypes must demonstrate actual composition and spacing, not just describe them.

Do not use production implementation as a shortcut for the concept exploration.

### 03 — Concept comparison

`docs/redesign/03-concept-comparison.md`

Compare the concepts and recommend one.

Include a comparison of visual density, whitespace, clarity and interaction complexity.

Do not make the final decision for the user.

### 04 — Design decision record

`docs/redesign/04-design-decisions.md`

Record the user's selected:
- Concept.
- Color direction.
- Signature interaction.
- Navigation details.
- Motion philosophy.
- Typography.
- Home screen composition.
- Minimalism and content-density preferences.

### 05 — Final design specification

`docs/redesign/05-design-specification.md`

Only create the final specification after the user approves the concept.

Include:
- Design tokens.
- Component system.
- Navigation.
- All screens.
- Interaction states.
- Animations.
- Accessibility.
- Localization.
- Light and dark themes.
- Widget visual direction.
- Spacing and content-density rules.

# 17. Working procedure

Work in small, reviewable steps.

**Step 1:** Audit the existing repository.

**Step 2:** Study the supplied visual references.

**Step 3:** Develop three materially different concepts.

**Step 4:** Create visual prototypes.

**Step 5:** Present the concepts to the user.

**Step 6:** Discuss differences and gather feedback.

**Step 7:** Refine the selected concept.

**Step 8:** Obtain explicit approval.

**Step 9:** Produce the final design specification.

Do not start rewriting production SwiftUI screens before Step 8.

Maintain:

`docs/redesign/PROGRESS.md`

Record completed work, open questions, design decisions, and blockers.

Keep the application buildable. Do not make destructive changes to existing functionality.

# 18. First task

Start with the repository audit and visual reference analysis.

Then develop the three design concepts.

Do not implement the redesign yet.

Your first presentation to the user must make the differences between the three concepts obvious.

The user should be able to look at the prototypes and say:

- I prefer this visual identity.
- I prefer this interaction model.
- I want to combine these specific elements.
- I dislike this particular direction.

The objective is not to get approval for a generic redesign.

The objective is to discover what Steady should actually become.

---

# Final design principle

Steady must not feel like a collection of screens.

It must feel like one coherent, recognizable, interactive product.

**Minimalism is not the absence of functionality. It is the absence of unnecessary cognitive effort.**

Every element must earn its place on the screen.

Give the user space to think, space to breathe, and one clear next step.
---

# Amendments from Maks (2026-12-20), these override the text above

1. **Branch.** Steady 3 work lives on `claude/steady-3-discovery`. On this branch anything may change, including the
   existing concept, screens and code. Steady 2 (`claude/project-thread-hpl2mx`, palette 4) stays as the fallback.
2. **Cards (overrides 3.5).** Take the visual style of shadcn/ui: thin borders, neutral surfaces, a strict spacing
   scale, calm radii. Cards are allowed wherever they genuinely group information; the goal is no clutter, not
   no rectangles. shadcn itself is React, so only its style is carried over to SwiftUI.
3. **Icons.** One main set: Solar (SVG into the asset catalog, CC BY 4.0 credit in About). 3dicons only for 3 to 5
   illustrations, never as UI icons. Iconify only as a source of SVGs. No mixing of sets in the UI.
4. **Fonts (overrides 12).** Fontshare fonts may replace SF Pro / SF Rounded when they read better and look better.
   Requirements: full Polish diacritics, a licence that allows embedding in an app, Dynamic Type scaling.
5. **Platform (overrides 14).** Target iOS 26+. Raising the minimum deployment target to 26 is approved.
6. **Theme (overrides 11).** Light theme only for now; dark comes later.
7. **Colour.** Explore 6 palette directions, light theme only, each checked against WCAG AA.
8. **What "premium" means here.** Minimal but never unclear: you always know where you are, what to do next, and the
   eye has an anchor. Harmonious colours and purposeful animation, as in Headspace, How We Feel and Apple Fitness.
   Not taken from them: Fitness rings and streaks (no gamification), emotion colours that use red (red is danger
   only), swipe-only interactions (every gesture has a button).
9. **Liked reference:** the pearl on cream (`references/ref-liked-pearl.png`). Keep the object and the cream; drop the
   low-contrast monospace text and the hamburger menu. Rejected: dense dashboards (`references/ref-rejected-cluttered.png`).
10. **Prototypes** are interactive HTML pages that open on the phone. They must match the later SwiftUI result: one
    shared token file (colours, type scale, spacing, radii, motion) feeds both the HTML and the Swift code, and CI
    screenshots of the SwiftUI screens are compared with the prototype.
11. **Every UI task** uses: fontshare.com (fonts), Solar / 3dicons / Iconify (icons), shadcn/ui (component style),
    styles.refero.design and mobbin.com (references; Maks supplies screenshots, both are behind a login).
