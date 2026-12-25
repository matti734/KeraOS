// SPDX-License-Identifier: GPL-3.0-only
#![cfg_attr(windows, windows_subsystem = "windows")]
mod flash;
mod releases;
#[cfg(unix)]
#[path = "linux.rs"]
mod sys;
#[cfg(windows)]
#[path = "windows.rs"]
mod sys;
use flash::Phase;
use releases::Release;
use slint::{ComponentHandle, ModelRc, SharedString, VecModel};
use std::{path::PathBuf, sync::{atomic::{AtomicBool, Ordering}, Arc, Mutex}, thread, time::{Duration, Instant}};
slint::include_modules!();

#[derive(Clone, Debug, PartialEq)]
pub struct Drive { pub id: String, pub name: String, pub size: u64, pub detail: String }
#[derive(Default)]
struct State { releases: Vec<Release>, drives: Vec<Drive>, local: Option<(PathBuf, u64)>, picked: Option<Drive>, busy: bool }
type S = Arc<Mutex<State>>;

fn gb(n: u64) -> String { if n >= 995_000_000_000 { format!("{:.1} TB", n as f64 / 1e12) } else if n >= 1_000_000_000 { let g = n as f64 / 1e9; if g >= 20.0 { format!("{g:.0} GB") } else { format!("{g:.1} GB") } } else { format!("{} MB", n / 1_000_000) } }
fn model<T: Clone + 'static>(v: Vec<T>) -> ModelRc<T> { ModelRc::new(VecModel::from(v)) }
/// How much the stick has to hold for what is picked now
fn need(s: &State, version: i32) -> u64 { s.local.as_ref().map(|l| l.1).or_else(|| s.releases.get(version as usize).map(|r| r.size)).unwrap_or(0) }

/// Runs on the window's thread only, so the list on screen and the list in memory always match.
fn show_sticks(app: &App, s: &mut State, new: Option<Vec<Drive>>) {
    s.picked = s.drives.get(app.get_stick() as usize).cloned();
    if let Some(d) = new { s.drives = d; }
    let need = need(s, app.get_version());
    let at = s.picked.as_ref().and_then(|p| s.drives.iter().position(|d| d == p));
    app.set_sticks(model(s.drives.iter().map(|d| Stick { name: d.name.as_str().into(), sub: d.detail.as_str().into(), size: gb(d.size).into(), fits: d.size >= need, big: d.size > 260_000_000_000 }).collect()));
    app.set_stick(at.map_or(-1, |i| i as i32));
}
fn load(app: &App, s: &S) {
    app.set_looking(true); app.set_trouble("".into());
    let (weak, s) = (app.as_weak(), s.clone());
    thread::spawn(move || { let got = releases::fetch(); let _ = weak.upgrade_in_event_loop(move |app| {
        app.set_looking(false);
        match got {
            Err(e) => app.set_trouble(e.into()),
            Ok(v) => {
                let mut st = s.lock().unwrap(); let mut head = "";
                app.set_versions(model(v.iter().map(|r| { let h = if r.stable() { "Stable" } else { "Pre-releases" }; let first = h != head; head = h; Version { title: r.title().into(), sub: format!("{}build {} · {}", if r.codename.is_empty() { String::new() } else { format!("{}, ", r.codename) }, r.build, r.date).into(), size: gb(r.size).into(), stable: r.stable(), head: if first { h.into() } else { SharedString::new() } } }).collect()));
                app.set_has_stable(v.iter().any(|r| r.stable()));
                app.set_version(if v.is_empty() { -1 } else { 0 });
                if v.is_empty() { app.set_trouble("There are no KeraOS versions to download yet.".into()); }
                st.releases = v; show_sticks(&app, &mut st, None);
            }
        }
    }); });
}

struct Job { app: slint::Weak<App>, last: Mutex<(i32, i32, Instant, u64)> }
impl Job {
    fn show(&self, step: i32, done: u64, total: u64) {
        let mut l = self.last.lock().unwrap(); let pm = (done as f64 / total.max(1) as f64 * 1000.0) as i32;
        if l.0 != step { *l = (step, -1, Instant::now(), done); }
        if l.1 == pm { return; } l.1 = pm;
        let t = l.2.elapsed().as_secs_f64(); let moved = done.saturating_sub(l.3);
        let left = if t > 4.0 && moved > 0 { let s = (total - done) as f64 / (moved as f64 / t); if s > 90.0 { format!(" · about {:.0} minutes left", (s / 60.0).ceil()) } else if s > 45.0 { " · about a minute left".into() } else { " · less than a minute left".into() } } else { String::new() };
        let note = format!("{} of {}{left}", gb(done), gb(total));
        let _ = self.app.upgrade_in_event_loop(move |a| { a.set_step(step); a.set_part(pm as f32 / 1000.0); a.set_note(note.into()); });
    }
}
fn folder() -> Result<PathBuf, String> { let d = dirs::download_dir().or_else(dirs::home_dir).ok_or("Couldn’t find your Downloads folder.")?.join("KeraOS"); std::fs::create_dir_all(&d).map_err(|e| format!("Couldn’t use your Downloads folder: {e}"))?; Ok(d) }

