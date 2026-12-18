// PROVA spike/ios-broadcast: entrada C chamada pela Broadcast Upload Extension do iOS.
// A extensão sobe o servidor com configuração própria (sem App Group) e só por senha
// temporária, porque não tem tela para o "aceitar".
use base::config::keys::{OPTION_APPROVE_MODE, OPTION_VERIFICATION_METHOD};
use hbb_common::{
    config::{self, Config},
    log, password_security,
};
use std::{
    ffi::{c_char, CStr},
    os::raw::c_int,
    sync::atomic::{AtomicBool, Ordering},
};

static STARTED: AtomicBool = AtomicBool::new(false);

#[no_mangle]
pub extern "C" fn connectease_broadcast_start(
    app_dir: *const c_char,
    width: c_int,
    height: c_int,
) -> c_int {
    if app_dir.is_null() || width <= 0 || height <= 0 {
        return -1;
    }
    let dir = match unsafe { CStr::from_ptr(app_dir) }.to_str() {
        Ok(d) => d.to_owned(),
        Err(_) => return -1,
    };
    if STARTED.swap(true, Ordering::SeqCst) {
        return 0;
    }
    *config::APP_DIR.write().unwrap() = dir;
    scrap::set_screen_size(width as usize, height as usize);
    crate::common::global_init();
    Config::set_option(OPTION_APPROVE_MODE.to_owned(), "password".to_owned());
    Config::set_option(
        OPTION_VERIFICATION_METHOD.to_owned(),
        "use-temporary-password".to_owned(),
    );
    password_security::update_temporary_password();
    log::info!("broadcast: servidor iniciando, tela {width}x{height}");
    std::thread::spawn(|| crate::start_server(true));
    0
}

/// Quadro BGRA da ReplayKit, já reduzido pela extensão.
#[no_mangle]
pub extern "C" fn connectease_broadcast_push_frame(
    data: *const u8,
    len: usize,
    width: c_int,
    height: c_int,
    stride: c_int,
) {
    if data.is_null() || len == 0 || width <= 0 || height <= 0 || stride <= 0 {
        return;
    }
    let slice = unsafe { std::slice::from_raw_parts(data, len) };
    scrap::push_frame(slice, width as usize, height as usize, stride as usize);
}

/// Escreve "ID\nSENHA" em `buf` (terminado em zero); devolve o tamanho, ou -1.
#[no_mangle]
pub extern "C" fn connectease_broadcast_info(buf: *mut c_char, cap: usize) -> c_int {
    if buf.is_null() || cap == 0 {
        return -1;
    }
    let text = format!(
        "{}\n{}",
        Config::get_id(),
        password_security::temporary_password()
    );
    let bytes = text.as_bytes();
    if bytes.len() + 1 > cap {
        return -1;
    }
    unsafe {
        std::ptr::copy_nonoverlapping(bytes.as_ptr(), buf as *mut u8, bytes.len());
        *buf.add(bytes.len()) = 0;
    }
    bytes.len() as c_int
}
