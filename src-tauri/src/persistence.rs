//! Persistence layer (design doc "Persistence discipline"):
//!
//!   buffer ──debounced──▶ write_doc(path, content, expected_mtime)
//!                              │
//!                mtime match?──┤
//!                   yes        └─ no (edited elsewhere while dirty)
//!                    │              │
//!            tmp file + rename      ├─ disk version → name.conflict.md
//!            (old-or-new, never     └─ then atomic write of the buffer
//!             a truncated draft)
//!
//! Pure fs functions live here (cargo-testable); thin #[tauri::command]
//! wrappers at the bottom.

use serde::{Deserialize, Serialize};
use std::fs;
use std::path::{Path, PathBuf};
use std::time::UNIX_EPOCH;

#[derive(Serialize, Deserialize, Debug, Clone)]
pub struct FileEntry {
    pub name: String,
    pub path: String,
    pub modified_ms: f64,
}

#[derive(Serialize, Debug)]
pub struct DocContent {
    pub content: String,
    pub mtime_ms: f64,
}

#[derive(Serialize, Debug, PartialEq)]
pub struct SaveResult {
    pub mtime_ms: f64,
    /// Set when the on-disk file changed while the buffer was dirty; the
    /// disk version was preserved at this path before the buffer won.
    pub conflict_sidecar: Option<String>,
}

fn mtime_ms(path: &Path) -> Result<f64, String> {
    let meta = fs::metadata(path).map_err(|e| e.to_string())?;
    let mtime = meta.modified().map_err(|e| e.to_string())?;
    Ok(mtime
        .duration_since(UNIX_EPOCH)
        .map_err(|e| e.to_string())?
        .as_millis() as f64)
}

/// Atomic write: temp file in the same directory, then rename over the
/// target. A crash mid-write leaves old-or-new, never a truncated draft.
fn atomic_write(path: &Path, content: &str) -> Result<(), String> {
    let dir = path.parent().ok_or("path has no parent directory")?;
    let tmp = dir.join(format!(
        ".{}.tmp-{}",
        path.file_name().and_then(|n| n.to_str()).unwrap_or("doc"),
        std::process::id()
    ));
    fs::write(&tmp, content).map_err(|e| format!("temp write failed: {e}"))?;
    fs::rename(&tmp, path).map_err(|e| {
        let _ = fs::remove_file(&tmp);
        format!("rename failed: {e}")
    })
}

fn sidecar_path(path: &Path) -> PathBuf {
    let stem = path.file_stem().and_then(|s| s.to_str()).unwrap_or("doc");
    path.with_file_name(format!("{stem}.conflict.md"))
}

pub fn save_doc(path: &Path, content: &str, expected_mtime_ms: Option<f64>) -> Result<SaveResult, String> {
    let mut conflict_sidecar = None;

    // Conflict check: disk changed since we loaded/last saved → preserve the
    // disk version in a sidecar before the buffer overwrites it. Sub-ms
    // tolerance because filesystems round mtimes.
    if let (Some(expected), Ok(actual)) = (expected_mtime_ms, mtime_ms(path)) {
        if (actual - expected).abs() > 1.0 {
            let disk = fs::read_to_string(path).map_err(|e| e.to_string())?;
            let sidecar = sidecar_path(path);
            atomic_write(&sidecar, &disk)?;
            conflict_sidecar = Some(sidecar.to_string_lossy().into_owned());
        }
    }

    atomic_write(path, content)?;
    Ok(SaveResult { mtime_ms: mtime_ms(path)?, conflict_sidecar })
}

pub fn load_doc(path: &Path) -> Result<DocContent, String> {
    Ok(DocContent {
        content: fs::read_to_string(path).map_err(|e| e.to_string())?,
        mtime_ms: mtime_ms(path)?,
    })
}

