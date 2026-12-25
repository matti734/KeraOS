// SPDX-License-Identifier: GPL-3.0-only
//! USB drives on Windows. The app runs as administrator, so it opens the drive itself.
use crate::{flash::{flash, Phase}, Drive};
use std::{collections::HashSet, ffi::c_void, fs, mem::size_of, os::windows::{fs::OpenOptionsExt, io::AsRawHandle}, path::Path, ptr::{null, null_mut}, sync::atomic::AtomicBool};
use windows_sys::Win32::{Foundation::*, Storage::FileSystem::*, System::{Ioctl::*, SystemInformation::GetWindowsDirectoryW, IO::DeviceIoControl}};

struct H(HANDLE);
impl Drop for H { fn drop(&mut self) { unsafe { CloseHandle(self.0); } } }
fn w(s: &str) -> Vec<u16> { s.encode_utf16().chain([0]).collect() }
fn open(p: &str, access: u32) -> Option<H> { let h = unsafe { CreateFileW(w(p).as_ptr(), access, FILE_SHARE_READ | FILE_SHARE_WRITE, null(), OPEN_EXISTING, 0, null_mut()) }; (h != INVALID_HANDLE_VALUE).then_some(H(h)) }
fn ctl(h: HANDLE, code: u32, input: &[u8], out: &mut [u64]) -> Option<u32> { let mut n = 0; let r = unsafe { DeviceIoControl(h, code, if input.is_empty() { null() } else { input.as_ptr() as *const c_void }, input.len() as u32, if out.is_empty() { null_mut() } else { out.as_mut_ptr() as *mut c_void }, (out.len() * 8) as u32, &mut n, null_mut()) }; (r != 0).then_some(n) }

