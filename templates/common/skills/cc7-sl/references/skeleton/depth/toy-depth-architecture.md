# Toy session service — architectural intent

## 1. Purpose and roles

A peer opens sessions with the service and sends frames over them.

## 2. Data model

A frame is a payload of bytes behind a four-byte header. A session is idle
or open, and the service counts the sessions it opened.

## 3. Structure

- C1 — the session table: opens, uses and closes the sessions of a peer.
- C2 — the frame codec: computes the length of a frame.

## 4. Identity and trust model

The peer is untrusted.

## 5. Lifecycle and state

- C1 — state: a session is idle or open; an open moves an idle session to open and is counted, a close moves an open session back to idle.
- C2 — state: none

## 6. Intended security properties

- P1 — C1 — safety — opened counted: an open session has always been counted by an open.
- P2 — C2 — safety — frame length: a frame is never shorter than its four-byte header.
- P3 — C1 — liveness — closing: an open session is eventually closed.
