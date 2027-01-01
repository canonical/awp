// X1 (`design/creusot-logging-spec-4.md` §6.4; FI-1 of `design/rust-cc-spike/sudo-rs-found-issues.md`): sudo-rs
// `src/log/syslog.rs` at e4cfa9cf up to its `#[cfg(test)]`, verbatim from line 10 of this file (its `use crate::log::{Level, Log};` line blanked: both are defined above), with syslog(3) and the
// libc constants stubbed (lines 5-9) and a `main`. Build: `rustc --edition 2024 -O main.rs -o sx`. Run: `./sx user <n>`
// (match_user's message with an n-byte ASCII name), `./sx nul 0`. Line L here is line L-9 of syslog.rs.
use std::sync::atomic::{AtomicUsize, Ordering}; static COMMITS: AtomicUsize = AtomicUsize::new(0);
mod libc { pub const LOG_AUTH: i32 = 32; pub const LOG_ERR: i32 = 3; pub const LOG_WARNING: i32 = 4; pub const LOG_INFO: i32 = 6; pub const LOG_DEBUG: i32 = 7; }
mod system { use std::ffi::{CStr, c_int}; pub fn syslog(_p: c_int, _f: c_int, m: &CStr) { super::COMMITS.fetch_add(1, super::Ordering::SeqCst); let _ = m; } }
#[derive(Clone, Copy)] pub enum Level { Error, Warn, Info, Debug }
pub trait Log { fn log(&self, level: Level, args: &dyn std::fmt::Display); }
use core::fmt::{self, Write};
use std::ffi::c_int;



pub struct Syslog;

mod internal {
    use crate::system::syslog;
    use std::ffi::{CStr, c_int};

    const DOTDOTDOT_START: &[u8] = b"[...] ";
    const DOTDOTDOT_END: &[u8] = b" [...]";

    const MAX_MSG_LEN: usize = 960;
    const NULL_BYTE_LEN: usize = 1; // for C string compatibility
    const BUFSZ: usize = MAX_MSG_LEN + DOTDOTDOT_END.len() + NULL_BYTE_LEN;

    pub struct SysLogMessageWriter {
        buffer: [u8; BUFSZ],
        cursor: usize,
        facility: c_int,
        priority: c_int,
    }

    // - whenever a SysLogMessageWriter has been constructed, a syslog message WILL be created
    // for one specific event; this struct functions as a low-level interface for that message
    // - the caller of the pub functions will have to take care never to `append` more bytes than
    // are `available`, or a panic will occur.
    // - the impl guarantees that after `line_break()`, there will be enough room available for at
    // least a single UTF8 character sequence (which is true since MAX_MSG_LEN >= 10)
    impl SysLogMessageWriter {
        pub fn new(priority: c_int, facility: c_int) -> Self {
            Self {
                buffer: [0; BUFSZ],
                cursor: 0,
                priority,
                facility,
            }
        }

        pub fn append(&mut self, bytes: &[u8]) {
            let num_bytes = bytes.len();
            self.buffer[self.cursor..self.cursor + num_bytes].copy_from_slice(bytes);
            self.cursor += num_bytes;
        }

        pub fn line_break(&mut self) {
            self.append(DOTDOTDOT_END);
            self.commit_to_syslog();
            self.append(DOTDOTDOT_START);
        }

        fn commit_to_syslog(&mut self) {
            self.append(&[0]);
            let message = CStr::from_bytes_with_nul(&self.buffer[..self.cursor]).unwrap();
            syslog(self.priority, self.facility, message);
            self.cursor = 0;
        }

        pub fn available(&self) -> usize {
            MAX_MSG_LEN - self.cursor
        }
    }

    impl Drop for SysLogMessageWriter {
        fn drop(&mut self) {
            self.commit_to_syslog();
        }
    }
}

use internal::SysLogMessageWriter;

/// `floor_char_boundary` is currently unstable in Rust
fn floor_char_boundary(data: &str, mut index: usize) -> usize {
    if index >= data.len() {
        return data.len();
    }
    while !data.is_char_boundary(index) {
        index -= 1;
    }

    index
}

/// This function REQUIRES that `message` is larger than `max_size` (or a panic will occur).
/// This function WILL return a non-zero result if `max_size` is large enough to fit
/// at least the first character of `message`.
fn suggested_break(message: &str, max_size: usize) -> usize {
    // method A: try to split the message in two non-empty parts on an ASCII white space character
    // method B: split on the utf8 character boundary that consumes the most data
    if let Some(pos) = message.as_bytes()[1..max_size]
        .iter()
        .rposition(|c| c.is_ascii_whitespace())
    {
        // since pos+1 contains ASCII whitespace, it acts as a valid utf8 boundary as well
        pos + 1
    } else {
        floor_char_boundary(message, max_size)
    }
}

impl Write for SysLogMessageWriter {
    fn write_str(&mut self, mut message: &str) -> fmt::Result {
        while message.len() > self.available() {
            let truncate_boundary = suggested_break(message, self.available());

            let left = &message[..truncate_boundary];
            let right = &message[truncate_boundary..];

            self.append(left.as_bytes());
            self.line_break();

            // This loop while terminate, since either of the following is true:
            //  1. truncate_boundary is strictly positive:
            //     message.len() has strictly decreased, and self.available() has not decreased
            //  2. truncate_boundary is zero:
            //     message.len() has remained unchanged, but self.available() has strictly increased;
            //     this latter is true since, for truncate_boundary to be 0, self.available() must
            //     have been not large enough to fit a single UTF8 character
            message = right;
        }

        self.append(message.as_bytes());

        Ok(())
    }
}

const FACILITY: c_int = libc::LOG_AUTH;

impl Log for Syslog {
    fn log(&self, level: Level, args: &dyn fmt::Display) {
        let priority = match level {
            Level::Error => libc::LOG_ERR,
            Level::Warn => libc::LOG_WARNING,
            Level::Info => libc::LOG_INFO,
            Level::Debug => libc::LOG_DEBUG,
        };

        let mut writer = SysLogMessageWriter::new(priority, FACILITY);
        let _ = write!(writer, "{args}");
    }
}

fn main() {
    let which = std::env::args().nth(1).unwrap();
    let n: usize = std::env::args().nth(2).unwrap().parse().unwrap();
    let name = "a".repeat(n);
    match which.as_str() {
        // match_user's message (src/sudoers/mod.rs:639), a name of n bytes
        "user" => Syslog.log(Level::Warn, &format_args!("warning: non-unix group {name} was ignored")),
        "nul" => Syslog.log(Level::Warn, &format_args!("x{}y", "\0")),
        _ => {}
    }
    println!("ok n={n} commits={}", COMMITS.load(Ordering::SeqCst));
}