fn work(job: &Job, rel: Option<Release>, local: Option<PathBuf>, drive: &Drive, stop: &AtomicBool) -> Result<(), String> {
    let (iso, sha) = match (rel, local) {
        (_, Some(p)) => { let h = releases::sha256(&p, stop, |a, b| job.show(1, a, b))?; (p, h) }
        (Some(r), _) => {
            let p = folder()?.join(&r.file);
            let mut again = false;
            loop {
                if std::fs::metadata(&p).map(|m| m.len()).ok() != Some(r.size) { releases::download(&r, &p, stop, |a, b| job.show(0, a, b))?; }
                let h = releases::sha256(&p, stop, |a, b| job.show(1, a, b))?;
                if r.sha256.is_empty() || h == r.sha256 { break (p, h); }
                let _ = std::fs::remove_file(&p); // damaged: get it once more
                if again { return Err("The download arrives damaged every time. Try another internet connection.".into()); }
                again = true;
            }
        }
        _ => return Err("Pick a version first.".into()),
    };
    sys::run(&iso, drive, &sha, stop, |p, a, b| job.show(if p == Phase::Write { 2 } else { 3 }, a, b))
}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    match args.first().map(String::as_str) {
        Some("--write") => std::process::exit(sys::helper(&args[1..])),
        Some("--list") => { match releases::fetch() { Ok(v) => for r in v { println!("{} build {} {} {} {}", r.title(), r.build, r.date, gb(r.size), r.sha256) }, Err(e) => println!("{e}") } for d in sys::drives() { println!("{} {} {} {}", d.id, d.name, gb(d.size), d.detail) } return; }
        _ => {}
    }
    #[cfg(debug_assertions)]
    if args.first().map(String::as_str) == Some("--demo-run") { // ISO, drive, seconds before Stop
        let stop = Arc::new(AtomicBool::new(false)); let (s2, t) = (stop.clone(), args[3].parse::<u64>().unwrap()); thread::spawn(move || { thread::sleep(Duration::from_secs(t)); s2.store(true, Ordering::Relaxed) });
        let d = sys::drives().into_iter().find(|d| d.id == args[2]).expect("not offered"); let mut seen = vec![];
        println!("{:?} {seen:?}", sys::run(std::path::Path::new(&args[1]), &d, "", &stop, |p, _, _| if seen.last() != Some(&p) { seen.push(p) })); return;
    }
    #[cfg(debug_assertions)]
    if let (Some("--demo"), Some(n)) = (args.first().map(String::as_str), args.get(1)) { demo(n.parse().unwrap()); return; }
    let app = App::new().expect("no display");
    let s: S = Default::default(); let stop = Arc::new(AtomicBool::new(false));
    load(&app, &s);
    // sticks come and go by themselves
    { let (weak, s) = (app.as_weak(), s.clone()); thread::spawn(move || loop {
        if !s.lock().unwrap().busy { let d = sys::drives(); let s = s.clone(); if weak.upgrade_in_event_loop(move |a| { let mut st = s.lock().unwrap(); if !st.busy && st.drives != d { show_sticks(&a, &mut st, Some(d)); } }).is_err() { return; } }
        thread::sleep(Duration::from_millis(1500)); }); }
    { let (weak, s) = (app.as_weak(), s.clone()); app.on_refresh(move || if let Some(a) = weak.upgrade() { load(&a, &s) }); }
    { let (weak, s) = (app.as_weak(), s.clone()); app.on_forget_local(move || if let Some(a) = weak.upgrade() { let mut st = s.lock().unwrap(); st.local = None; a.set_local("".into()); show_sticks(&a, &mut st, None); }); }
    { let (weak, s) = (app.as_weak(), s.clone()); app.on_browse(move || { let (weak, s) = (weak.clone(), s.clone()); thread::spawn(move || {
        let Some(p) = rfd::FileDialog::new().set_title("Choose a KeraOS ISO").add_filter("ISO", &["iso"]).pick_file() else { return };
        let size = std::fs::metadata(&p).map(|m| m.len()).unwrap_or(0);
        let _ = weak.upgrade_in_event_loop(move |a| { let mut st = s.lock().unwrap(); a.set_local(p.file_name().unwrap_or_default().to_string_lossy().as_ref().into()); st.local = Some((p, size)); show_sticks(&a, &mut st, None); });
    }); }); }
    { let weak = app.as_weak(); let s = s.clone(); let mut last = -1; let t = Box::leak(Box::new(slint::Timer::default())); t.start(slint::TimerMode::Repeated, Duration::from_millis(150), move || if let Some(a) = weak.upgrade() { // another version may need a bigger stick
        if last != a.get_version() { last = a.get_version(); show_sticks(&a, &mut s.lock().unwrap(), None); } }); }
    { let (weak, s, stop) = (app.as_weak(), s.clone(), stop.clone()); app.on_go(move || { let Some(a) = weak.upgrade() else { return };
        let mut st = s.lock().unwrap(); if st.busy { return; }
        let Some(drive) = st.drives.get(a.get_stick() as usize).cloned() else { return };
        let (rel, local) = (st.releases.get(a.get_version() as usize).cloned(), st.local.clone().map(|l| l.0)); st.busy = true; stop.store(false, Ordering::Relaxed);
        a.set_step(if local.is_some() { 1 } else { 0 }); a.set_part(0.0); a.set_note("Getting ready".into()); a.set_page(2);
        let job = Job { app: weak.clone(), last: Mutex::new((-1, -1, Instant::now(), 0)) }; let (s, stop) = (s.clone(), stop.clone());
        thread::spawn(move || { let r = work(&job, rel, local, &drive, &stop); s.lock().unwrap().busy = false;
            let _ = job.app.upgrade_in_event_loop(move |a| match r { Ok(()) => a.set_page(3), Err(e) if e.is_empty() => { let started = a.get_step() >= 2; if started { a.set_error("You stopped before the stick was finished, so it can’t start a PC. Make it again to use it.".into()); a.set_page(4) } else { a.set_page(0) } } Err(e) => { a.set_error(e.into()); a.set_page(4) } }); });
    }); }
    { let (weak, stop) = (app.as_weak(), stop.clone()); app.on_cancel(move || { stop.store(true, Ordering::Relaxed); if let Some(a) = weak.upgrade() { a.set_note("Stopping…".into()) } }); }
    app.on_quit(|| { let _ = slint::quit_event_loop(); });
    { let (weak, s) = (app.as_weak(), s.clone()); app.window().on_close_requested(move || { if s.lock().unwrap().busy { if let Some(a) = weak.upgrade() { a.set_note("Press Stop before closing.".into()) } slint::CloseRequestResponse::KeepWindowShown } else { slint::CloseRequestResponse::HideWindow } }); }
    app.run().expect("the window closed unexpectedly");
}

