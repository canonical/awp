# Toy checksum service — architectural intent

## 1. Purpose and roles

The service sits between an untrusted peer that sends framed messages and an
application that consumes their payloads.

## 2. Data model

A frame is a payload of bytes with a declared length and a CRC32 checksum.

## 3. Structure

One component checks frames; the application only sees frames it accepted.

## 4. Identity and trust model

The peer is untrusted. The checksum detects accidental corruption only; it
is not an authenticator.

## 5. Lifecycle and state

The service keeps no state between frames.

## 6. Intended security properties

No frame whose checksum does not match is delivered, and a frame longer than
the buffer is rejected whole.
