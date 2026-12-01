//! Rust host for the Advent of Code Roc platform.
//!
//! Provides memory management plus the hosted effects declared in
//! `platform/Host.roc`: stdout/stderr, environment variables, UTF-8 file
//! reads/writes, and HTTPS GET / form POST for adventofcode.com.

use std::ffi::{c_char, c_void, CStr};
use std::io::{self, Write};
use std::mem::ManuallyDrop;
use std::path::Path;

mod roc_platform_abi;

use crate::roc_platform_abi::{
    make_roc_host, roc_main, DefaultAllocators, DefaultHandlers, FileErrOrFileNotFound,
    FileErrOrFileNotFoundPayload, FileErrOrFileNotFoundTag, HostEnvVarResult,
    HostEnvVarResultPayload, HostEnvVarResultTag, HostFileReadUtf8Result,
    HostFileReadUtf8ResultPayload, HostFileReadUtf8ResultTag, HostFileWriteUtf8Result,
    HostFileWriteUtf8ResultPayload, HostFileWriteUtf8ResultTag, HostHttpGetResult,
    HostHttpGetResultPayload, HostHttpGetResultTag, HostStderrLineResult,
    HostStderrLineResultPayload, HostStderrLineResultTag, HostStdoutLineResult,
    HostStdoutLineResultPayload, HostStdoutLineResultTag, RocHost, RocList, RocStr,
};

static mut ROC_HOST: *mut RocHost = core::ptr::null_mut();

fn set_roc_host(roc_host: *mut RocHost) {
    unsafe {
        ROC_HOST = roc_host;
    }
}

fn roc_host_ptr() -> *mut RocHost {
    unsafe {
        if ROC_HOST.is_null() {
            eprintln!("roc host error: RocHost not initialized");
            std::process::exit(1);
        }
        ROC_HOST
    }
}

fn roc_host() -> &'static RocHost {
    unsafe { &*roc_host_ptr() }
}

fn roc_str(s: &str) -> ManuallyDrop<RocStr> {
    ManuallyDrop::new(RocStr::from_str(s, roc_host()))
}

/// Copy a Roc string argument into a Rust `String` and release Roc's reference.
fn take_str(s: RocStr) -> String {
    let owned = s.as_str().to_owned();
    // Hosted calls transfer ownership of refcounted arguments to the host.
    unsafe { s.decref(roc_host()) };
    owned
}

// ── stdout / stderr ─────────────────────────────────────────────────────────

#[unsafe(no_mangle)]
pub extern "C" fn roc_stdout_line(message: RocStr) -> HostStdoutLineResult {
    let message = take_str(message);
    match writeln!(io::stdout(), "{message}") {
        Ok(()) => HostStdoutLineResult {
            payload: HostStdoutLineResultPayload { ok: [] },
            tag: HostStdoutLineResultTag::Ok,
        },
        Err(err) => HostStdoutLineResult {
            payload: HostStdoutLineResultPayload {
                err: roc_str(&err.to_string()),
            },
            tag: HostStdoutLineResultTag::Err,
        },
    }
}

#[unsafe(no_mangle)]
pub extern "C" fn roc_stderr_line(message: RocStr) -> HostStderrLineResult {
    let message = take_str(message);
    match writeln!(io::stderr(), "{message}") {
        Ok(()) => HostStderrLineResult {
            payload: HostStderrLineResultPayload { ok: [] },
            tag: HostStderrLineResultTag::Ok,
        },
        Err(err) => HostStderrLineResult {
            payload: HostStderrLineResultPayload {
                err: roc_str(&err.to_string()),
            },
            tag: HostStderrLineResultTag::Err,
        },
    }
}

// ── environment ─────────────────────────────────────────────────────────────

#[unsafe(no_mangle)]
pub extern "C" fn roc_env_var(name: RocStr) -> HostEnvVarResult {
    let name = take_str(name);
    match std::env::var(&name) {
        Ok(value) => HostEnvVarResult {
            payload: HostEnvVarResultPayload {
                ok: roc_str(&value),
            },
            tag: HostEnvVarResultTag::Ok,
        },
        Err(_) => HostEnvVarResult {
            payload: HostEnvVarResultPayload { err: [] },
            tag: HostEnvVarResultTag::Err,
        },
    }
}

// ── files ───────────────────────────────────────────────────────────────────

#[unsafe(no_mangle)]
pub extern "C" fn roc_file_read_utf8(path: RocStr) -> HostFileReadUtf8Result {
    let path = take_str(path);
    let err = |payload, tag| HostFileReadUtf8Result {
        payload: HostFileReadUtf8ResultPayload {
            err: ManuallyDrop::new(FileErrOrFileNotFound { payload, tag }),
        },
        tag: HostFileReadUtf8ResultTag::Err,
    };
    match std::fs::read_to_string(&path) {
        Ok(contents) => HostFileReadUtf8Result {
            payload: HostFileReadUtf8ResultPayload {
                ok: roc_str(&contents),
            },
            tag: HostFileReadUtf8ResultTag::Ok,
        },
        Err(e) if e.kind() == io::ErrorKind::NotFound => err(
            FileErrOrFileNotFoundPayload { file_not_found: [] },
            FileErrOrFileNotFoundTag::FileNotFound,
        ),
        Err(e) => err(
            FileErrOrFileNotFoundPayload {
                file_err: roc_str(&e.to_string()),
            },
            FileErrOrFileNotFoundTag::FileErr,
        ),
    }
}