/// Shows each page with made-up sticks, to check the look. Debug builds only.
#[cfg(debug_assertions)]
fn demo(n: i32) {
    let a = App::new().unwrap(); a.set_looking(false);
    let v = |t: &str, s: &str, h: &str| Version { title: t.into(), sub: s.into(), size: "1.3 GB".into(), stable: false, head: h.into() };
    if n != 5 { a.set_versions(model(vec![v("KeraOS 2 Alpha", "Horizon, build 3029 · 2026-12-26", "Pre-releases"), v("KeraOS 1.1 Beta", "Phoenix, build 2512 · 2026-12-24", "")])); a.set_version(1);
        a.set_sticks(model(vec![Stick { name: "SanDisk Ultra".into(), sub: "E:".into(), size: "31 GB".into(), fits: true, big: false }, Stick { name: "WD My Passport".into(), sub: "F:".into(), size: "1.0 TB".into(), fits: true, big: true }, Stick { name: "Old stick".into(), sub: "G:".into(), size: "1.0 GB".into(), fits: false, big: false }])); a.set_stick(0); }
    a.set_step(2); a.set_part(0.47); a.set_note("630 MB of 1.3 GB · about 2 minutes left".into()); a.set_error("The stick didn’t keep what was written to it, so it’s probably worn out. Use another stick.".into());
    if std::env::var_os("DARK").is_some() { a.global::<Look>().set_dark(true); } a.set_page(if n == 5 { 0 } else { n }); a.run().unwrap();
}
