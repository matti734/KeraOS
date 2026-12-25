// SPDX-License-Identifier: GPL-3.0-only
//! USB drives on Linux. The window runs as the user; only the part that writes runs as root, through pkexec.
use crate::{flash::{flash, Phase}, Drive};
use std::{collections::HashSet, fs, io::{BufRead, BufReader, Read, Write}, os::{fd::AsRawFd, unix::{fs::{FileTypeExt, OpenOptionsExt}, process::ExitStatusExt}}, path::Path, process::{Command, Stdio}, sync::{atomic::{AtomicBool, Ordering}, Arc}};

fn rd(p: String) -> String { fs::read_to_string(p).unwrap_or_default().trim().to_string() }
fn unescape(s: &str) -> String { let mut o = vec![]; let b = s.as_bytes(); let mut i = 0; while i < b.len() { if b[i] == b'\\' && i + 3 < b.len() { if let Ok(n) = u8::from_str_radix(&s[i + 1..i + 4], 8) { o.push(n); i += 4; continue; } } o.push(b[i]); i += 1; } String::from_utf8_lossy(&o).into_owned() }
/// The drive's own node and its partitions, by kernel name
fn parts(name: &str) -> HashSet<String> { let mut s = HashSet::from([name.to_string()]); for e in fs::read_dir(format!("/sys/block/{name}")).into_iter().flatten().flatten() { let n = e.file_name().to_string_lossy().into_owned(); if e.path().join("partition").exists() { s.insert(n); } } s }
fn mounts(name: &str) -> Vec<String> {
    let mine = parts(name);
    rd("/proc/self/mounts".into()).lines().filter_map(|l| { let mut w = l.split(' '); let (d, p) = (w.next()?, w.next()?); let real = fs::canonicalize(unescape(d)).ok()?; let n = real.strip_prefix("/dev").ok()?.to_string_lossy().into_owned(); mine.contains(&n).then(|| unescape(p)) }).collect()
}
fn safe(name: &str) -> bool {
    if !name.chars().all(|c| c.is_ascii_alphanumeric()) || name.is_empty() { return false; }
    let Ok(real) = fs::canonicalize(format!("/sys/block/{name}")) else { return false };
    if !real.to_string_lossy().contains("/usb") || rd(format!("/sys/block/{name}/ro")) == "1" { return false; }
    // in use by the running system, swap, or a RAID, LVM or encrypted volume
    if mounts(name).iter().any(|m| !(m.starts_with("/media/") || m.starts_with("/run/media/") || m.starts_with("/mnt"))) { return false; }
    let mine = parts(name);
    if rd("/proc/swaps".into()).lines().any(|l| l.split_whitespace().next().and_then(|d| d.strip_prefix("/dev/")).is_some_and(|d| mine.contains(d))) { return false; }
    !mine.iter().any(|p| { let d = if p == name { format!("/sys/block/{name}/holders") } else { format!("/sys/block/{name}/{p}/holders") }; fs::read_dir(d).is_ok_and(|mut x| x.next().is_some()) })
}
pub fn drives() -> Vec<Drive> {
    let mut v: Vec<Drive> = fs::read_dir("/sys/block").into_iter().flatten().flatten().filter_map(|e| {
        let n = e.file_name().to_string_lossy().into_owned();
        if !(n.starts_with("sd") || n.starts_with("mmcblk")) || !safe(&n) { return None; }
        let size = rd(format!("/sys/block/{n}/size")).parse::<u64>().ok()? * 512;
        if size == 0 { return None; }
        let name = format!("{} {}", rd(format!("/sys/block/{n}/device/vendor")), rd(format!("/sys/block/{n}/device/model"))).trim().to_string();
        Some(Drive { id: format!("/dev/{n}"), name: if name.is_empty() { "USB drive".into() } else { name }, size, detail: format!("/dev/{n}") })
    }).collect();
    v.sort_by(|a, b| a.id.cmp(&b.id)); v
}

