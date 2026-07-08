import { invoke } from "@tauri-apps/api/core";

/** Thin typed wrappers over the Rust persistence commands. */

export interface FileEntry {
  name: string;
  path: string;
  modified_ms: number;
}

export interface DocContent {
  content: string;
  mtime_ms: number;
}

export interface SaveResult {
  mtime_ms: number;
  conflict_sidecar: string | null;
}

export interface AppConfig {
  folder: string | null;
  last_doc: string | null;
}

export const store = {
  loadConfig: () => invoke<AppConfig>("load_config"),
  saveConfig: (config: AppConfig) => invoke<void>("save_config", { config }),
  listFolder: (folder: string) => invoke<FileEntry[]>("cmd_list_folder", { folder }),
  loadDoc: (path: string) => invoke<DocContent>("cmd_load_doc", { path }),
  saveDoc: (path: string, content: string, expectedMtimeMs: number | null) =>
    invoke<SaveResult>("cmd_save_doc", { path, content, expectedMtimeMs }),
  createDoc: (folder: string) => invoke<FileEntry>("cmd_create_doc", { folder }),
  statMtime: (path: string) => invoke<number | null>("cmd_stat_mtime", { path }),
  renameDoc: (from: string, to: string) => invoke<number>("cmd_rename_doc", { from, to }),
};

export type Store = typeof store;