/// Numbers of the physical drives a volume lives on
fn disks_of(volume: &str) -> Vec<u32> {
    let Some(h) = open(volume, 0) else { return vec![] }; let mut b = [0u64; 128];
    if ctl(h.0, IOCTL_VOLUME_GET_VOLUME_DISK_EXTENTS, &[], &mut b).is_none() { return vec![]; }
    unsafe { let e = &*(b.as_ptr() as *const VOLUME_DISK_EXTENTS); let max = (b.len() * 8 - 8) / size_of::<DISK_EXTENT>(); std::slice::from_raw_parts(e.Extents.as_ptr(), (e.NumberOfDiskExtents as usize).min(max)).iter().map(|x| x.DiskNumber).collect() }
}
/// Every volume as "\\?\Volume{...}", without the last backslash
fn volumes() -> Vec<String> {
    let mut v = vec![]; let mut b = [0u16; 260];
    unsafe { let h = FindFirstVolumeW(b.as_mut_ptr(), 260); if h == INVALID_HANDLE_VALUE { return v; } loop { let n = b.iter().position(|c| *c == 0).unwrap_or(0); v.push(String::from_utf16_lossy(&b[..n]).trim_end_matches('\\').to_string()); if FindNextVolumeW(h, b.as_mut_ptr(), 260) == 0 { break; } } FindVolumeClose(h); }
    v
}
fn letters() -> Vec<(char, Vec<u32>)> { let m = unsafe { GetLogicalDrives() }; (0..26).filter(|i| m >> i & 1 == 1).map(|i| (b'A' + i as u8) as char).map(|c| (c, disks_of(&format!(r"\\.\{c}:")))).collect() }
/// The drives Windows runs from. None when it can't be told, and then no drive is offered.
fn system() -> Option<HashSet<u32>> { let mut b = [0u16; 260]; let n = unsafe { GetWindowsDirectoryW(b.as_mut_ptr(), 260) } as usize; let c = char::from_u32(*b.get(0)? as u32).filter(|_| n > 0)?; let d = disks_of(&format!(r"\\.\{c}:")); (!d.is_empty()).then(|| d.into_iter().collect()) }
fn describe(n: u32) -> Option<(String, u64)> {
    let h = open(&format!(r"\\.\PhysicalDrive{n}"), 0)?;
    let q = STORAGE_PROPERTY_QUERY { PropertyId: StorageDeviceProperty, QueryType: PropertyStandardQuery, AdditionalParameters: [0] };
    let mut b = [0u64; 256]; let got = ctl(h.0, IOCTL_STORAGE_QUERY_PROPERTY, unsafe { std::slice::from_raw_parts(&q as *const _ as *const u8, size_of::<STORAGE_PROPERTY_QUERY>()) }, &mut b)? as usize;
    let bytes = unsafe { std::slice::from_raw_parts(b.as_ptr() as *const u8, (b.len() * 8).min(got)) };
    let d = unsafe { &*(b.as_ptr() as *const STORAGE_DEVICE_DESCRIPTOR) };
    if ![BusTypeUsb, BusTypeSd, BusTypeMmc].contains(&d.BusType) { return None; }
    if d.BusType != BusTypeUsb && d.RemovableMedia as u8 == 0 { return None; } // built-in eMMC storage
    let text = |o: u32| { let o = o as usize; if o == 0 || o >= bytes.len() { return String::new(); } let s = &bytes[o..]; String::from_utf8_lossy(&s[..s.iter().position(|c| *c == 0).unwrap_or(s.len())]).trim().to_string() };
    let name = format!("{} {}", text(d.VendorIdOffset), text(d.ProductIdOffset)).trim().to_string();
    let mut g = [0u64; 32]; ctl(h.0, IOCTL_DISK_GET_DRIVE_GEOMETRY_EX, &[], &mut g)?;
    let size = unsafe { (*(g.as_ptr() as *const DISK_GEOMETRY_EX)).DiskSize } as u64;
    (size > 0).then(|| (if name.is_empty() { "USB drive".into() } else { name }, size))
}
pub fn drives() -> Vec<Drive> {
    let Some(sys) = system() else { return vec![] }; let l = letters();
    (0..64).filter(|n| !sys.contains(n)).filter_map(|n| { let (name, size) = describe(n)?; let on: Vec<String> = l.iter().filter(|x| x.1.contains(&n)).map(|x| format!("{}:", x.0)).collect(); Some(Drive { id: n.to_string(), name, size, detail: if on.is_empty() { "No drive letter".into() } else { on.join(" ") } }) }).collect()
}
pub fn helper(_: &[String]) -> i32 { 2 }
pub fn run(iso: &Path, d: &Drive, sha: &str, stop: &AtomicBool, progress: impl FnMut(Phase, u64, u64)) -> Result<(), String> {
    let n: u32 = d.id.parse().map_err(|_| "Pick the stick again.")?;
    // checked again here: the stick may have been swapped since it was picked
    if system().is_none_or(|s| s.contains(&n)) || describe(n) != Some((d.name.clone(), d.size)) { return Err("This isn’t the stick you picked. Pick it again.".into()); }
    let busy = "The stick is in use. Close any window or program that has it open, then try again.";
    let mut held = vec![]; // volumes stay locked until the end, so Windows can't touch the stick meanwhile
    for v in volumes() { let on = disks_of(&v); if !on.contains(&n) { continue; }
        if on.len() > 1 { return Err("This drive is part of a bigger volume. Use another stick.".into()); }
        let h = open(&v, GENERIC_READ | GENERIC_WRITE).ok_or(busy)?; let mut ok = false;
        for _ in 0..20 { if ctl(h.0, FSCTL_LOCK_VOLUME, &[], &mut []).is_some() { ok = true; break; } std::thread::sleep(std::time::Duration::from_millis(150)); }
        if !ok || ctl(h.0, FSCTL_DISMOUNT_VOLUME, &[], &mut []).is_none() { return Err(busy.into()); }
        held.push(h); }
    let mut f = fs::File::open(iso).map_err(|e| format!("Couldn’t open the ISO: {e}"))?;
    let mut dev = fs::OpenOptions::new().read(true).write(true).share_mode(FILE_SHARE_READ | FILE_SHARE_WRITE).custom_flags(FILE_FLAG_NO_BUFFERING | FILE_FLAG_WRITE_THROUGH).open(format!(r"\\.\PhysicalDrive{n}")).map_err(|e| format!("Couldn’t open the stick: {e}"))?;
    flash(&mut f, &mut dev, d.size, sha, stop, &|d| { unsafe { FlushFileBuffers(d.as_raw_handle() as HANDLE); } Ok(()) }, &|_| {}, progress)?;
    ctl(dev.as_raw_handle() as HANDLE, IOCTL_DISK_UPDATE_PROPERTIES, &[], &mut []);
    drop(held); Ok(())
}
