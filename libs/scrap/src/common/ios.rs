// Captura de tela no iOS (PROVA spike/ios-broadcast).
// A Broadcast Upload Extension (ReplayKit) entrega cada quadro em BGRA por `push_frame`;
// o Capturer só copia o último quadro novo. Não há controle: o iOS não permite.
use crate::{Frame, Pixfmt, TraitCapturer, TraitPixelBuffer};
use std::{io, sync::Mutex, time::Duration};

struct Latest {
    data: Vec<u8>,
    width: usize,
    height: usize,
    stride: usize,
    seq: u64,
}

static LATEST: Mutex<Option<Latest>> = Mutex::new(None);
static SCREEN: Mutex<(usize, usize)> = Mutex::new((0, 0));

/// Tamanho da tela que a extensão vai enviar; chamado antes de subir o servidor.
pub fn set_screen_size(width: usize, height: usize) {
    *SCREEN.lock().unwrap() = (width, height);
}

/// Guarda uma cópia do quadro BGRA (`stride` bytes por linha).
pub fn push_frame(data: &[u8], width: usize, height: usize, stride: usize) {
    if width == 0 || height == 0 || stride < width * 4 || data.len() < stride * height {
        return;
    }
    let mut guard = LATEST.lock().unwrap();
    let latest = guard.get_or_insert_with(|| Latest {
        data: Vec::new(),
        width,
        height,
        stride,
        seq: 0,
    });
    latest.data.clear();
    latest.data.extend_from_slice(&data[..stride * height]);
    latest.width = width;
    latest.height = height;
    latest.stride = stride;
    latest.seq = latest.seq.wrapping_add(1);
}

pub struct Capturer {
    display: Display,
    buf: Vec<u8>,
    stride: usize,
    last_seq: u64,
}

impl Capturer {
    pub fn new(display: Display) -> io::Result<Capturer> {
        Ok(Capturer {
            display,
            buf: Vec::new(),
            stride: 0,
            last_seq: 0,
        })
    }

    pub fn width(&self) -> usize {
        self.display.width()
    }

    pub fn height(&self) -> usize {
        self.display.height()
    }
}

impl TraitCapturer for Capturer {
    fn frame<'a>(&'a mut self, _timeout: Duration) -> io::Result<Frame<'a>> {
        {
            let guard = LATEST.lock().unwrap();
            let latest = match guard.as_ref() {
                Some(l) => l,
                None => return Err(io::ErrorKind::WouldBlock.into()),
            };
            // quadro repetido, ou de outro tamanho (rotação): o encoder foi criado para este Display
            if latest.seq == self.last_seq
                || latest.width != self.display.width()
                || latest.height != self.display.height()
            {
                return Err(io::ErrorKind::WouldBlock.into());
            }
            self.buf.clear();
            self.buf.extend_from_slice(&latest.data);
            self.stride = latest.stride;
            self.last_seq = latest.seq;
        }
        Ok(Frame::PixelBuffer(PixelBuffer {
            data: &self.buf,
            width: self.display.width(),
            height: self.display.height(),
            stride: vec![self.stride],
        }))
    }
}

pub struct PixelBuffer<'a> {
    data: &'a [u8],
    width: usize,
    height: usize,
    stride: Vec<usize>,
}

impl<'a> PixelBuffer<'a> {
    pub fn new(data: &'a [u8], width: usize, height: usize) -> Self {
        let stride0 = if height > 0 { data.len() / height } else { 0 };
        PixelBuffer {
            data,
            width,
            height,
            stride: vec![stride0],
        }
    }
}

impl<'a> TraitPixelBuffer for PixelBuffer<'a> {
    fn data(&self) -> &[u8] {
        self.data
    }

    fn width(&self) -> usize {
        self.width
    }

    fn height(&self) -> usize {
        self.height
    }

    fn stride(&self) -> Vec<usize> {
        self.stride.clone()
    }

    fn pixfmt(&self) -> Pixfmt {
        Pixfmt::BGRA
    }
}

pub struct Display {
    width: usize,
    height: usize,
}

impl Display {
    pub fn primary() -> io::Result<Display> {
        let (width, height) = *SCREEN.lock().unwrap();
        if width == 0 || height == 0 {
            return Err(io::Error::new(
                io::ErrorKind::NotFound,
                "transmissão do iOS ainda sem tamanho de tela",
            ));
        }
        Ok(Display { width, height })
    }

    pub fn all() -> io::Result<Vec<Display>> {
        Ok(vec![Display::primary()?])
    }

    pub fn width(&self) -> usize {
        self.width
    }

    pub fn height(&self) -> usize {
        self.height
    }

    pub fn origin(&self) -> (i32, i32) {
        (0, 0)
    }

    pub fn is_online(&self) -> bool {
        true
    }

    pub fn is_primary(&self) -> bool {
        true
    }

    pub fn name(&self) -> String {
        "iPhone".into()
    }
}
