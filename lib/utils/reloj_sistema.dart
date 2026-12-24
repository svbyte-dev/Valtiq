import 'dart:ffi';
import 'dart:io';

final class _Timespec extends Struct {
  @Long()
  external int segundos;
  @Long()
  external int nanosegundos;
}

const _clockBoottime = 7;

/// Milisegundos desde que se encendió el dispositivo, contando el tiempo
/// suspendido. A diferencia de `DateTime.now()`, no cambia si alguien mueve
/// la fecha o la hora.
int milisegundosDesdeEncendido() {
  if (Platform.isWindows) {
    return DynamicLibrary.open(
      'kernel32.dll',
    ).lookupFunction<Uint64 Function(), int Function()>('GetTickCount64')();
  }
  final libc = DynamicLibrary.process();
  final pedir = libc
      .lookupFunction<
        Pointer<_Timespec> Function(Size),
        Pointer<_Timespec> Function(int)
      >('malloc');
  final soltar = libc
      .lookupFunction<
        Void Function(Pointer<_Timespec>),
        void Function(Pointer<_Timespec>)
      >('free');
  final leer = libc
      .lookupFunction<
        Int Function(Int, Pointer<_Timespec>),
        int Function(int, Pointer<_Timespec>)
      >('clock_gettime');

  final t = pedir(sizeOf<_Timespec>());
  try {
    if (t == nullptr || leer(_clockBoottime, t) != 0) {
      throw const OSError('clock_gettime');
    }
    return t.ref.segundos * 1000 + t.ref.nanosegundos ~/ 1000000;
  } finally {
    soltar(t);
  }
}