const BLKFLSBUF: libc::c_ulong = 0x1261;
const BLKRRPART: libc::c_ulong = 0x125F;
fn write(iso: &str, id: &str, size: u64, sha: &str, stop: &AtomicBool, progress: impl FnMut(Phase, u64, u64)) -> Result<(), String> {
    let name = id.strip_prefix("/dev/").unwrap_or("");
    let meta = fs::symlink_metadata(id).map_err(|_| "The stick isn’t there any more. Plug it in again.")?;
    // checked again here: the stick may have been swapped since it was picked
    if !meta.file_type().is_block_device() || !safe(name) || rd(format!("/sys/block/{name}/size")).parse::<u64>().unwrap_or(0) * 512 != size { return Err("This isn’t the stick you picked. Pick it again.".into()); }
    let busy = "The stick is in use. Close any window or program that has it open, then try again.";
    for m in mounts(name).iter().rev() { let c = std::ffi::CString::new(m.as_str()).map_err(|e| e.to_string())?; if unsafe { libc::umount2(c.as_ptr(), 0) } != 0 { return Err(busy.into()); } }
    let mut f = fs::File::open(iso).map_err(|e| format!("Couldn’t open the ISO: {e}"))?;
    let mut d = fs::OpenOptions::new().read(true).write(true).custom_flags(libc::O_EXCL).open(id).map_err(|e| if e.raw_os_error() == Some(libc::EBUSY) { busy.to_string() } else { format!("Couldn’t open the stick: {e}") })?;
    flash(&mut f, &mut d, size, sha, stop, &|d| d.sync_data(), &|d| unsafe { libc::ioctl(d.as_raw_fd(), BLKFLSBUF as _, 0); libc::posix_fadvise(d.as_raw_fd(), 0, 0, libc::POSIX_FADV_DONTNEED); }, progress)?;
    unsafe { libc::ioctl(d.as_raw_fd(), BLKRRPART as _, 0); }
    Ok(())
}
/// The root half: writes, and reports on standard output. Stops when the window closes its end.
pub fn helper(a: &[String]) -> i32 {
    let [iso, id, size, sha] = a else { return 2 };
    if unsafe { libc::geteuid() } != 0 || !(sha == "-" || (sha.len() == 64 && sha.chars().all(|c| c.is_ascii_hexdigit()))) || !Path::new(iso).is_absolute() { return 2; }
    let stop = Arc::new(AtomicBool::new(false)); let s2 = stop.clone();
    std::thread::spawn(move || { let mut b = [0u8; 16]; while matches!(std::io::stdin().read(&mut b), Ok(n) if n > 0) {} s2.store(true, Ordering::Relaxed); });
    let say = |s: String| { let mut o = std::io::stdout(); let _ = writeln!(o, "{s}"); let _ = o.flush(); };
    let mut last = 0;
    match write(iso, id, size.parse().unwrap_or(0), if sha == "-" { "" } else { sha }, &stop, |p, a, b| { let k = a * 500 / b; if k != last { last = k; say(format!("{} {a} {b}", if p == Phase::Write { "W" } else { "V" })); } }) { Ok(()) => { say("OK".into()); 0 } Err(e) => { say(format!("E {e}")); 1 } }
}
pub fn run(iso: &Path, d: &Drive, sha: &str, stop: &AtomicBool, mut progress: impl FnMut(Phase, u64, u64)) -> Result<(), String> {
    let me = std::env::current_exe().map_err(|e| e.to_string())?;
    let args = ["--write".to_string(), iso.to_string_lossy().into_owned(), d.id.clone(), d.size.to_string(), if sha.is_empty() { "-".into() } else { sha.into() }];
    let mut c = if unsafe { libc::geteuid() } == 0 { Command::new(&me) } else { let mut c = Command::new("pkexec"); c.arg(&me); c };
    let mut k = c.args(args).stdin(Stdio::piped()).stdout(Stdio::piped()).stderr(Stdio::null()).spawn().map_err(|_| "Your system can’t ask for the admin password (pkexec is missing). Install “polkit”, or start this app with sudo.")?;
    let mut input = k.stdin.take(); let out = k.stdout.take().ok_or("no output")?;
    let (tx, rx) = std::sync::mpsc::channel(); std::thread::spawn(move || for l in BufReader::new(out).lines().map_while(Result::ok) { if tx.send(l).is_err() { break; } });
    let (mut ok, mut err) = (false, None);
    loop {
        if stop.load(Ordering::Relaxed) { input = None; }
        match rx.recv_timeout(std::time::Duration::from_millis(200)) {
            Ok(l) => { let w: Vec<&str> = l.splitn(2, ' ').collect(); match w[0] { "OK" => ok = true, "E" => err = Some(w.get(1).unwrap_or(&"").to_string()), "W" | "V" => { let n: Vec<u64> = w.get(1).unwrap_or(&"").split(' ').filter_map(|x| x.parse().ok()).collect(); if n.len() == 2 { progress(if w[0] == "W" { Phase::Write } else { Phase::Verify }, n[0], n[1]); } } _ => {} } }
            Err(std::sync::mpsc::RecvTimeoutError::Timeout) => {}
            Err(_) => break,
        }
    }
    drop(input); let st = k.wait().map_err(|e| e.to_string())?;
    if ok { return Ok(()); }
    if let Some(e) = err { return Err(e); }
    Err(match st.code() { Some(126 | 127) => "The admin password is needed to write a stick. Nothing was changed.".into(), _ if st.signal().is_some() => "Writing stopped unexpectedly. Try again.".into(), _ => "Writing couldn’t start. Try again.".to_string() })
}
