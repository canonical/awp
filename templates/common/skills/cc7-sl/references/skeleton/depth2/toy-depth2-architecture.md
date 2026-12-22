# Toy session service — architectural intent

## 1. Purpose and roles

A peer opens sessions with the service and sends frames over them.

## 2. Data model

A frame is a payload of bytes behind a four-byte header; it arrives with a
claimed length and a checksum. A pass names who asks, what is asked, the
length of the frame and whether its checksum matched. A session is idle
or open, and the service counts the sessions it opened.

## 3. Structure

- C1 — the session table: opens, uses and closes the sessions of a peer.
- C2 — the frame codec: computes the length of a frame and checks a claimed length.
- C3 — the gate: lets a peer pass what it is allowed, for an intact frame.

## 4. Identity and trust model

The peer is untrusted.

- A1 — C3 — the transport: the transport delivers no frame longer than 1500 bytes.

## 5. Lifecycle and state

- C1 — state: a session is idle or open; an open moves an idle session to open and is counted, a close moves an open session back to idle.
- C2 — state: none
- C3 — state: the pass last granted, or none; a pass of an intact frame that is allowed is granted.

## 6. Intended security properties

- P1 — C1 — safety — opened counted: an open session has always been counted by an open.
- P2 — C2 — safety — frame length: a frame is never shorter than its four-byte header.
- P3 — C1 — liveness — closing: an open session is eventually closed.
- P4 — C3 — safety — gate granted: what was last granted was allowed.
