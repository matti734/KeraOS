// SPDX-License-Identifier: GPL-3.0-only
//! Writes an ISO to an opened drive and reads it back.
use crate::releases::hex;
use sha2::{Digest, Sha256};
use std::{alloc, fs::File, io::{Read, Seek, SeekFrom, Write}, sync::atomic::{AtomicBool, Ordering}};

pub const BLOCK: usize = 4 << 20;
/// Memory aligned for unbuffered access to drives.
pub struct Buf(*mut u8);
impl Buf {
    const L: alloc::Layout = match alloc::Layout::from_size_align(BLOCK, 4096) { Ok(l) => l, Err(_) => panic!() };
    pub fn new() -> Self { let p = unsafe { alloc::alloc_zeroed(Self::L) }; if p.is_null() { alloc::handle_alloc_error(Self::L) } Buf(p) }
    pub fn all(&mut self) -> &mut [u8] { unsafe { std::slice::from_raw_parts_mut(self.0, BLOCK) } }
}
impl Drop for Buf { fn drop(&mut self) { unsafe { alloc::dealloc(self.0, Self::L) } } }

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Phase { Write, Verify }

fn fill(f: &mut File, b: &mut [u8]) -> std::io::Result<usize> { let mut n = 0; while n < b.len() { match f.read(&mut b[n..])? { 0 => break, k => n += k } } Ok(n) }
const LOST: &str = "The stick stopped responding while it was being written. Plug it straight into the PC, try another port, or use another stick.";

/// `flush` makes the drive really store everything, and `forget` makes sure the check reads the drive and not memory.
pub fn flash(iso: &mut File, dev: &mut File, dev_size: u64, expected: &str, stop: &AtomicBool, flush: &dyn Fn(&File) -> std::io::Result<()>, forget: &dyn Fn(&File), mut progress: impl FnMut(Phase, u64, u64)) -> Result<(), String> {
    let size = iso.metadata().map_err(|e| e.to_string())?.len();
    if size < 1 << 20 { return Err("This ISO is empty or damaged.".into()); }
    if size > dev_size { return Err("The stick is too small for this version.".into()); }
    let lost = |_: std::io::Error| LOST.to_string();
    let quit = || if stop.load(Ordering::Relaxed) { Err(String::new()) } else { Ok(()) };
    let pad = |n: usize| n.div_ceil(4096) * 4096;
    let mut buf = Buf::new();
    // old partition tables live at both ends of the drive
    let tail = (dev_size / 4096 * 4096).saturating_sub(1 << 20);
    if tail >= size.next_multiple_of(4096) { dev.seek(SeekFrom::Start(tail)).map_err(lost)?; dev.write_all(&buf.all()[..1 << 20]).map_err(lost)?; }
    dev.seek(SeekFrom::Start(0)).map_err(lost)?;
    dev.write_all(&buf.all()[..1 << 20]).map_err(lost)?;
    // the first block goes last, so a half-written stick never looks ready to start
    let mut hash = Sha256::new();
    let mut first = Buf::new();
    let n0 = fill(iso, first.all()).map_err(|e| format!("Couldn’t read the ISO: {e}"))?;
    hash.update(&first.all()[..n0]);
    let mut at = n0 as u64;
    if at < size { dev.seek(SeekFrom::Start(at)).map_err(lost)?; }
    while at < size {
        quit()?;
        let n = fill(iso, buf.all()).map_err(|e| format!("Couldn’t read the ISO: {e}"))?;
        if n == 0 { return Err("The ISO changed while it was being written. Try again.".into()); }
        hash.update(&buf.all()[..n]);
        let m = pad(n); buf.all()[n..m].fill(0);
        dev.write_all(&buf.all()[..m]).map_err(lost)?;
        at += n as u64;
        if at / BLOCK as u64 % 8 == 0 { flush(dev).map_err(lost)?; }
        progress(Phase::Write, at, size);
    }
    let want = hex(&hash.finalize());
    if !expected.is_empty() && want != expected { return Err("The ISO is damaged. Download it again.".into()); }
    let m = pad(n0); first.all()[n0..m].fill(0);
    flush(dev).map_err(lost)?;
    dev.seek(SeekFrom::Start(0)).map_err(lost)?;
    dev.write_all(&first.all()[..m]).map_err(lost)?;
    flush(dev).map_err(lost)?;
    forget(dev);
    // read everything back
    let (mut hash, mut at) = (Sha256::new(), 0u64);
    dev.seek(SeekFrom::Start(0)).map_err(lost)?;
    while at < size {
        quit()?;
        let n = (size - at).min(BLOCK as u64) as usize;
        dev.read_exact(&mut buf.all()[..pad(n)]).map_err(lost)?;
        hash.update(&buf.all()[..n]);
        at += n as u64;
        progress(Phase::Verify, at, size);
    }
    if hex(&hash.finalize()) != want { return Err("The stick didn’t keep what was written to it, so it’s probably worn out. Use another stick.".into()); }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::fs::OpenOptions;
    fn run(iso_len: usize, dev_len: u64, spoil: bool, exp: Option<&str>) -> (Result<(), String>, Vec<u8>, Vec<u8>) {
        let d = std::env::temp_dir().join(format!("kum-{}-{iso_len}-{dev_len}-{spoil}-{}", std::process::id(), exp.is_some())); std::fs::create_dir_all(&d).unwrap();
        let data: Vec<u8> = (0..iso_len).map(|i| (i * 31 + i / 977) as u8).collect();
        std::fs::write(d.join("iso"), &data).unwrap(); std::fs::write(d.join("dev"), vec![0xEEu8; dev_len as usize]).unwrap();
        let o = |n: &str| OpenOptions::new().read(true).write(true).open(d.join(n)).unwrap();
        let sp = d.join("dev");
        let r = flash(&mut o("iso"), &mut o("dev"), dev_len, exp.unwrap_or(""), &AtomicBool::new(false), &|f| f.sync_all(), &|_| if spoil { let mut f = OpenOptions::new().write(true).open(&sp).unwrap(); f.seek(SeekFrom::Start(5_000_000)).unwrap(); f.write_all(&[1, 2, 3, 4]).unwrap(); }, |_, a, b| assert!(a <= b));
        let out = std::fs::read(d.join("dev")).unwrap(); let _ = std::fs::remove_dir_all(&d); (r, data, out)
    }
    #[test] fn writes_exactly() { for n in [(1 << 20) + 2048, BLOCK, BLOCK + 2048, 3 * BLOCK + 5000] { let (r, a, b) = run(n, 32 << 20, false, None); assert_eq!(r, Ok(())); assert!(a[..] == b[..n]); assert!(b[(32 << 20) - (1 << 20)..].iter().all(|x| *x == 0)); } }
    #[test] fn exact_fit() { let (r, a, b) = run(2 * BLOCK, 2 * BLOCK as u64, false, None); assert_eq!(r, Ok(())); assert!(a == b); }
    #[test] fn finds_bad_sticks() { assert!(run(3 * BLOCK, 32 << 20, true, None).0.unwrap_err().contains("another stick")); }
    #[test] fn too_small() { assert!(run(3 * BLOCK, BLOCK as u64, false, None).0.unwrap_err().contains("too small")); }
    #[test] fn wrong_iso() { let (r, _, b) = run(2 * BLOCK, 32 << 20, false, Some("00")); assert!(r.unwrap_err().contains("damaged")); assert!(b[..1 << 20].iter().all(|x| *x == 0)); }
}
