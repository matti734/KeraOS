// SPDX-License-Identifier: GPL-3.0-only
//! Finds KeraOS versions on GitHub and downloads them.
use sha2::{Digest, Sha256};
use std::{fs, io::{Read, Seek, SeekFrom, Write}, path::Path, sync::atomic::{AtomicBool, Ordering}, time::Duration};

const API: &str = "https://api.github.com/repos/matti734/KeraOS/releases?per_page=50";

#[derive(Clone, Debug)]
pub struct Release {
    pub version: String,
    pub codename: String,
    pub build: u64,
    pub channel: &'static str,
    pub date: String,
    pub file: String,
    pub url: String,
    pub size: u64,
    pub sha256: String,
}
impl Release {
    pub fn stable(&self) -> bool { self.channel.is_empty() }
    pub fn title(&self) -> String { format!("KeraOS {} {}", self.version, self.channel).trim().to_string() }
}

/// Trusts the built-in list and the PC's own, because a fresh Windows may not have GitHub's certificate yet.
fn agent() -> ureq::Agent {
    static TLS: std::sync::OnceLock<std::sync::Arc<rustls::ClientConfig>> = std::sync::OnceLock::new();
    let tls = TLS.get_or_init(|| {
        let mut roots = rustls::RootCertStore { roots: webpki_roots::TLS_SERVER_ROOTS.to_vec() };
        roots.add_parsable_certificates(rustls_native_certs::load_native_certs().certs);
        let how = std::sync::Arc::new(rustls::crypto::ring::default_provider());
        std::sync::Arc::new(rustls::ClientConfig::builder_with_provider(how).with_safe_default_protocol_versions().expect("TLS").with_root_certificates(roots).with_no_client_auth())
    });
    ureq::AgentBuilder::new().user_agent("KeraOS-USB-Maker").try_proxy_from_env(true).tls_config(tls.clone()).timeout_connect(Duration::from_secs(20)).timeout_read(Duration::from_secs(40)).build()
}

/// "KeraOS-1.1-Phoenix-build2512.iso" -> version, codename, build
fn parse(name: &str) -> Option<(String, String, u64)> {
    let s = name.strip_prefix("KeraOS-")?.strip_suffix(".iso")?;
    let (rest, build) = s.rsplit_once("-build")?;
    let (version, codename) = rest.split_once('-').unwrap_or((rest, ""));
    if version.is_empty() || !version.chars().all(|c| c.is_ascii_digit() || c == '.') { return None; }
    Some((version.into(), codename.replace('-', " "), build.parse().ok()?))
}

fn read(list: &serde_json::Value) -> Vec<Release> {
    let mut out: Vec<Release> = vec![];
    for r in list.as_array().into_iter().flatten() {
        if r["draft"].as_bool() == Some(true) { continue; }
        let words = format!("{} {}", r["tag_name"].as_str().unwrap_or(""), r["name"].as_str().unwrap_or("")).to_lowercase();
        let has = |w: &str| words.split(|c: char| !c.is_ascii_alphabetic()).any(|x| x == w);
        let channel = if has("alpha") { "Alpha" } else if has("beta") { "Beta" } else if has("rc") || words.contains("release candidate") { "Release candidate" } else if r["prerelease"].as_bool() == Some(true) { "Pre-release" } else { "" };
        for a in r["assets"].as_array().into_iter().flatten() {
            let Some(file) = a["name"].as_str() else { continue };
            let Some((version, codename, build)) = parse(file) else { continue };
            let url = a["browser_download_url"].as_str().unwrap_or("");
            if a["state"].as_str() != Some("uploaded") || !url.starts_with("https://github.com/matti734/") || out.iter().any(|x| x.file == file) { continue; }
            out.push(Release {
                version, codename, build, channel, url: url.into(), file: file.into(), size: a["size"].as_u64().unwrap_or(0),
                date: r["published_at"].as_str().unwrap_or("").get(..10).unwrap_or("").into(),
                sha256: a["digest"].as_str().and_then(|d| d.strip_prefix("sha256:")).unwrap_or("").to_lowercase(),
            });
        }
    }
    let key = |r: &Release| (r.version.split('.').map(|x| x.parse::<u64>().unwrap_or(0)).collect::<Vec<_>>(), r.build);
    out.sort_by(|a, b| b.stable().cmp(&a.stable()).then(key(b).cmp(&key(a))));
    out
}

pub fn fetch() -> Result<Vec<Release>, String> {
    match agent().get(API).set("Accept", "application/vnd.github+json").call() {
        Ok(r) => r.into_json::<serde_json::Value>().map(|v| read(&v)).map_err(|_| "GitHub sent something unexpected. Try again in a minute.".into()),
        Err(ureq::Error::Status(403 | 429, _)) => Err("GitHub is asking to slow down. Try again in an hour, or use an ISO you already have.".into()),
        Err(ureq::Error::Status(c, _)) => Err(format!("GitHub answered with error {c}. Try again later.")),
        Err(_) => Err("Couldn’t reach GitHub. Check your internet connection and try again.".into()),
    }
}

fn disk(e: std::io::Error) -> String {
    match e.raw_os_error() { Some(28) if cfg!(unix) => "There isn’t enough free space on this PC for the download.".into(), Some(112) if cfg!(windows) => "There isn’t enough free space on this PC for the download.".into(), _ => format!("Couldn’t save the download: {e}") }
}