/// .md files in the folder, newest first. Sidecars and hidden files listed
/// like any other .md — the user's files are the user's files.
pub fn list_folder(folder: &Path) -> Result<Vec<FileEntry>, String> {
    let mut entries: Vec<FileEntry> = fs::read_dir(folder)
        .map_err(|e| e.to_string())?
        .filter_map(|e| e.ok())
        .filter(|e| {
            e.path().extension().and_then(|x| x.to_str()) == Some("md")
                && !e.file_name().to_string_lossy().starts_with('.')
        })
        .filter_map(|e| {
            let path = e.path();
            Some(FileEntry {
                name: path.file_name()?.to_str()?.to_string(),
                modified_ms: mtime_ms(&path).ok()?,
                path: path.to_str()?.to_string(),
            })
        })
        .collect();
    entries.sort_by(|a, b| b.modified_ms.partial_cmp(&a.modified_ms).unwrap());
    Ok(entries)
}

/// ⌘N: untitled.md, untitled-2.md, … — never overwrites.
pub fn create_doc(folder: &Path) -> Result<FileEntry, String> {
    let mut candidate = folder.join("untitled.md");
    let mut n = 1;
    while candidate.exists() {
        n += 1;
        candidate = folder.join(format!("untitled-{n}.md"));
    }
    atomic_write(&candidate, "")?;
    Ok(FileEntry {
        name: candidate.file_name().unwrap().to_string_lossy().into_owned(),
        modified_ms: mtime_ms(&candidate)?,
        path: candidate.to_string_lossy().into_owned(),
    })
}

/// Rename/move a doc (naming an untitled file). Refuses to clobber a
/// different existing file so a name collision never eats content.
pub fn rename_doc(from: &Path, to: &Path) -> Result<f64, String> {
    if from != to && to.exists() {
        return Err(format!("{} already exists", to.display()));
    }
    fs::rename(from, to).map_err(|e| format!("rename failed: {e}"))?;
    mtime_ms(to)
}

// ---- tauri commands (thin wrappers) ----

#[derive(Serialize, Deserialize, Default, Debug)]
pub struct AppConfig {
    pub folder: Option<String>,
    pub last_doc: Option<String>,
}

fn config_path(app: &tauri::AppHandle) -> Result<PathBuf, String> {
    use tauri::Manager;
    let dir = app.path().app_config_dir().map_err(|e| e.to_string())?;
    fs::create_dir_all(&dir).map_err(|e| e.to_string())?;
    Ok(dir.join("kunkad.json"))
}

#[tauri::command]
pub fn load_config(app: tauri::AppHandle) -> Result<AppConfig, String> {
    let path = config_path(&app)?;
    match fs::read_to_string(&path) {
        Ok(text) => serde_json::from_str(&text).map_err(|e| e.to_string()),
        Err(_) => Ok(AppConfig::default()),
    }
}

#[tauri::command]
pub fn save_config(app: tauri::AppHandle, config: AppConfig) -> Result<(), String> {
    let path = config_path(&app)?;
    atomic_write(&path, &serde_json::to_string_pretty(&config).map_err(|e| e.to_string())?)
}

#[tauri::command]
pub fn cmd_list_folder(folder: String) -> Result<Vec<FileEntry>, String> {
    list_folder(Path::new(&folder))
}

#[tauri::command]
pub fn cmd_load_doc(path: String) -> Result<DocContent, String> {
    load_doc(Path::new(&path))
}

#[tauri::command]
pub fn cmd_save_doc(
    path: String,
    content: String,
    expected_mtime_ms: Option<f64>,
) -> Result<SaveResult, String> {
    save_doc(Path::new(&path), &content, expected_mtime_ms)
}

#[tauri::command]
pub fn cmd_create_doc(folder: String) -> Result<FileEntry, String> {
    create_doc(Path::new(&folder))
}

#[tauri::command]
pub fn cmd_stat_mtime(path: String) -> Option<f64> {
    mtime_ms(Path::new(&path)).ok()
}

