# Steady 3: design concepts

All three share: light theme, cream field, one anchor per screen, one primary pill, Solar icons, Pally + Nunito,
five tabs (Start, Zestaw, Dziennik, Przegląd, Ustawienia), a small red SOS pill on every primary screen, and a
quick check-in. Prototype: `02-visual-prototypes/`.

## A · Organic pearl
- **Idea:** the screen is a stage for one luminous pearl. It breathes slowly; holding it starts paced breathing
  (pearl grows on inhale, shrinks on exhale, haptic tick at each turn). One big "Muszę się uspokoić" pill, two
  quiet links (Safety plan, Quick check-in).
- **Check-in:** 2D pad (energy × pleasantness) with the pearl as the knob; words follow the position.
- **Exercise:** full-screen colour stage, ring progress, pearl in the ring, one word ("Wydech"), pause and sound.
- **Strengths:** most recognisable, clearest single action, interaction is the product.
- **Weaknesses:** the pearl must be rendered well (iOS 26 shaders / MeshGradient), otherwise it looks cheap.
- **Accessibility:** hold has a button alternative ("Wolę bez trzymania"); Reduce Motion freezes the pearl and
  switches to a counting text guide; VoiceOver reads the phase and count.

## B · Orbit
- **Idea:** the pearl sits in the centre with four actions on an orbit (Breath, Check-in, Plan, Toolkit). Drag the
  pearl to a target or tap an icon; the target previews what will start before you let go.
- **Check-in:** a circular wheel: angle = emotion family, distance = intensity.
- **Strengths:** most interactive, playful without gamification.
- **Weaknesses:** more motion and visual parts; the orbit gets cramped at large Dynamic Type; drag is the least
  predictable interaction during distress.

## C · Editorial
- **Idea:** typography carries the screen: big date, one sentence, a numbered list. The pearl is a small seal.
- **Check-in:** a sentence "Teraz czuję…" with emotion words to tap and a 0–10 scale.
- **Exercise:** a giant countdown numeral with the phase word.
- **Strengths:** calmest, most readable, scales best to Journal and Insights, cheapest to build.
- **Weaknesses:** less memorable, less interactive.

## Recommendation (Maks decides)
A as the base (pearl + one action), C's typography for Journal, Insights and Settings, and B's "drag to target"
only as an optional extra gesture.
