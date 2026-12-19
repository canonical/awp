# Toy one-bit component — architectural intent

## 1. Purpose and roles

A component holds one bit; a utility layer serves it.

## 2. Data model

The component holds one bit.

## 3. Structure

- C1 — the utility layer: helpers of the component.
- C3 — the one-bit component: its operations set the bit.

## 4. Identity and trust model

No principal is distinguished.

## 5. Lifecycle and state

- C1 — state: none
- C3 — state: one bit, set at start and by each operation.

## 6. Intended security properties

- P1 — C3 — safety — p1: at most one holder is active at a time.
- P2 — C3 — safety — p2: two copies that agree at one position agree up to it.
- P3 — C3 — safety — p3: an item once recorded is kept by every later holder.