#[tauri::command]
pub fn cmd_rename_doc(from: String, to: String) -> Result<f64, String> {
    rename_doc(Path::new(&from), Path::new(&to))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn atomic_write_creates_and_replaces() {
        let dir = tempfile::tempdir().unwrap();
        let p = dir.path().join("a.md");
        atomic_write(&p, "one").unwrap();
        assert_eq!(fs::read_to_string(&p).unwrap(), "one");
        atomic_write(&p, "two").unwrap();
        assert_eq!(fs::read_to_string(&p).unwrap(), "two");
        // no temp litter
        assert_eq!(fs::read_dir(dir.path()).unwrap().count(), 1);
    }

    #[test]
    fn save_without_conflict_returns_fresh_mtime() {
        let dir = tempfile::tempdir().unwrap();
        let p = dir.path().join("a.md");
        let r = save_doc(&p, "hello", None).unwrap();
        assert!(r.conflict_sidecar.is_none());
        assert_eq!(fs::read_to_string(&p).unwrap(), "hello");
        // saving again with the returned mtime is conflict-free
        let r2 = save_doc(&p, "hello again", Some(r.mtime_ms)).unwrap();
        assert!(r2.conflict_sidecar.is_none());
    }

    #[test]
    fn external_edit_while_dirty_goes_to_sidecar_buffer_wins() {
        let dir = tempfile::tempdir().unwrap();
        let p = dir.path().join("draft.md");
        let r = save_doc(&p, "mine v1", None).unwrap();

        // External edit lands (force a different mtime).
        fs::write(&p, "external edit").unwrap();
        let bumped = std::time::SystemTime::now() + std::time::Duration::from_secs(5);
        let f = fs::File::options().write(true).open(&p).unwrap();
        f.set_modified(bumped).unwrap();
        drop(f);

        let r2 = save_doc(&p, "mine v2", Some(r.mtime_ms)).unwrap();
        let sidecar = r2.conflict_sidecar.expect("conflict must produce a sidecar");
        assert!(sidecar.ends_with("draft.conflict.md"));
        assert_eq!(fs::read_to_string(&sidecar).unwrap(), "external edit");
        assert_eq!(fs::read_to_string(&p).unwrap(), "mine v2");
    }

    #[test]
    fn list_folder_returns_md_newest_first_and_skips_hidden() {
        let dir = tempfile::tempdir().unwrap();
        fs::write(dir.path().join("old.md"), "x").unwrap();
        fs::write(dir.path().join("skip.txt"), "x").unwrap();
        fs::write(dir.path().join(".hidden.md"), "x").unwrap();
        let newer = dir.path().join("new.md");
        fs::write(&newer, "x").unwrap();
        let f = fs::File::options().write(true).open(&newer).unwrap();
        f.set_modified(std::time::SystemTime::now() + std::time::Duration::from_secs(5)).unwrap();
        drop(f);

        let list = list_folder(dir.path()).unwrap();
        assert_eq!(
            list.iter().map(|e| e.name.as_str()).collect::<Vec<_>>(),
            vec!["new.md", "old.md"]
        );
    }

    #[test]
    fn rename_moves_content_and_refuses_to_clobber() {
        let dir = tempfile::tempdir().unwrap();
        let from = dir.path().join("untitled.md");
        let to = dir.path().join("essay.md");
        fs::write(&from, "my words").unwrap();

        rename_doc(&from, &to).unwrap();
        assert!(!from.exists());
        assert_eq!(fs::read_to_string(&to).unwrap(), "my words");

        // Renaming onto an existing different file is refused.
        let other = dir.path().join("taken.md");
        fs::write(&other, "theirs").unwrap();
        assert!(rename_doc(&to, &other).is_err());
        assert_eq!(fs::read_to_string(&other).unwrap(), "theirs");
    }

    #[test]
    fn create_doc_never_overwrites() {
        let dir = tempfile::tempdir().unwrap();
        let a = create_doc(dir.path()).unwrap();
        let b = create_doc(dir.path()).unwrap();
        assert_eq!(a.name, "untitled.md");
        assert_eq!(b.name, "untitled-2.md");
    }
}
