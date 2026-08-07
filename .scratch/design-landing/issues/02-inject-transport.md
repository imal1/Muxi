# 02 — Make the Transport injectable into a Session

**What to build:** Nothing changes for the user. A Session currently constructs its own SSH Transport internally, so any behaviour that depends on the connection — disconnecting, reconnecting, resize delivery, establishment failure — can only be exercised against a real server. Make the Transport something a Session is given rather than something it builds.

This is the single new test seam in the whole design landing. With it, a test double standing in for a Transport can record what it was asked to do and emit events on demand, and the Session behaviour in tickets 07 and 10 becomes verifiable in milliseconds instead of requiring a machine to connect to.

Add the Stage event case to the Transport event type in this ticket so that later tickets have somewhere to report into, even though nothing emits or renders Stages yet.

**Blocked by:** None — can start immediately.

**Status:** ready-for-agent

- [x] A Session accepts its Transport from outside rather than constructing one
- [x] The app behaves exactly as before — connecting, typing, resizing and disconnecting are unchanged
- [x] A test double implementing the Transport protocol exists, recording writes, resizes and disconnects, and able to emit events on demand
- [x] The Transport event type carries a Stage case
- [x] At least one test drives a Session through connect, write and disconnect using the double, with no network involved

## Comments

Implemented in 7d4b321, 210509d, 787ce52, 897a3d3, 95640b4.

`TerminalSession` takes a transport factory — per connection, since a disconnected transport cannot be reused. `MuxiTests/FakeTransport.swift` records writes, resizes and disconnects and emits events on demand.