#[unsafe(no_mangle)]
pub extern "C" fn roc_file_write_utf8(path: RocStr, contents: RocStr) -> HostFileWriteUtf8Result {
    let path = take_str(path);
    let contents = take_str(contents);
    let result = (|| {
        if let Some(parent) = Path::new(&path).parent() {
            if !parent.as_os_str().is_empty() {
                std::fs::create_dir_all(parent)?;
            }
        }
        std::fs::write(&path, contents)
    })();
    match result {
        Ok(()) => HostFileWriteUtf8Result {
            payload: HostFileWriteUtf8ResultPayload { ok: [] },
            tag: HostFileWriteUtf8ResultTag::Ok,
        },
        Err(e) => HostFileWriteUtf8Result {
            payload: HostFileWriteUtf8ResultPayload {
                err: roc_str(&e.to_string()),
            },
            tag: HostFileWriteUtf8ResultTag::Err,
        },
    }
}

// ── http ────────────────────────────────────────────────────────────────────

fn http_result(result: Result<String, String>) -> HostHttpGetResult {
    match result {
        Ok(body) => HostHttpGetResult {
            payload: HostHttpGetResultPayload { ok: roc_str(&body) },
            tag: HostHttpGetResultTag::Ok,
        },
        Err(msg) => HostHttpGetResult {
            payload: HostHttpGetResultPayload { err: roc_str(&msg) },
            tag: HostHttpGetResultTag::Err,
        },
    }
}

fn describe_http_error(err: ureq::Error) -> String {
    match err {
        ureq::Error::StatusCode(400) => {
            "HTTP 400 (is AOC_COOKIE valid and not expired?)".to_string()
        }
        ureq::Error::StatusCode(404) => "HTTP 404 (has this puzzle been released yet?)".to_string(),
        ureq::Error::StatusCode(code) => format!("HTTP {code}"),
        other => other.to_string(),
    }
}

#[unsafe(no_mangle)]
pub extern "C" fn roc_http_get(
    url: RocStr,
    cookie: RocStr,
    user_agent: RocStr,
) -> HostHttpGetResult {
    let url = take_str(url);
    let cookie = take_str(cookie);
    let user_agent = take_str(user_agent);
    let result = ureq::get(&url)
        .header("Cookie", format!("session={cookie}"))
        .header("User-Agent", user_agent)
        .call()
        .and_then(|mut resp| resp.body_mut().read_to_string())
        .map_err(describe_http_error);
    http_result(result)
}

#[unsafe(no_mangle)]
pub extern "C" fn roc_http_post_form(
    url: RocStr,
    cookie: RocStr,
    user_agent: RocStr,
    body: RocStr,
) -> HostHttpGetResult {
    let url = take_str(url);
    let cookie = take_str(cookie);
    let user_agent = take_str(user_agent);
    let body = take_str(body);
    let result = ureq::post(&url)
        .header("Cookie", format!("session={cookie}"))
        .header("User-Agent", user_agent)
        .header("Content-Type", "application/x-www-form-urlencoded")
        .send(body)
        .and_then(|mut resp| resp.body_mut().read_to_string())
        .map_err(describe_http_error);
    http_result(result)
}

// ── runtime symbols ─────────────────────────────────────────────────────────

#[unsafe(no_mangle)]
pub extern "C" fn roc_alloc(length: usize, alignment: usize) -> *mut c_void {
    DefaultAllocators::roc_alloc(roc_host_ptr(), length, alignment).as_ptr()
}

#[unsafe(no_mangle)]
pub extern "C" fn roc_dealloc(ptr: *mut c_void, alignment: usize) {
    DefaultAllocators::roc_dealloc(roc_host_ptr(), ptr, alignment);
}

#[unsafe(no_mangle)]
pub extern "C" fn roc_realloc(
    ptr: *mut c_void,
    new_length: usize,
    alignment: usize,
) -> *mut c_void {
    DefaultAllocators::roc_realloc(roc_host_ptr(), ptr, new_length, alignment).as_ptr()
}

#[unsafe(no_mangle)]
pub extern "C" fn roc_dbg(bytes: *const u8, len: usize) {
    DefaultHandlers::roc_dbg(roc_host_ptr(), bytes, len);
}

#[unsafe(no_mangle)]
pub extern "C" fn roc_expect_failed(bytes: *const u8, len: usize) {
    DefaultHandlers::roc_expect_failed(roc_host_ptr(), bytes, len);
}

#[unsafe(no_mangle)]
pub extern "C" fn roc_crashed(bytes: *const u8, len: usize) {
    DefaultHandlers::roc_crashed(roc_host_ptr(), bytes, len);
}

// ── entry point ─────────────────────────────────────────────────────────────

fn build_args_list(argc: i32, argv: *const *const c_char, roc_host: &RocHost) -> RocList<RocStr> {
    let count = if argv.is_null() {
        0
    } else {
        argc.max(0) as usize
    };
    if count == 0 {
        return RocList::empty();
    }
    // Every allocated slot is initialized below before the list reaches Roc.
    let list = unsafe { RocList::<RocStr>::allocate(count, roc_host) };
    for i in 0..count {
        let arg = unsafe { CStr::from_ptr(*argv.add(i)) }.to_string_lossy();
        unsafe { list.elements.add(i).write(RocStr::from_str(&arg, roc_host)) };
    }
    list
}

#[unsafe(no_mangle)]
pub extern "C" fn main(argc: i32, argv: *const *const c_char) -> i32 {
    let mut roc_host = make_roc_host(core::ptr::null_mut());
    set_roc_host(&mut roc_host);
    let args = build_args_list(argc, argv, &roc_host);
    let exit_code = unsafe { roc_main(args) };
    set_roc_host(core::ptr::null_mut());
    exit_code
}