/// Downloads to FILE.part and picks up where it stopped. The finished file is checked by the caller.
pub fn download(r: &Release, to: &Path, stop: &AtomicBool, mut progress: impl FnMut(u64, u64)) -> Result<(), String> {
    let part = to.with_file_name(format!("{}.part", r.file));
    let mut f = fs::OpenOptions::new().create(true).truncate(false).read(true).write(true).open(&part).map_err(disk)?;
    let mut have = f.metadata().map_err(disk)?.len();
    if have > r.size { have = 0; }
    let mut tries = 0;
    while have < r.size {
        if stop.load(Ordering::Relaxed) { return Err(String::new()); }
        let mut q = agent().get(&r.url);
        if have > 0 { q = q.set("Range", &format!("bytes={have}-")); }
        if let Ok(res) = q.call() {
            if res.status() != 206 { have = 0; }
            f.set_len(have).map_err(disk)?;
            f.seek(SeekFrom::Start(have)).map_err(disk)?;
            let (mut body, mut buf) = (res.into_reader(), vec![0u8; 256 << 10]);
            loop {
                if stop.load(Ordering::Relaxed) { return Err(String::new()); }
                match body.read(&mut buf) {
                    Ok(0) | Err(_) => break,
                    Ok(n) => { let n = n.min((r.size - have) as usize); f.write_all(&buf[..n]).map_err(disk)?; have += n as u64; tries = 0; progress(have, r.size); if have >= r.size { break; } }
                }
            }
        }
        if have < r.size { tries += 1; if tries > 6 { return Err("The download keeps stopping. Check your internet connection. It carries on from here next time.".into()); } std::thread::sleep(Duration::from_secs(tries)); }
    }
    f.sync_all().map_err(disk)?;
    drop(f);
    let _ = fs::remove_file(to);
    fs::rename(&part, to).map_err(disk)
}

pub fn sha256(p: &Path, stop: &AtomicBool, mut progress: impl FnMut(u64, u64)) -> Result<String, String> {
    let mut f = fs::File::open(p).map_err(|e| format!("Couldn’t open the ISO: {e}"))?;
    let size = f.metadata().map_err(|e| e.to_string())?.len();
    let (mut h, mut buf, mut done) = (Sha256::new(), vec![0u8; 1 << 20], 0);
    loop {
        if stop.load(Ordering::Relaxed) { return Err(String::new()); }
        let n = f.read(&mut buf).map_err(|e| format!("Couldn’t read the ISO: {e}"))?;
        if n == 0 { break; }
        h.update(&buf[..n]); done += n as u64; progress(done, size);
    }
    Ok(hex(&h.finalize()))
}
pub fn hex(b: &[u8]) -> String { b.iter().map(|x| format!("{x:02x}")).collect() }

#[cfg(test)]
mod tests {
    use super::*;
    #[test] fn names() {
        assert_eq!(parse("KeraOS-1.1-Phoenix-build2512.iso"), Some(("1.1".into(), "Phoenix".into(), 2512)));
        assert_eq!(parse("KeraOS-2-Horizon-build3029.iso"), Some(("2".into(), "Horizon".into(), 3029)));
        assert_eq!(parse("KeraOS-build2512-part1.bin"), None);
        assert_eq!(parse("other.iso"), None);
    }
    #[test] fn channels_and_order() {
        let rel = |tag: &str, pre: bool, file: &str| serde_json::json!({"tag_name": tag, "name": "", "draft": false, "prerelease": pre, "published_at": "2026-12-24T18:16:00Z", "assets": [{"name": file, "state": "uploaded", "size": 5, "browser_download_url": format!("https://github.com/matti734/KeraOS/releases/download/{tag}/{file}"), "digest": "sha256:AB"}]});
        let v = read(&serde_json::json!([rel("v3.0-alpha", true, "KeraOS-3.0-X-build9.iso"), rel("BETA", true, "KeraOS-1.1-Phoenix-build2512.iso"), rel("v2.0", false, "KeraOS-2.0-Horizon-build4000.iso"), rel("v2.10", false, "KeraOS-2.10-Horizon-build5000.iso")]));
        assert_eq!(v.iter().map(|r| r.title()).collect::<Vec<_>>(), ["KeraOS 2.10", "KeraOS 2.0", "KeraOS 3.0 Alpha", "KeraOS 1.1 Beta"]);
        assert_eq!(v[0].sha256, "ab");
    }
    /// Needs internet: cargo test -- --ignored
    #[test] #[ignore] fn stops_and_resumes() {
        let r = fetch().unwrap().remove(0); let to = std::env::temp_dir().join("kum-download.iso"); let part = std::env::temp_dir().join(format!("{}.part", r.file)); let _ = fs::remove_file(&part);
        let stop = AtomicBool::new(false);
        assert_eq!(download(&r, &to, &stop, |a, _| if a > 50_000_000 { stop.store(true, Ordering::Relaxed) }), Err(String::new()));
        let had = fs::metadata(&part).unwrap().len(); assert!(had > 50_000_000 && had < r.size);
        let (stop, mut first) = (AtomicBool::new(false), 0);
        download(&r, &to, &stop, |a, _| if first == 0 { first = a }).unwrap(); assert!(first >= had, "started again from the beginning");
        assert_eq!(sha256(&to, &stop, |_, _| {}).unwrap(), r.sha256); let _ = fs::remove_file(&to);
    }
}
